#!/usr/bin/env python3
"""Exercise free decoration with Chromium touch events at mobile landscape sizes."""

from __future__ import annotations

import functools
import json
import os
import shutil
import sys
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright
from browser_navigation import Navigator
from test_web_preview import inject_save_fixture
from web_save_namespace import SAVE_KEY


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, _format: str, *_args: object) -> None:
        pass


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: test_q006_touch_browser.py <web-export-directory>", file=sys.stderr)
        return 2
    project_root = Path(__file__).resolve().parent.parent
    build_dir = Path(sys.argv[1]).resolve()
    fixture = Path(os.environ.get("WONDER_ISLE_Q012_SAVE", ""))
    if not fixture.is_file():
        print("WONDER_ISLE_Q012_SAVE must point to a genuine Q012 save", file=sys.stderr)
        return 2
    fixture_data = json.loads(fixture.read_text(encoding="utf-8"))
    if fixture_data.get("q006_completed") is not True or fixture_data.get("q012_completed") is not True:
        print("The save must have Q006 and Q012 completed", file=sys.stderr)
        return 2

    artifacts = Path(os.environ.get("WEB_TEST_ARTIFACTS", "/tmp/v21c-touch-artifacts"))
    artifacts.mkdir(parents=True, exist_ok=True)
    server = ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(QuietHandler, directory=str(build_dir)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    failures: list[str] = []
    passed: list[str] = []
    try:
        with sync_playwright() as playwright:
            launch: dict[str, object] = {"headless": True}
            chromium = os.environ.get("CHROMIUM_PATH")
            if chromium:
                launch["executable_path"] = chromium
            browser = playwright.chromium.launch(**launch)
            for width, height in ((844, 390), (932, 430)):
                context_options: dict[str, object] = {
                    "viewport": {"width": width, "height": height},
                    "device_scale_factor": 1,
                    "is_mobile": True,
                    "has_touch": True,
                    "service_workers": "block",
                }
                if os.environ.get("Q006_RECORD_VIDEO", "").lower() in {"1", "true", "yes"}:
                    context_options["record_video_dir"] = str(artifacts / "video")
                    context_options["record_video_size"] = {"width": width, "height": height}
                context = browser.new_context(**context_options)
                page = context.new_page()
                errors: list[str] = []
                page.on("console", lambda message: errors.append(f"console {message.type}: {message.text}") if message.type == "error" else None)
                page.on("pageerror", lambda error: errors.append(str(error)))
                navigator = Navigator(page, (build_dir / "index.html").read_text(encoding="utf-8"))
                page.goto(f"http://127.0.0.1:{server.server_port}/index.html?test_telemetry=1", wait_until="load", timeout=60_000)
                # The production mobile launch gate intentionally waits for a
                # trusted user gesture before booting the WebGL game.
                page.get_by_role("button", name="开始游戏").tap()
                page.wait_for_selector("canvas", timeout=60_000)
                # Wait for the actual game instance (and its WebFS database)
                # before replacing the isolated origin's save fixture.
                try:
                    navigator.wait_for_fresh_state(timeout=60)
                except AssertionError:
                    page.screenshot(path=str(artifacts / f"q006-touch-{width}x{height}-startup-failure.png"), full_page=True)
                    raise AssertionError(f"{width}x{height}: mobile startup emitted no game telemetry; browser errors={errors}")
                inject_save_fixture(page, SAVE_KEY, fixture)
                page.goto(f"http://127.0.0.1:{server.server_port}/index.html?test_telemetry=1", wait_until="load", timeout=60_000)
                page.get_by_role("button", name="开始游戏").tap()
                page.wait_for_selector("canvas", timeout=60_000)
                state = navigator.wait_for_fresh_state(timeout=60)
                if state["test_save_data"].get("q012_completed") is not True:
                    raise AssertionError(f"{width}x{height}: genuine save did not restore")

                cdp = context.new_cdp_session(page)
                cdp.send("Emulation.setTouchEmulationEnabled", {"enabled": True, "maxTouchPoints": 2})

                def screen_world(logical_x: float, logical_y: float) -> tuple[int, int]:
                    rect = page.locator("canvas").bounding_box()
                    if rect is None:
                        raise AssertionError("Godot canvas is not visible")
                    fit_scale = max(rect["width"] / 1280.0, rect["height"] / 720.0)
                    return (
                        round(rect["x"] + logical_x * fit_scale),
                        round(rect["y"] + rect["height"] / 2 + (logical_y - 360.0) * fit_scale),
                    )

                def screen_ui(logical_x: float, logical_y: float) -> tuple[int, int]:
                    rect = page.locator("canvas").bounding_box()
                    if rect is None:
                        raise AssertionError("Godot canvas is not visible")
                    scale = min(rect["width"] / 1280.0, rect["height"] / 720.0)
                    return round(rect["x"] + logical_x * scale), round(rect["y"] + logical_y * scale)

                def tap_ui(logical_x: float, logical_y: float, touch_id: int = 1) -> None:
                    x, y = screen_ui(logical_x, logical_y)
                    cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": x, "y": y, "id": touch_id, "radiusX": 7, "radiusY": 7, "force": 1}]})
                    cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})

                def touch_drag(source: tuple[float, float], target: tuple[float, float], name: str) -> None:
                    x0, y0 = screen_world(*source)
                    x1, y1 = screen_world(*target)
                    cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": x0, "y": y0, "id": 1, "radiusX": 8, "radiusY": 8, "force": 1}]})
                    for step in range(1, 13):
                        x = round(x0 + (x1 - x0) * step / 12)
                        y = round(y0 + (y1 - y0) * step / 12)
                        cdp.send("Input.dispatchTouchEvent", {"type": "touchMove", "touchPoints": [{"x": x, "y": y, "id": 1, "radiusX": 8, "radiusY": 8, "force": 1}]})
                        page.wait_for_timeout(35)
                    page.screenshot(path=str(artifacts / f"q006-touch-{width}x{height}-{name}-preview.png"), full_page=True)
                    cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
                    page.wait_for_timeout(1000)

                rect = page.locator("canvas").bounding_box()
                ui_scale = min(rect["width"] / 1280.0, rect["height"] / 720.0)
                visible_logical_width = rect["width"] / ui_scale
                tap_ui(visible_logical_width - 330.0, 52.0)
                page.wait_for_timeout(350)
                mode_state = navigator.position()
                if mode_state.get("build_mode") is not True:
                    page.screenshot(path=str(artifacts / f"q006-touch-{width}x{height}-mode-failure.png"), full_page=True)
                    raise AssertionError(f"{width}x{height}: touch did not enter decoration mode; state={mode_state}; canvas={rect}; tap={screen_ui(visible_logical_width - 330.0, 52.0)}")
                source = tuple(navigator.position()["test_save_data"]["q006_decor_positions"][0])
                valid_target = (1030, 210)
                touch_drag(source, valid_target, "valid")
                valid_state = navigator.position()["test_save_data"]
                actual = valid_state["q006_decor_positions"][0]
                if abs(actual[0] - valid_target[0]) > 2.0 or abs(actual[1] - valid_target[1]) > 2.0:
                    raise AssertionError(f"{width}x{height}: touch drag failed: {valid_state['q006_decor_positions']}")
                passed.append(f"{width}x{height}: touch entered build mode and moved decoration to safe grass")

                # A second finger taps the tray while finger one drags: the game must
                # keep the drag pointer stable and persist only the valid drop.
                before = list(valid_state["q006_decor_positions"][0])
                x0, y0 = screen_world(*valid_target)
                x1, y1 = screen_world(240, 570)  # uncollected Q009 branch pickup is protected
                tray_x, tray_y = screen_ui(951, 634)
                cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": x0, "y": y0, "id": 1, "radiusX": 8, "radiusY": 8, "force": 1}]})
                cdp.send("Input.dispatchTouchEvent", {"type": "touchMove", "touchPoints": [{"x": x1, "y": y1, "id": 1, "radiusX": 8, "radiusY": 8, "force": 1}]})
                cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [
                    {"x": x1, "y": y1, "id": 1, "radiusX": 8, "radiusY": 8, "force": 1},
                    {"x": tray_x, "y": tray_y, "id": 2, "radiusX": 8, "radiusY": 8, "force": 1},
                ]})
                page.wait_for_timeout(100)
                cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
                page.wait_for_timeout(1000)
                final_save = navigator.position()["test_save_data"]
                if final_save["q006_decor_positions"][0] != before:
                    raise AssertionError(f"{width}x{height}: multi-touch invalid drop changed saved position: {final_save['q006_decor_positions'][0]}")
                if final_save["q006_decor_placed"][0] is not True or final_save["q006_decor_inventory"][0] is not False:
                    raise AssertionError(f"{width}x{height}: multi-touch invalid drop lost the placed decoration: {final_save['q006_decor_inventory']}")
                if errors:
                    raise AssertionError(f"{width}x{height}: browser errors: {errors}")
                passed.append(f"{width}x{height}: invalid protected drop and multi-touch retain placement")
                page.screenshot(path=str(artifacts / f"q006-touch-{width}x{height}-final.png"), full_page=True)
                video_path = page.video.path() if page.video is not None else None
                context.close()
                if video_path:
                    shutil.copy2(video_path, artifacts / f"q006-touch-{width}x{height}.webm")
            browser.close()
    finally:
        server.shutdown()
    print(json.dumps({"passed": passed, "failures": failures, "screenshots": str(artifacts)}, ensure_ascii=False, indent=2))
    return 0 if not failures else 1


if __name__ == "__main__":
    raise SystemExit(main())
