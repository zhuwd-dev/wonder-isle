#!/usr/bin/env python3
"""Serve a Godot Web export and smoke-test it in Chromium with Playwright."""

from __future__ import annotations

import base64
import functools
import json
import os
import re
import subprocess
import sys
import tempfile
import threading
import time
from urllib.parse import urlsplit, urlunsplit
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright
from browser_navigation import Navigator
from web_save_namespace import MIRROR_KEY, SAVE_KEY, SAVE_NAMESPACE


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, _format: str, *_args: object) -> None:
        pass


def inject_save_fixture(page, save_key: str, fixture_path: Path) -> None:
    fixture_base64 = base64.b64encode(fixture_path.read_bytes()).decode("ascii")
    game_url = page.url
    parsed_url = urlsplit(game_url)
    fixture_url = urlunsplit((parsed_url.scheme, parsed_url.netloc, "/__save_fixture__", "", ""))
    # Stop the running game before changing its storage. Otherwise the live
    # page can save its old revision between the mirror and WebFS fixture writes.
    page.route(fixture_url, lambda route: route.fulfill(status=200, content_type="text/html", body="<!doctype html><title>fixture</title>"))
    page.goto(fixture_url, wait_until="load")
    page.unroute(fixture_url)
    # Fixture injection intentionally replaces the current save revision.
    # Keep the browser mirror and its cross-tab CAS ledger in sync with the
    # WebFS fixture so a later game save is tested against a coherent snapshot.
    page.evaluate(
        """({key, payload, namespace}) => {
            const binary = atob(payload);
            const bytes = new Uint8Array(binary.length);
            for (let index = 0; index < binary.length; index++) bytes[index] = binary.charCodeAt(index);
            const save = JSON.parse(new TextDecoder().decode(bytes));
            const revision = Number.isSafeInteger(save._save_revision) && save._save_revision >= 0 ? save._save_revision : 0;
            const envelope = JSON.stringify({format: 'wonder-isle-save-mirror-v2', namespace, revision, payload: save});
            localStorage.setItem(key, envelope);
        }""",
        {"key": MIRROR_KEY, "payload": fixture_base64, "namespace": SAVE_NAMESPACE},
    )
    page.evaluate(
        """async ({key, payload}) => new Promise((resolve, reject) => {
            const binary = atob(payload);
            const contents = new Int8Array(binary.length);
            for (let index = 0; index < binary.length; index++) {
                contents[index] = binary.charCodeAt(index);
            }
            const opening = indexedDB.open('/userfs');
            opening.onerror = () => reject(opening.error);
            opening.onsuccess = () => {
                const transaction = opening.result.transaction('FILE_DATA', 'readwrite');
                const store = transaction.objectStore('FILE_DATA');
                const timestamp = new Date();
                const segments = key.split('/').filter(Boolean);
                let parent = '';
                for (const segment of segments.slice(0, -1)) {
                    parent += '/' + segment;
                    const directoryKey = parent;
                    const existingDirectory = store.get(directoryKey);
                    existingDirectory.onsuccess = () => {
                        if (!existingDirectory.result) {
                            store.put({ timestamp, mode: 0x41ED }, directoryKey);
                        }
                    };
                }
                const existing = store.get(key);
                existing.onsuccess = () => {
                    const record = existing.result || {};
                    record.timestamp = timestamp;
                    // IDBFS needs the POSIX mode to recreate the entry
                    // during its next populate sync. A JSON record with no
                    // mode is readable from IndexedDB but is not a file to
                    // Godot's virtual filesystem.
                    record.mode = record.mode || 0x81B6; // regular file, 0666
                    record.contents = contents;
                    store.put(record, key);
                };
                transaction.oncomplete = resolve;
                transaction.onerror = () => reject(transaction.error);
            };
        })""",
        {"key": save_key, "payload": fixture_base64},
    )
    page.evaluate(
        """async ({key, mirrorKey, payload, namespace}) => new Promise((resolve, reject) => {
            const binary = atob(payload);
            const bytes = new Uint8Array(binary.length);
            for (let index = 0; index < binary.length; index++) bytes[index] = binary.charCodeAt(index);
            const save = JSON.parse(new TextDecoder().decode(bytes));
            const revision = Number.isSafeInteger(save._save_revision) && save._save_revision >= 0 ? save._save_revision : 0;
            const envelope = JSON.stringify({format: 'wonder-isle-save-mirror-v2', namespace, revision, payload: save});
            const opening = indexedDB.open('wonder-isle-save-mirror-ledger', 1);
            opening.onupgradeneeded = () => { if (!opening.result.objectStoreNames.contains('mirrors')) opening.result.createObjectStore('mirrors'); };
            opening.onerror = () => reject(opening.error);
            opening.onsuccess = () => {
                const db = opening.result;
                const transaction = db.transaction('mirrors', 'readwrite');
                transaction.objectStore('mirrors').put({revision, envelope}, mirrorKey);
                transaction.oncomplete = () => { db.close(); resolve(); };
                transaction.onerror = () => { db.close(); reject(transaction.error); };
                transaction.onabort = () => { db.close(); reject(transaction.error || new Error('ledger fixture update aborted')); };
            };
        })""",
        {"key": save_key, "mirrorKey": MIRROR_KEY, "payload": fixture_base64, "namespace": SAVE_NAMESPACE},
    )
    page.goto(game_url, wait_until="load", timeout=60_000)
    page.wait_for_selector("canvas", timeout=60_000)
    page.wait_for_timeout(4_500)


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: test_web_preview.py <web-export-directory>", file=sys.stderr)
        return 2

    build_dir = Path(sys.argv[1]).resolve()
    index_file = build_dir / "index.html"
    if not index_file.is_file():
        print(f"Web export not found: {index_file}", file=sys.stderr)
        return 2
    index_html = index_file.read_text(encoding="utf-8")
    if '<html lang="zh-CN">' not in index_html or "chrome://gpu" not in index_html:
        raise AssertionError("Web export is missing the Chinese WebGL2 troubleshooting notice")

    handler = functools.partial(QuietHandler, directory=str(build_dir))
    server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    server_thread = threading.Thread(target=server.serve_forever, daemon=True)
    server_thread.start()

    result: dict[str, object] = {
        "console_errors": [],
        "page_errors": [],
        "request_failures": [],
    }
    default_artifact_dir = build_dir.parent.parent / "tests" / "artifacts"
    artifact_dir = Path(os.environ.get("WEB_TEST_ARTIFACTS", default_artifact_dir)).resolve()
    artifact_dir.mkdir(parents=True, exist_ok=True)
    screenshot_path = artifact_dir / "web-preview.png"
    q001_initial_screenshot_path = artifact_dir / "web-q001-initial.png"
    q001_collected_screenshot_path = artifact_dir / "web-q001-collected-1.png"
    q001_bridge_1_screenshot_path = artifact_dir / "web-q001-bridge-1-of-3.png"
    q001_bridge_2_screenshot_path = artifact_dir / "web-q001-bridge-2-of-3.png"
    q001_bridge_3_screenshot_path = artifact_dir / "web-q001-bridge-3-of-3.png"
    q001_task_details_screenshot_path = artifact_dir / "web-q001-task-details.png"
    q001_restart_confirmation_screenshot_path = artifact_dir / "web-q001-restart-confirmation.png"
    seed_planted_screenshot_path = artifact_dir / "web-q002-seed-planted.png"
    turtle_garden_screenshot_path = artifact_dir / "web-q005-turtle-garden.png"
    turtle_growth_screenshot_path = artifact_dir / "web-q005-watered-growth.png"
    turtle_collection_screenshot_path = artifact_dir / "web-q005-plant-collected.png"
    turtle_bouquet_screenshot_path = artifact_dir / "web-q005-bouquet-ready.png"
    turtle_delivery_screenshot_path = artifact_dir / "web-q005-bouquet-delivered.png"
    ending_screenshot_path = artifact_dir / "web-q012-ending.png"
    completed_screenshot_path = artifact_dir / "web-q012-complete.png"
    final_island_screenshot_path = artifact_dir / "web-q011-all-tasks-complete.png"
    build_adjustment_screenshot_path = artifact_dir / "web-q011-build-adjustment.png"
    godot_bin = os.environ.get(
        "GODOT_BIN", "/tmp/wonder-isle-godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64"
    )
    race_video = None
    race_page_started_at: float | None = None
    race_start_offset: float | None = None
    race_video_duration: float | None = None

    try:
        with sync_playwright() as playwright:
            launch_options: dict[str, object] = {"headless": os.environ.get("WEB_TEST_HEADFUL") != "1"}
            chromium_path = os.environ.get("CHROMIUM_PATH")
            if chromium_path:
                launch_options["executable_path"] = chromium_path
            browser = playwright.chromium.launch(**launch_options)
            video_dir_value = os.environ.get("WEB_TEST_VIDEO_DIR", "").strip()
            context_options: dict[str, object] = {
                "viewport": {"width": 1280, "height": 720},
                "device_scale_factor": 1,
                "service_workers": "block",
            }
            if video_dir_value:
                Path(video_dir_value).mkdir(parents=True, exist_ok=True)
                context_options["record_video_dir"] = video_dir_value
                context_options["record_video_size"] = {"width": 844, "height": 390}
            context = browser.new_context(**context_options)
            try:
                page = context.new_page()
                page.on(
                    "console",
                    lambda message: result["console_errors"].append(message.text)
                    if message.type == "error"
                    else None,
                )
                page.on("pageerror", lambda error: result["page_errors"].append(str(error)))
                page.on(
                    "requestfailed",
                    lambda request: result["request_failures"].append(
                        {"url": request.url, "failure": request.failure}
                    ),
                )

                response = page.goto(
                    f"http://127.0.0.1:{server.server_port}/index.html",
                    wait_until="load",
                    timeout=60_000,
                )
                if response is None:
                    raise AssertionError("Chromium did not receive an HTTP response")

                page.wait_for_selector("canvas", timeout=60_000)
                page.wait_for_timeout(3_000)

                def wait_for_task_details(is_open):
                    deadline = time.monotonic() + 4.0
                    last_state = None
                    while time.monotonic() < deadline:
                        last_state = navigator.position()
                        if last_state.get("task_details_open") is is_open:
                            return last_state
                        page.wait_for_timeout(50)
                    raise AssertionError(f"Task details did not switch to {is_open}: {last_state}")
                godot_config_match = re.search(r"const GODOT_CONFIG = (\{[^;]+\});", index_html)
                if godot_config_match is None:
                    raise AssertionError("Web export has no Godot startup configuration")
                godot_config = json.loads(godot_config_match.group(1))
                executable = godot_config.get("executable", "")
                if not re.fullmatch(r"index-[a-f0-9]{12}", executable):
                    raise AssertionError(f"Web game payloads are not cache-busted: {executable!r}")
                for suffix in (".js", ".wasm", ".pck", ".audio.worklet.js", ".audio.position.worklet.js"):
                    payload = build_dir / f"{executable}{suffix}"
                    if not payload.is_file():
                        raise AssertionError(f"Cache-busted game payload is missing: {payload.name}")

                canvas_box = page.locator("canvas").first.bounding_box()
                if canvas_box is None or canvas_box["width"] < 640 or canvas_box["height"] < 360:
                    raise AssertionError(f"Unexpected game canvas bounds: {canvas_box}")

                webgl2_available = page.evaluate(
                    "() => !!document.createElement('canvas').getContext('webgl2')"
                )
                game_canvas_uses_webgl2 = page.locator("canvas").first.evaluate(
                    "canvas => !!canvas.getContext('webgl2')"
                )
                if not webgl2_available or not game_canvas_uses_webgl2:
                    raise AssertionError(
                        "Chromium did not initialize the game's WebGL2 rendering context"
                    )

                result.update(
                    {
                        "http_status": response.status,
                        "title": page.title(),
                        "canvas_count": page.locator("canvas").count(),
                        "canvas_box": canvas_box,
                        "webgl2_available": webgl2_available,
                        "game_canvas_uses_webgl2": game_canvas_uses_webgl2,
                        "screenshot": str(screenshot_path),
                    }
                )
                page.screenshot(path=str(screenshot_path), full_page=True)

                # Capture an actual moving frame so the player walk animation is
                # checked in the browser, not only by inspecting its draw code.
                page.keyboard.down("d")
                page.wait_for_timeout(450)
                page.screenshot(path=str(artifact_dir / "web-player-walking.png"), full_page=True)
                page.keyboard.up("d")

                # Check the actual canvas zoom controls and drag-pan path. The
                # full-map control must restore the default framing afterward.
                page.mouse.click(726, 52)
                page.wait_for_timeout(300)
                page.screenshot(path=str(artifact_dir / "web-map-zoomed.png"), full_page=True)
                page.mouse.click(726, 52)
                page.wait_for_timeout(300)
                page.screenshot(path=str(artifact_dir / "c-map-zoom-max.png"), full_page=True)
                page.mouse.move(600, 420)
                page.mouse.down()
                page.mouse.move(660, 450, steps=5)
                page.mouse.up()
                page.wait_for_timeout(250)
                page.screenshot(path=str(artifact_dir / "web-map-panned.png"), full_page=True)
                page.mouse.click(797, 52)
                page.wait_for_timeout(250)
                page.screenshot(path=str(artifact_dir / "web-map-full-view-reset.png"), full_page=True)

                # Exercise the virtual joystick and landscape touch layout before the
                # story walkthrough, then restart the browser page at its desktop size.
                page.mouse.move(96, 622)
                page.mouse.down()
                page.mouse.move(138, 622, steps=5)
                page.wait_for_timeout(250)
                page.screenshot(path=str(artifact_dir / "web-virtual-joystick-active.png"), full_page=True)
                page.mouse.up()
                page.set_viewport_size({"width": 1630, "height": 870})
                page.wait_for_timeout(750)
                wide_canvas_box = page.locator("canvas").first.bounding_box()
                if wide_canvas_box is None or wide_canvas_box["width"] < 1_500 or wide_canvas_box["height"] < 800:
                    raise AssertionError(f"Unexpected wide-screen canvas bounds: {wide_canvas_box}")
                page.screenshot(path=str(artifact_dir / "web-wide-1630x870.png"), full_page=True)
                result["wide_canvas_box"] = wide_canvas_box
                page.set_viewport_size({"width": 932, "height": 430})
                page.wait_for_timeout(750)
                phone_canvas_box = page.locator("canvas").first.bounding_box()
                if phone_canvas_box is None or phone_canvas_box["x"] != 0 or phone_canvas_box["y"] != 0 or phone_canvas_box["width"] < 930 or phone_canvas_box["height"] < 428:
                    raise AssertionError(f"Unexpected 932x430 phone landscape canvas bounds: {phone_canvas_box}")
                page.screenshot(path=str(artifact_dir / "web-phone-landscape-932x430.png"), full_page=True)
                result["phone_932x430_canvas_box"] = phone_canvas_box
                page.set_viewport_size({"width": 844, "height": 390})
                page.wait_for_timeout(750)
                touch_canvas_box = page.locator("canvas").first.bounding_box()
                if touch_canvas_box is None or touch_canvas_box["width"] < 640 or touch_canvas_box["height"] < 360:
                    raise AssertionError(f"Unexpected landscape touch canvas bounds: {touch_canvas_box}")
                page.screenshot(path=str(artifact_dir / "web-touch-landscape.png"), full_page=True)
                result["touch_landscape_canvas_box"] = touch_canvas_box
                page.close()

                # Use a fresh engine instance at desktop size for deterministic game input.
                page = context.new_page()
                if video_dir_value:
                    race_video = page.video
                    race_page_started_at = time.monotonic()
                navigator = Navigator(page, index_html)
                page.on(
                    "console",
                    lambda message: result["console_errors"].append(message.text)
                    if message.type == "error"
                    else None,
                )
                page.on("pageerror", lambda error: result["page_errors"].append(str(error)))
                page.on(
                    "requestfailed",
                    lambda request: result["request_failures"].append(
                        {"url": request.url, "failure": request.failure}
                    ),
                )
                page.goto(
                    f"http://127.0.0.1:{server.server_port}/index.html?test_telemetry=1",
                    wait_until="load",
                    timeout=60_000,
                )
                page.wait_for_selector("canvas", timeout=60_000)
                page.wait_for_timeout(3_000)

                page.set_viewport_size({"width": 932, "height": 430})
                page.wait_for_timeout(500)
                phone_state = navigator.position()
                if not 1.0 < phone_state["mobile_ui_scale"] <= 1.65:
                    raise AssertionError(f"Mobile UI scale was not applied at 932x430: {phone_state}")
                page.screenshot(path=str(artifact_dir / "web-q001-phone-932x430-collapsed.png"), full_page=True)
                page.mouse.click(180, 45)
                wait_for_task_details(True)
                page.screenshot(path=str(artifact_dir / "web-q001-phone-932x430-expanded.png"), full_page=True)
                page.mouse.click(180, 45)
                wait_for_task_details(False)
                page.set_viewport_size({"width": 1280, "height": 720})
                page.wait_for_timeout(500)
                desktop_ui_state = navigator.position()
                if desktop_ui_state["mobile_ui_scale"] >= phone_state["mobile_ui_scale"]:
                    raise AssertionError(f"Mobile UI scale did not return to desktop sizing after resize: phone={phone_state}, desktop={desktop_ui_state}")
                result["phone_ui_932x430"] = {
                    "collapsed_screenshot": str(artifact_dir / "web-q001-phone-932x430-collapsed.png"),
                    "expanded_screenshot": str(artifact_dir / "web-q001-phone-932x430-expanded.png"),
                    "phone_scale": phone_state["mobile_ui_scale"],
                    "desktop_scale_after_resize": desktop_ui_state["mobile_ui_scale"],
                }

                # Build isolated Q001 fixtures to verify each visual state in the
                # current Web export without touching a real browser save.
                with tempfile.TemporaryDirectory(prefix="wonder-isle-q001-visual-") as temp_dir:
                    fixture_directory = Path(temp_dir)
                    subprocess.run(
                        [
                            godot_bin,
                            "--headless",
                            "--path",
                            str(Path(__file__).resolve().parent.parent),
                            "--script",
                            "tests/create_q001_visual_saves.gd",
                            "--",
                            str(fixture_directory),
                        ],
                        check=True,
                        capture_output=True,
                        text=True,
                    )
                    save_key = SAVE_KEY
                    fixture_paths = {
                        stage: fixture_directory / f"q001-{stage}.json"
                        for stage in ("initial", "collected-1", "bridge-1", "bridge-2", "bridge-3")
                    }
                    # Capture the real fresh opening state before creating an isolated
                    # IndexedDB save; the restart confirmation also initializes the
                    # browser filesystem entry that later fixture reloads replace.
                    page.screenshot(path=str(q001_initial_screenshot_path), full_page=True)
                    page.mouse.click(180, 45)
                    page.wait_for_timeout(250)
                    page.screenshot(path=str(q001_task_details_screenshot_path), full_page=True)
                    page.mouse.click(180, 45)
                    page.wait_for_timeout(250)
                    page.mouse.click(1216, 44)
                    page.wait_for_timeout(300)
                    page.mouse.click(1216, 124)
                    page.wait_for_timeout(500)
                    page.screenshot(path=str(q001_restart_confirmation_screenshot_path), full_page=True)
                    page.mouse.click(775, 392)
                    page.wait_for_timeout(4_500)

                    for stage in ("collected-1", "bridge-1", "bridge-2", "bridge-3"):
                        inject_save_fixture(page, save_key, fixture_paths[stage])
                        if stage == "collected-1":
                            page.screenshot(path=str(q001_collected_screenshot_path), full_page=True)
                        elif stage == "bridge-1":
                            page.screenshot(path=str(q001_bridge_1_screenshot_path), full_page=True)
                        elif stage == "bridge-2":
                            page.screenshot(path=str(q001_bridge_2_screenshot_path), full_page=True)
                        else:
                            page.screenshot(path=str(q001_bridge_3_screenshot_path), full_page=True)
                    result.update(
                        {
                            "q001_initial_screenshot": str(q001_initial_screenshot_path),
                            "q001_collected_screenshot": str(q001_collected_screenshot_path),
                            "q001_bridge_1_screenshot": str(q001_bridge_1_screenshot_path),
                            "q001_bridge_2_screenshot": str(q001_bridge_2_screenshot_path),
                            "q001_bridge_3_screenshot": str(q001_bridge_3_screenshot_path),
                            "q001_task_details_screenshot": str(q001_task_details_screenshot_path),
                            "q001_restart_confirmation_screenshot": str(q001_restart_confirmation_screenshot_path),
                        }
                    )

                    # V2.0 browser loop: unlock the gate from the Q001 fixture,
                    # enter the hub, start R01, follow the marked track, replay,
                    # and return to the original life-island instance.
                    page.set_viewport_size({"width": 844, "height": 390})
                    page.wait_for_timeout(300)
                    navigator.move_until_ready("a", "去竞技岛")
                    page.screenshot(path=str(artifact_dir / "web-v20-life-island-gate-mobile.png"), full_page=True)
                    page.keyboard.press("e")

                    def wait_competition_screen(expected_screen, timeout=12):
                        deadline = time.monotonic() + timeout
                        while time.monotonic() < deadline:
                            state = navigator.competition_position()
                            if state["screen"] == expected_screen:
                                return state
                            page.wait_for_timeout(50)
                        raise AssertionError(f"Competition screen {expected_screen} not reached: {navigator.competition_position()}")

                    state = wait_competition_screen(0)
                    page.screenshot(path=str(artifact_dir / "web-v20-competition-hub-mobile.png"), full_page=True)
                    # Use Chromium's touch input path for the mobile competition
                    # walkthrough rather than keyboard input. The origin is the
                    # on-screen joystick's default center at 844x390.
                    touch = page.context.new_cdp_session(page)
                    touch.send("Emulation.setTouchEmulationEnabled", {"enabled": True, "maxTouchPoints": 1})
                    stick_origin = (68, page.viewport_size["height"] - 83)
                    stick_point = stick_origin
                    jump_point = None
                    last_stick_direction = (0.0, 0.0)

                    def touch_stick_start():
                        nonlocal stick_point
                        stick_point = stick_origin
                        touch.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": stick_origin[0], "y": stick_origin[1], "id": 1, "radiusX": 8, "radiusY": 8, "force": 1}]})

                    def touch_stick_direction(dx, dy):
                        nonlocal stick_point, last_stick_direction
                        last_stick_direction = (dx, dy)
                        length = max((dx * dx + dy * dy) ** 0.5, 1.0)
                        # Ease the real joystick near a waypoint to avoid
                        # overshooting between telemetry samples. Scale the
                        # minimum thumb offset so it remains above the game's
                        # 14-unit deadzone at short landscape viewports.
                        radius = min(48, max(34, length * 0.35)) * page.viewport_size["height"] / 720
                        x = stick_origin[0] + round(dx / length * radius)
                        y = stick_origin[1] + round(dy / length * radius)
                        stick_point = (x, y)
                        points = [{"x": x, "y": y, "id": 1, "radiusX": 8, "radiusY": 8, "force": 1}]
                        if jump_point is not None:
                            points.append({"x": jump_point[0], "y": jump_point[1], "id": 2, "radiusX": 8, "radiusY": 8, "force": 1})
                        touch.send("Input.dispatchTouchEvent", {"type": "touchMove", "touchPoints": points})

                    def touch_jump_start():
                        nonlocal jump_point
                        race_state = navigator.competition_position()
                        jump_point = (
                            round(race_state["action_position"][0] + race_state["action_size"][0] * 0.5),
                            round(race_state["action_position"][1] + race_state["action_size"][1] * 0.5),
                        )
                        touch.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [
                            {"x": stick_point[0], "y": stick_point[1], "id": 1, "radiusX": 8, "radiusY": 8, "force": 1},
                            {"x": jump_point[0], "y": jump_point[1], "id": 2, "radiusX": 8, "radiusY": 8, "force": 1},
                        ]})

                    def touch_stick_end():
                        nonlocal jump_point
                        touch.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
                        jump_point = None

                    def touch_tap(x, y):
                        touch.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [
                            {"x": round(x), "y": round(y), "id": 3, "radiusX": 8, "radiusY": 8, "force": 1}
                        ]})
                        touch.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})

                    def touch_jump_end():
                        nonlocal jump_point, stick_point
                        # End the complete two-finger contact, then press the
                        # joystick again. Sending the still-held joystick as
                        # the sole touchEnd point is interpreted by Chromium
                        # as ending that contact too, which silently clears
                        # movement on short landscape viewports.
                        touch.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
                        jump_point = None
                        touch.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [
                            {"x": stick_origin[0], "y": stick_origin[1], "id": 1, "radiusX": 8, "radiusY": 8, "force": 1}
                        ]})
                        stick_point = stick_origin
                        if last_stick_direction != (0.0, 0.0):
                            touch_stick_direction(*last_stick_direction)

                    race_metrics = {
                        "wall_start": None,
                        "input_held_wall_seconds": 0.0,
                        "observed_position_change_wall_seconds": 0.0,
                        "stationary_while_input_held_wall_seconds": 0.0,
                        "sustained_block_events": [],
                        "focus_pause_wall_seconds": 0.0,
                        "stages": [],
                    }

                    def mark_race_stage(name, race_state):
                        if name == "start":
                            race_metrics["wall_start"] = time.monotonic()
                        wall_start = race_metrics["wall_start"]
                        race_metrics["stages"].append({
                            "stage": name,
                            "status": "reached",
                            "game_seconds": race_state.get("race_time"),
                            "wall_seconds": round(time.monotonic() - wall_start, 3) if wall_start is not None else None,
                            "position": [race_state.get("x"), race_state.get("y")],
                            "checkpoint_index": race_state.get("checkpoint_index"),
                        })

                    def touch_walk_to(target, timeout=12, jump=False):
                        deadline = time.monotonic() + timeout
                        airborne_before = navigator.competition_position().get("test_airborne_distance", 0.0)
                        last_position = None
                        last_progress = time.monotonic()
                        input_started_at = time.monotonic()
                        last_sample_at = input_started_at
                        last_sample_position = None
                        touch_stick_start()
                        last_jump_at = 0.0
                        previous_position = None
                        moved_while_airborne = False
                        peak_jump_height = 0.0
                        jump_samples = []
                        reached_target = False
                        try:
                            while time.monotonic() < deadline:
                                state = navigator.competition_position()
                                sample_at = time.monotonic()
                                current_position = (state["x"], state["y"])
                                if race_metrics["wall_start"] is not None and last_sample_position is not None:
                                    sample_span = min(sample_at - last_sample_at, 0.25)
                                    displacement = abs(current_position[0] - last_sample_position[0]) + abs(current_position[1] - last_sample_position[1])
                                    if displacement > 0.5:
                                        race_metrics["observed_position_change_wall_seconds"] += sample_span
                                    else:
                                        race_metrics["stationary_while_input_held_wall_seconds"] += sample_span
                                last_sample_at = sample_at
                                last_sample_position = current_position
                                if state["screen"] == 3:
                                    return state
                                dx = target[0] - state["x"]
                                dy = target[1] - state["y"]
                                if abs(dx) <= 18 and abs(dy) <= 18:
                                    reached_target = True
                                    break
                                touch_stick_direction(dx, dy)
                                # A slow joystick can land before the rail.
                                # Release and press the second finger again,
                                # as a player would, while retaining motion.
                                if jump and not state["jump_active"] and time.monotonic() - last_jump_at > 0.9:
                                    touch_jump_start()
                                    touch_jump_end()
                                    last_jump_at = time.monotonic()
                                position = (state["x"], state["y"])
                                peak_jump_height = max(peak_jump_height, state["jump_height"])
                                if jump and state["jump_active"] and len(jump_samples) < 20:
                                    jump_samples.append((state["x"], state["y"], state["jump_height"], state.get("touch_active"), state.get("touch_direction")))
                                if previous_position is not None and state["jump_active"] and abs(position[0] - previous_position[0]) + abs(position[1] - previous_position[1]) > 0.5:
                                    moved_while_airborne = True
                                previous_position = position
                                if last_position is None or abs(position[0] - last_position[0]) + abs(position[1] - last_position[1]) > 1:
                                    last_position = position
                                    last_progress = time.monotonic()
                                elif time.monotonic() - last_progress > 2.0:
                                    race_metrics["sustained_block_events"].append({"target": list(target), "position": list(position), "stationary_seconds": round(time.monotonic() - last_progress, 3)})
                                    raise AssertionError(f"Mobile touch movement blocked near target {target}: {state}")
                                page.wait_for_timeout(80)
                        finally:
                            touch_stick_end()
                            if race_metrics["wall_start"] is not None:
                                race_metrics["input_held_wall_seconds"] += time.monotonic() - input_started_at
                        if reached_target and jump:
                            final_state = navigator.competition_position()
                            actual_airborne_distance = final_state.get("test_airborne_distance", 0.0) - airborne_before
                            actual_peak = max(peak_jump_height, final_state.get("test_peak_jump_height", 0.0))
                            if not moved_while_airborne and actual_airborne_distance <= 0.5:
                                raise AssertionError(f"Joystick did not move during the jump: {jump_samples}; final={final_state}")
                            if actual_peak < 18.0:
                                raise AssertionError(f"Jump did not reach the hurdle clearance: peak={actual_peak}")
                        if reached_target:
                            return navigator.competition_position()
                        raise AssertionError(f"Timed out using mobile joystick to reach {target}: {navigator.competition_position()}")

                    touch_walk_to((state["x"], 240))
                    state = navigator.competition_position()
                    if state["screen"] != 0 or state["nearest_entry"] != "single":
                        raise AssertionError(f"Could not walk to R01 entrance: {state}")
                    touch_tap(page.viewport_size["width"] - 54, page.viewport_size["height"] - 30)
                    wait_competition_screen(1)
                    page.screenshot(path=str(artifact_dir / "web-v21-r01-briefing-mobile.png"), full_page=True)
                    state = navigator.competition_position()
                    touch_tap(
                        round(state["action_position"][0] + state["action_size"][0] * 0.5),
                        round(state["action_position"][1] + state["action_size"][1] * 0.5),
                    )
                    state = wait_competition_screen(2)
                    if state["clock_running"] is not True:
                        raise AssertionError(f"Race clock did not start from the briefing: {state}")
                    mark_race_stage("start", state)
                    page.screenshot(path=str(artifact_dir / "web-v21-r01-start-mobile.png"), full_page=True)

                    # Exercise a real Chromium tab-focus transition while the
                    # race is moving. The second page is deliberately a blank
                    # tab; no game state is injected or changed by the test.
                    page.keyboard.down("d")
                    page.wait_for_timeout(300)
                    before_blur = navigator.competition_position()
                    if before_blur["x"] <= state["x"] or before_blur["race_time"] <= state["race_time"]:
                        raise AssertionError(f"R01 keyboard movement/timer did not advance before blur: {before_blur}")
                    focus_tab = context.new_page()
                    focus_tab.set_content("<title>Focus test tab</title><p>Background page for focus simulation.</p>")
                    focus_tab.bring_to_front()
                    page.wait_for_timeout(350)
                    blur_started_at = time.monotonic()
                    focus_state = page.evaluate("() => ({visibility_state: document.visibilityState, hidden: document.hidden, has_focus: document.hasFocus()})")
                    focus_tab.close()
                    if focus_state["hidden"] or not focus_state["has_focus"]:
                        page.bring_to_front()
                        page.wait_for_timeout(350)
                        page.keyboard.up("d")
                        after_blur = navigator.competition_position()
                        if after_blur.get("clock_paused") or after_blur["race_time"] - before_blur["race_time"] > 0.55:
                            raise AssertionError(f"Race timer did not pause/resume across Chromium tab focus: before={before_blur}, after={after_blur}")
                        page.wait_for_timeout(250)
                        after_release = navigator.competition_position()
                        if abs(after_release["x"] - after_blur["x"]) > 3:
                            raise AssertionError(f"Movement input remained active after focus restoration: before={after_blur}, after={after_release}")
                        race_metrics["focus_pause_wall_seconds"] += time.monotonic() - blur_started_at
                        result["focus_pause_browser_test"] = {"status": "passed", "during_other_tab": focus_state}
                        page.screenshot(path=str(artifact_dir / "web-v21-r01-focus-restored-mobile.png"), full_page=True)
                    else:
                        page.keyboard.up("d")
                        result["focus_pause_browser_test"] = {
                            "status": "not_tested",
                            "reason": "headless Chromium did not hide or blur the game page when another context page was foregrounded",
                            "during_other_tab": focus_state,
                        }

                    def walk_competition_to(target, timeout=12):
                        deadline = time.monotonic() + timeout
                        last_progress = time.monotonic()
                        last_position = None
                        while time.monotonic() < deadline:
                            state = navigator.competition_position()
                            if state["screen"] == 3:
                                return state
                            dx = target[0] - state["x"]
                            dy = target[1] - state["y"]
                            if abs(dx) <= 18 and abs(dy) <= 18:
                                return state
                            position = (state["x"], state["y"])
                            if last_position is None or abs(position[0] - last_position[0]) + abs(position[1] - last_position[1]) > 1:
                                last_position = position
                                last_progress = time.monotonic()
                            elif time.monotonic() - last_progress > 2.0:
                                raise AssertionError(f"R01 movement blocked near target {target}: {state}")
                            touch_walk_to(target, timeout=max(1, deadline - time.monotonic()))
                            page.wait_for_timeout(60)
                        state = navigator.competition_position()
                        raise AssertionError(f"Timed out walking R01 waypoint {target}: {state}")

                    offset_x = (state["world_width"] - 1280.0) * 0.5
                    # Follow the painted lower approach and jump the full-width rail.
                    for x, y in ((300, 514), (405, 501), (465, 486)):
                        state = walk_competition_to((offset_x + x, y))
                    state = touch_walk_to((offset_x + 525, 452), jump=True)
                    mark_race_stage("low_hurdle_cleared", state)
                    page.screenshot(path=str(artifact_dir / "web-v21-r01-obstacle-mobile.png"), full_page=True)
                    for x, y in ((540, 436), (545, 400), (500, 364), (405, 338),
                                 (305, 309), (270, 275), (280, 243), (345, 209)):
                        state = walk_competition_to((offset_x + x, y))
                    if state["checkpoint_index"] < 1:
                        raise AssertionError(f"Middle checkpoint did not activate: {state}")
                    mark_race_stage("checkpoint", state)
                    race_checkpoint = tuple(state["race_checkpoint"])
                    touch_walk_to((race_checkpoint[0] + 30, race_checkpoint[1]))
                    state = navigator.competition_position()
                    checkpoint_x = state["checkpoint_position"][0] + state["checkpoint_size"][0] * 0.5
                    checkpoint_y = state["checkpoint_position"][1] + state["checkpoint_size"][1] * 0.5
                    race_time_before_recovery = state["race_time"]
                    touch_tap(round(checkpoint_x), round(checkpoint_y))
                    page.wait_for_timeout(100)
                    state = navigator.competition_position()
                    if abs(state["x"] - race_checkpoint[0]) > 2 or state["race_time"] < race_time_before_recovery:
                        raise AssertionError(f"Checkpoint recovery failed to preserve race state: {state}")
                    for width, height, label in ((1280, 720, "1280x720"), (1630, 870, "1630x870")):
                        page.set_viewport_size({"width": width, "height": height})
                        page.wait_for_timeout(400)
                        resized_state = navigator.competition_position()
                        checkpoint_rect = (*resized_state["checkpoint_position"], *resized_state["checkpoint_size"])
                        jump_rect = (*resized_state["action_position"], *resized_state["action_size"])
                        back_rect = (*resized_state["back_position"], *resized_state["back_size"])
                        for name, rect in (("checkpoint", checkpoint_rect), ("jump", jump_rect)):
                            x, y, rect_width, rect_height = rect
                            if x < 0 or y < 0 or x + rect_width > width or y + rect_height > height:
                                raise AssertionError(f"R01 {name} control is clipped at {label}: {rect}")
                        if checkpoint_rect[1] < back_rect[1] + back_rect[3] + 2:
                            raise AssertionError(f"R01 back/checkpoint controls overlap at {label}: back={back_rect}, checkpoint={checkpoint_rect}")
                        if checkpoint_rect[1] + checkpoint_rect[3] >= jump_rect[1]:
                            raise AssertionError(f"R01 checkpoint and jump controls overlap at {label}")
                        expected_checkpoint = ((resized_state["world_width"] - 1280.0) * 0.5 + 280, 243)
                        if any(abs(actual - expected) > 2 for actual, expected in zip(resized_state["race_checkpoint"], expected_checkpoint)):
                            raise AssertionError(f"R01 saved checkpoint drifted after resize at {label}: {resized_state}")
                        touch_tap(round(checkpoint_rect[0] + checkpoint_rect[2] * 0.5),
                                  round(checkpoint_rect[1] + checkpoint_rect[3] * 0.5))
                        page.wait_for_timeout(150)
                        recovered_state = navigator.competition_position()
                        if abs(recovered_state["x"] - expected_checkpoint[0]) > 2 or abs(recovered_state["y"] - expected_checkpoint[1]) > 2:
                            raise AssertionError(f"R01 resized recovery missed the visible checkpoint at {label}: {recovered_state}")
                        page.screenshot(path=str(artifact_dir / f"web-v21-r01-checkpoint-{label}.png"), full_page=True)
                    page.set_viewport_size({"width": 844, "height": 390})
                    page.wait_for_timeout(400)
                    state = navigator.competition_position()
                    offset_x = (state["world_width"] - 1280.0) * 0.5
                    # Keep to the right of the high log, then follow the far bend.
                    for x, y in ((445, 182), (560, 168), (650, 177), (715, 204),
                                 (735, 234), (755, 258), (770, 289), (790, 334),
                                 (910, 344), (1010, 333), (1073, 307), (1090, 274),
                                 (1072, 239), (1030, 204), (1004, 172), (1015, 148),
                                 (1050, 124), (1068, 111), (1100, 84)):
                        state = walk_competition_to((offset_x + x, y))
                        if x == 650:
                            page.screenshot(path=str(artifact_dir / "web-r01-rotating-sweeper-mobile.png"), full_page=True)
                        if x == 790:
                            mark_race_stage("high_log_passed", state)
                    if state["checkpoint_index"] != 2:
                        raise AssertionError(f"Both ordered checkpoints were not reached: {state}")
                    state = wait_competition_screen(3)
                    if state["clock_running"] is not False or state["race_time"] <= 0.0:
                        raise AssertionError(f"Finish did not stop the clock and report elapsed time: {state}")
                    page.screenshot(path=str(artifact_dir / "web-v21-r01-finish-mobile.png"), full_page=True)
                    mark_race_stage("finish", state)
                    race_wall_total = time.monotonic() - race_metrics["wall_start"]
                    if race_page_started_at is not None and race_metrics["wall_start"] is not None:
                        race_start_offset = max(0.0, float(race_metrics["wall_start"]) - race_page_started_at)
                        race_video_duration = race_wall_total
                    result["r01_timing_diagnostics"] = {
                        "clock_type": "game_seconds is RaceClock monotonic elapsed time; wall_seconds uses Python monotonic time",
                        "race_wall_seconds": round(race_wall_total, 3),
                        "input_held_wall_seconds": round(race_metrics["input_held_wall_seconds"], 3),
                        "automation_and_no_input_wall_seconds": round(max(0.0, race_wall_total - race_metrics["input_held_wall_seconds"]), 3),
                        "observed_position_change_wall_seconds": round(race_metrics["observed_position_change_wall_seconds"], 3),
                        "stationary_while_input_held_wall_seconds": round(race_metrics["stationary_while_input_held_wall_seconds"], 3),
                        "sustained_block_events": race_metrics["sustained_block_events"],
                        "focus_pause_wall_seconds": round(race_metrics["focus_pause_wall_seconds"], 3),
                        "stages": race_metrics["stages"],
                        "measurement_limit": "position-change time is browser-sampled, not frame-perfect movement duration",
                    }
                    touch_tap(int(page.viewport_size["width"] * 0.5 - 104), int(page.viewport_size["height"] * 0.63 + 35))
                    state = wait_competition_screen(2)
                    if state["checkpoint_index"] != 0 or state["race_time"] > 0.3 or state["clock_running"] is not True:
                        raise AssertionError(f"Replay did not reset current race state: {state}")
                    page.screenshot(path=str(artifact_dir / "web-v21-r01-replay-mobile.png"), full_page=True)
                    touch_tap(page.viewport_size["width"] - 54, 24)
                    wait_competition_screen(0)
                    page.screenshot(path=str(artifact_dir / "web-v20-competition-hub-mobile-return.png"), full_page=True)
                    page.set_viewport_size({"width": 1280, "height": 720})
                    page.wait_for_timeout(500)
                    page.screenshot(path=str(artifact_dir / "web-v20-competition-hub-1280x720.png"), full_page=True)
                    page.set_viewport_size({"width": 1630, "height": 870})
                    page.wait_for_timeout(500)
                    page.screenshot(path=str(artifact_dir / "web-v20-competition-hub-1630x870.png"), full_page=True)
                    page.set_viewport_size({"width": 1280, "height": 720})
                    page.wait_for_timeout(300)
                    return_started_at = time.monotonic()
                    touch_tap(page.viewport_size["width"] - 70, 46)
                    page.wait_for_timeout(750)
                    while time.monotonic() < return_started_at + 3 and navigator.state_received_at <= return_started_at:
                        page.wait_for_timeout(50)
                    if navigator.position()["bridge"] is not True:
                        raise AssertionError("Returning from the competition did not restore Q001 state")
                    touch.send("Emulation.setTouchEmulationEnabled", {"enabled": False})
                    touch.detach()
                    page.set_viewport_size({"width": 1280, "height": 720})
                    competition_screenshots = {
                        "competition_gate_mobile": str(artifact_dir / "web-v20-life-island-gate-mobile.png"),
                        "competition_hub_mobile": str(artifact_dir / "web-v20-competition-hub-mobile.png"),
                        "r01_briefing_mobile": str(artifact_dir / "web-v21-r01-briefing-mobile.png"),
                        "r01_start_mobile": str(artifact_dir / "web-v21-r01-start-mobile.png"),
                        "r01_obstacle_mobile": str(artifact_dir / "web-v21-r01-obstacle-mobile.png"),
                        "r01_finish_mobile": str(artifact_dir / "web-v21-r01-finish-mobile.png"),
                        "r01_replay_mobile": str(artifact_dir / "web-v21-r01-replay-mobile.png"),
                        "competition_hub_after_return_mobile": str(artifact_dir / "web-v20-competition-hub-mobile-return.png"),
                        "competition_hub_1280x720": str(artifact_dir / "web-v20-competition-hub-1280x720.png"),
                        "competition_hub_1630x870": str(artifact_dir / "web-v20-competition-hub-1630x870.png"),
                    }
                    result.update(competition_screenshots)

                if os.environ.get("WEB_TEST_RACE_ONLY", "").lower() in {"1", "true", "yes"}:
                    result["r01_touch_video"] = str(artifact_dir / "r01-full-touch-race.webm") if video_dir_value else "not_recorded"
                    print(json.dumps(result, ensure_ascii=False, indent=2), flush=True)
                    return 0

                with tempfile.TemporaryDirectory(prefix="wonder-isle-seed-planted-") as temp_dir:
                    fixture_path = Path(temp_dir) / "seed-planted-save.json"
                    subprocess.run(
                        [
                            godot_bin,
                            "--headless",
                            "--path",
                            str(Path(__file__).resolve().parent.parent),
                            "--script",
                            "tests/create_seed_planted_web_save.gd",
                            "--",
                            str(fixture_path),
                        ],
                        check=True,
                        capture_output=True,
                        text=True,
                    )
                    inject_save_fixture(page, save_key, fixture_path)
                    seed_stage_save = page.evaluate(
                        """async key => new Promise((resolve, reject) => {
                            const opening = indexedDB.open('/userfs');
                            opening.onerror = () => reject(opening.error);
                            opening.onsuccess = () => {
                                const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                const request = transaction.objectStore('FILE_DATA').get(key);
                                request.onsuccess = () => {
                                    const bytes = new Uint8Array(request.result.contents);
                                    resolve(JSON.parse(new TextDecoder().decode(bytes)));
                                };
                                request.onerror = () => reject(request.error);
                            };
                        })""",
                        save_key,
                    )
                    if seed_stage_save.get("seed_planted") is not True:
                        raise AssertionError("The browser did not load the seed-planted stage fixture")
                    page.screenshot(path=str(seed_planted_screenshot_path), full_page=True)
                    result["q002_seed_planted_screenshot"] = str(seed_planted_screenshot_path)

                    with tempfile.TemporaryDirectory(prefix="wonder-isle-q005-") as temp_dir:
                        fixture_path = Path(temp_dir) / "q005-turtle-garden-save.json"
                        subprocess.run(
                            [
                                godot_bin,
                                "--headless",
                                "--path",
                                str(Path(__file__).resolve().parent.parent),
                                "--script",
                                "tests/create_q005_web_save.gd",
                                "--",
                                str(fixture_path),
                            ],
                            check=True,
                            capture_output=True,
                            text=True,
                        )
                        inject_save_fixture(page, save_key, fixture_path)
                        turtle_save = page.evaluate(
                            """async key => new Promise((resolve, reject) => {
                                const opening = indexedDB.open('/userfs');
                                opening.onerror = () => reject(opening.error);
                                opening.onsuccess = () => {
                                    const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                    const request = transaction.objectStore('FILE_DATA').get(key);
                                    request.onsuccess = () => {
                                        const bytes = new Uint8Array(request.result.contents);
                                        resolve(JSON.parse(new TextDecoder().decode(bytes)));
                                    };
                                    request.onerror = () => reject(request.error);
                                };
                            })""",
                            save_key,
                        )
                        if turtle_save.get("q005_watered") is not False or turtle_save.get("pond_opened") is not True:
                            raise AssertionError(
                                "The browser did not load the Q005 turtle-garden fixture: "
                                + json.dumps(turtle_save, ensure_ascii=False)
                            )
                        page.screenshot(path=str(turtle_garden_screenshot_path), full_page=True)
                        result["q005_turtle_garden_screenshot"] = str(turtle_garden_screenshot_path)

                        # Play the complete Q005 interaction in the browser: water,
                        # collect all three blooms without a redundant tray drag, then
                        # carry the bouquet to the turtle and deliver it.
                        # Cross at the center of the bridge, then approach the
                        # watering point from the south with timing margin for WebGL.
                        print(f"Q005 start: {navigator.position()}", flush=True)
                        navigator.go(("y", 339), ("x", 770), ("x", 820), ("x", 900), ("x", 960), ("y", 500), ("x", 975))
                        print(f"Q005 watering point: {navigator.position()}", flush=True)
                        page.screenshot(path=str(artifact_dir / "web-q005-at-watering-point.png"), full_page=True)
                        page.mouse.click(1_214, 662)
                        page.wait_for_timeout(180)
                        page.screenshot(path=str(turtle_growth_screenshot_path), full_page=True)
                        # Godot WebFS commits writes to IndexedDB asynchronously.
                        watered_save = {}
                        for _ in range(24):
                            watered_save = page.evaluate(
                                """async key => new Promise((resolve, reject) => {
                                    const opening = indexedDB.open('/userfs');
                                    opening.onerror = () => reject(opening.error);
                                    opening.onsuccess = () => {
                                        const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                        const request = transaction.objectStore('FILE_DATA').get(key);
                                        request.onsuccess = () => resolve(JSON.parse(new TextDecoder().decode(new Uint8Array(request.result.contents))));
                                        request.onerror = () => reject(request.error);
                                    };
                                })""",
                                save_key,
                            )
                            if watered_save.get("q005_watered") is True:
                                break
                            page.wait_for_timeout(500)
                        if watered_save.get("q005_watered") is not True:
                            raise AssertionError("The bottom-right control did not water the Q005 garden")
                        # Approach the first bloom from the south-west, then
                        # walk east from flower to flower. Keep each pickup a
                        # separate right-thumb action so the test matches play.
                        navigator.go(("x", 1028), ("y", 480))
                        page.mouse.click(1_214, 662)
                        page.wait_for_timeout(180)
                        page.screenshot(path=str(turtle_collection_screenshot_path), full_page=True)
                        collected_save = {}
                        for _ in range(24):
                            collected_save = page.evaluate(
                                """async key => new Promise((resolve, reject) => {
                                    const opening = indexedDB.open('/userfs');
                                    opening.onerror = () => reject(opening.error);
                                    opening.onsuccess = () => {
                                        const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                        const request = transaction.objectStore('FILE_DATA').get(key);
                                        request.onsuccess = () => resolve(JSON.parse(new TextDecoder().decode(new Uint8Array(request.result.contents))));
                                        request.onerror = () => reject(request.error);
                                    };
                                })""",
                                save_key,
                            )
                            plant_flags = collected_save.get("q005_plants_collected", [])
                            if isinstance(plant_flags, list) and sum(bool(flag) for flag in plant_flags) == 1:
                                break
                            page.wait_for_timeout(500)
                        plant_flags = collected_save.get("q005_plants_collected", [])
                        if not isinstance(plant_flags, list) or sum(bool(flag) for flag in plant_flags) != 1:
                            raise AssertionError("The Q005 plant was not collected after watering through the browser")
                        if collected_save.get("q005_plant_slots") != plant_flags or collected_save.get("q005_completed") is True:
                            raise AssertionError("Harvesting must leave the flower in its bed and wait for bouquet delivery")

                        for harvest_step in range(1, 3):
                            expected_count = harvest_step + 1
                            # Walk to the next uncollected flower with real keys;
                            # the saved flags choose the target, not elapsed time.
                            remaining_id = next(
                                index for index, collected in enumerate(plant_flags) if not collected
                            )
                            # A ready interaction is a single action. Retrying the
                            # click while IndexedDB is still committing can harvest
                            # the neighboring flower too and advance the live quest
                            # before the test observes the saved count.
                            navigator.go(("y", 520), ("x", (1028, 1080, 1132)[remaining_id]))
                            navigator.move_until_ready("w", "采花")
                            page.mouse.click(1_214, 662)
                            harvested_save = {}
                            for _ in range(24):
                                harvested_save = page.evaluate(
                                    """async key => new Promise((resolve, reject) => {
                                        const opening = indexedDB.open('/userfs');
                                        opening.onerror = () => reject(opening.error);
                                        opening.onsuccess = () => {
                                            const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                            const request = transaction.objectStore('FILE_DATA').get(key);
                                            request.onsuccess = () => resolve(JSON.parse(new TextDecoder().decode(new Uint8Array(request.result.contents))));
                                            request.onerror = () => reject(request.error);
                                        };
                                    })""",
                                    save_key,
                                )
                                plant_flags = harvested_save.get("q005_plants_collected", [])
                                if isinstance(plant_flags, list) and sum(bool(flag) for flag in plant_flags) >= expected_count:
                                    break
                                page.wait_for_timeout(500)
                            page.screenshot(
                                path=str(artifact_dir / f"web-q005-harvest-{harvest_step + 1}.png"),
                                full_page=True,
                            )
                            plant_flags = harvested_save.get("q005_plants_collected", [])
                            if not isinstance(plant_flags, list) or sum(bool(flag) for flag in plant_flags) < expected_count:
                                raise AssertionError(f"The browser must collect flower {expected_count}/3; latest save: " + json.dumps(harvested_save, ensure_ascii=False))
                        harvested_save = {}
                        for _ in range(24):
                            harvested_save = page.evaluate(
                                """async key => new Promise((resolve, reject) => {
                                    const opening = indexedDB.open('/userfs');
                                    opening.onerror = () => reject(opening.error);
                                    opening.onsuccess = () => {
                                        const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                        const request = transaction.objectStore('FILE_DATA').get(key);
                                        request.onsuccess = () => resolve(JSON.parse(new TextDecoder().decode(new Uint8Array(request.result.contents))));
                                        request.onerror = () => reject(request.error);
                                    };
                                })""",
                                save_key,
                            )
                            if harvested_save.get("q005_plants_collected") == [True, True, True]:
                                break
                            page.wait_for_timeout(500)
                        if harvested_save.get("q005_plants_collected") != [True, True, True]:
                            raise AssertionError(
                                "The browser must allow the full three-flower harvest; latest save: "
                                + json.dumps(harvested_save, ensure_ascii=False)
                            )
                        if harvested_save.get("q005_harvest_delivered") is True or harvested_save.get("q005_completed") is True:
                            raise AssertionError("A full harvest must still wait for the turtle delivery interaction")
                        page.screenshot(path=str(turtle_bouquet_screenshot_path), full_page=True)

                        # The turtle walks a patrol while flowers are collected.
                        # Chase its current position with ordinary WASD input;
                        # a stale fixed coordinate can leave the player outside
                        # the interaction radius even after completing the loop.
                        # Leave the eastern rock from its open western side
                        # before chasing the patrolling NPC.
                        navigator.go(("x", 1090), ("y", 420))
                        navigator.pursue_turtle()
                        page.screenshot(path=str(artifact_dir / "web-q005-at-turtle.png"), full_page=True)
                        page.mouse.click(1_214, 662)
                        page.wait_for_timeout(180)
                        delivered_save = {}
                        for _ in range(12):
                            delivered_save = page.evaluate(
                                """async key => new Promise((resolve, reject) => {
                                    const opening = indexedDB.open('/userfs');
                                    opening.onerror = () => reject(opening.error);
                                    opening.onsuccess = () => {
                                        const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                        const request = transaction.objectStore('FILE_DATA').get(key);
                                        request.onsuccess = () => resolve(JSON.parse(new TextDecoder().decode(new Uint8Array(request.result.contents))));
                                        request.onerror = () => reject(request.error);
                                    };
                                })""",
                                save_key,
                            )
                            if delivered_save.get("q005_harvest_delivered") is True:
                                break
                            page.wait_for_timeout(500)
                        if delivered_save.get("q005_harvest_delivered") is not True or delivered_save.get("q005_completed") is not True:
                            raise AssertionError(
                                "Interacting with the turtle must deliver the bouquet and complete Q005; "
                                + json.dumps({"saved": delivered_save, "runtime": navigator.position()}, ensure_ascii=False)
                            )
                        page.screenshot(path=str(turtle_delivery_screenshot_path), full_page=True)
                        result["q005_watered_browser_flow"] = "passed"
                        result["q005_growth_screenshot"] = str(turtle_growth_screenshot_path)
                        result["q005_collection_screenshot"] = str(turtle_collection_screenshot_path)
                        result["q005_bouquet_screenshot"] = str(turtle_bouquet_screenshot_path)
                        result["q005_delivery_screenshot"] = str(turtle_delivery_screenshot_path)

                with tempfile.TemporaryDirectory(prefix="wonder-isle-q012-") as temp_dir:
                    fixture_path = Path(temp_dir) / "q012-ending-save.json"
                    subprocess.run(
                        [
                            godot_bin,
                            "--headless",
                            "--path",
                            str(Path(__file__).resolve().parent.parent),
                            "--script",
                            "tests/create_q012_web_save.gd",
                            "--",
                            str(fixture_path),
                        ],
                        check=True,
                        capture_output=True,
                        text=True,
                    )
                    # Load the Q012 fixture into both storage layers atomically from
                    # the test's point of view, without racing the live game tab.
                    inject_save_fixture(page, SAVE_KEY, fixture_path)
                    page.screenshot(path=str(ending_screenshot_path), full_page=True)

                    page.mouse.click(800, 600)
                    # Follow the open grass above the cottage using observed
                    # coordinates, then approach until interaction is ready.
                    # Fixed key durations can stop outside the rabbit's range
                    # on a slower browser and falsely report a save failure.
                    navigator.axis("y", 340)
                    navigator.axis("x", 590)
                    navigator.move_until_ready("w", "庆祝")
                    # Retry the right-thumb interaction in place to tolerate
                    # small browser frame-rate differences without walking
                    # away from the target.
                    for _ in range(6):
                        page.mouse.click(1_214, 662)
                        page.wait_for_timeout(350)
                    page.screenshot(path=str(artifact_dir / "web-q012-at-rabbit.png"), full_page=True)
                    page.wait_for_timeout(1_500)
                    page.screenshot(path=str(artifact_dir / "web-q012-after-interact.png"), full_page=True)
                    page.wait_for_timeout(6_000)
                    page.reload(wait_until="load", timeout=60_000)
                    page.wait_for_selector("canvas", timeout=60_000)
                    page.wait_for_timeout(3_000)
                    page.screenshot(path=str(artifact_dir / "web-q012-after-refresh.png"), full_page=True)
                    saved_ending = page.evaluate(
                        """async key => new Promise((resolve, reject) => {
                            const opening = indexedDB.open('/userfs');
                            opening.onerror = () => reject(opening.error);
                            opening.onsuccess = () => {
                                const transaction = opening.result.transaction('FILE_DATA', 'readonly');
                                const request = transaction.objectStore('FILE_DATA').get(key);
                                request.onsuccess = () => {
                                    const bytes = new Uint8Array(request.result.contents);
                                    resolve(JSON.parse(new TextDecoder().decode(bytes)));
                                };
                                request.onerror = () => reject(request.error);
                            };
                        })""",
                        save_key,
                    )
                    if saved_ending.get("q012_completed") is not True:
                        raise AssertionError(
                            "The browser did not persist Q012: "
                            f"{saved_ending.get('q012_completed')}; console errors: {result['console_errors']}"
                        )
                    result["q012_browser_flow"] = "passed"
                    page.screenshot(path=str(completed_screenshot_path), full_page=True)
                    result["q012_ending_screenshot"] = str(ending_screenshot_path)
                    result["q012_complete_screenshot"] = str(completed_screenshot_path)

                    with tempfile.TemporaryDirectory(prefix="wonder-isle-q011-complete-") as temp_dir:
                        fixture_path = Path(temp_dir) / "q011-complete-save.json"
                        subprocess.run(
                            [
                                godot_bin,
                                "--headless",
                                "--path",
                                str(Path(__file__).resolve().parent.parent),
                                "--script",
                                "tests/create_q011_complete_web_save.gd",
                                "--",
                                str(fixture_path),
                            ],
                            check=True,
                            capture_output=True,
                            text=True,
                        )
                        complete_fixture = base64.b64encode(fixture_path.read_bytes()).decode("ascii")
                        page.evaluate(
                            """async ({key, payload}) => new Promise((resolve, reject) => {
                                const binary = atob(payload);
                                const contents = new Int8Array(binary.length);
                                for (let index = 0; index < binary.length; index++) {
                                    contents[index] = binary.charCodeAt(index);
                                }
                                const opening = indexedDB.open('/userfs');
                                opening.onerror = () => reject(opening.error);
                                opening.onsuccess = () => {
                                    const transaction = opening.result.transaction('FILE_DATA', 'readwrite');
                                    const store = transaction.objectStore('FILE_DATA');
                                    const request = store.get(key);
                                    request.onsuccess = () => {
                                        const record = request.result || {};
                                        record.timestamp = new Date();
                                        record.contents = contents;
                                        store.put(record, key);
                                    };
                                    transaction.oncomplete = resolve;
                                    transaction.onerror = () => reject(transaction.error);
                                };
                            })""",
                            {"key": save_key, "payload": complete_fixture},
                        )
                        page.reload(wait_until="load", timeout=60_000)
                        page.wait_for_selector("canvas", timeout=60_000)
                        page.wait_for_timeout(3_000)
                        page.screenshot(path=str(final_island_screenshot_path), full_page=True)
                        result["q011_all_tasks_complete_screenshot"] = str(final_island_screenshot_path)
                        page.mouse.click(950, 50)
                        page.wait_for_timeout(500)
                        page.screenshot(path=str(build_adjustment_screenshot_path), full_page=True)
                        result["q011_build_adjustment_screenshot"] = str(build_adjustment_screenshot_path)

                failure_page = context.new_page()
                failure_page.add_init_script(
                    """(() => {
                        try { delete Navigator.prototype.serviceWorker; } catch (_) {}
                        try { delete navigator.serviceWorker; } catch (_) {}
                        Object.defineProperty(window, 'Engine', {
                            configurable: true,
                            get() { return undefined; },
                            set(engineClass) {
                                Object.defineProperty(window, 'Engine', {
                                    configurable: true,
                                    writable: true,
                                    value: engineClass,
                                });
                                engineClass.getMissingFeatures = () => [
                                    'WebGL2 - Check web browser configuration and hardware support',
                                ];
                            },
                        });
                    })();"""
                )
                failure_page.goto(
                    f"http://127.0.0.1:{server.server_port}/index.html",
                    wait_until="load",
                    timeout=60_000,
                )
                failure_page.locator("#status-notice").wait_for(state="visible", timeout=10_000)
                failure_notice = failure_page.locator("#status-notice").inner_text()
                expected_failure_help = (
                    "WebGL2（浏览器图形加速）",
                    "chrome://settings/system",
                    "chrome://gpu",
                    "使用图形加速",
                )
                if any(fragment not in failure_notice for fragment in expected_failure_help):
                    raise AssertionError(
                        f"WebGL2 failure notice lacks clear Chinese troubleshooting steps: {failure_notice}"
                    )
                notice_dimensions = failure_page.locator("#status-notice").evaluate(
                    "element => ({height: element.clientHeight, scrollHeight: element.scrollHeight, width: element.clientWidth, scrollWidth: element.scrollWidth})"
                )
                if (
                    notice_dimensions["scrollHeight"] > notice_dimensions["height"] + 1
                    or notice_dimensions["scrollWidth"] > notice_dimensions["width"] + 1
                ):
                    raise AssertionError(
                        f"WebGL2 troubleshooting text is clipped: {notice_dimensions}"
                    )
                result["webgl2_failure_notice_test"] = "passed"
                result["webgl2_failure_notice_dimensions"] = notice_dimensions
                fallback_screenshot = artifact_dir / "webgl2-fallback.png"
                failure_page.screenshot(path=str(fallback_screenshot), full_page=True)
                result["webgl2_fallback_screenshot"] = str(fallback_screenshot)
                failure_page.close()
            finally:
                context.close()
                if video_dir_value and race_video is not None:
                    raw_video = Path(race_video.path())
                    output_video = artifact_dir / "r01-full-touch-race.webm"
                    if race_start_offset is not None and race_video_duration is not None:
                        subprocess.run(
                            ["ffmpeg", "-y", "-ss", str(race_start_offset), "-i", str(raw_video), "-t", str(race_video_duration), "-c", "copy", str(output_video)],
                            check=True,
                            capture_output=True,
                            text=True,
                        )
                    else:
                        race_video.save_as(str(output_video))
                browser.close()
    finally:
        server.shutdown()
        server.server_close()
        server_thread.join(timeout=2)

    print(json.dumps(result, ensure_ascii=False, indent=2))
    if result.get("http_status") != 200:
        raise AssertionError(f"Unexpected HTTP status: {result.get('http_status')}")
    if result.get("title") != "奇趣小岛":
        raise AssertionError(f"Unexpected page title: {result.get('title')}")
    for error_key in ("console_errors", "page_errors", "request_failures"):
        if result[error_key]:
            raise AssertionError(f"Browser reported {error_key}: {result[error_key]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
