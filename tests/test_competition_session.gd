extends SceneTree

var failures: Array[String] = []
var session: Control
var island: Control
var close_count := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/competition/CompetitionSession.tscn") as PackedScene
	_expect(packed != null, "V2.0 competition scene loads")
	if packed == null:
		_quit_with_report()
		return
	session = packed.instantiate() as Control
	root.add_child(session)
	session.close_requested.connect(_on_close_requested)
	await process_frame
	_expect(session.get("screen") == 0, "session opens in the hub")
	_expect(session.call("_nearest_hub_entry") == "exit", "hub spawn is beside the life-island bridge exit")
	_expect(not session.get("action_button").visible, "hub does not duplicate the persistent life-island exit button")
	session.set("player_position", Vector2(640.0, 242.0))
	_expect(session.call("_nearest_hub_entry") == "single", "single-player entrance is reachable")
	session.call("_update_buttons")
	_expect(session.get("action_button").visible, "single-player action appears at the race entrance")
	session.call("_on_action_pressed")
	_expect(session.get("screen") == 1, "single-player entrance opens the R01 briefing")
	_expect(not session.get("race_clock").running, "race clock stays stopped during the briefing")
	_expect(session.get("action_button").text == "开始挑战", "briefing offers a clear start action")
	session.call("_on_action_pressed")
	_expect(session.get("screen") == 4, "start action begins the countdown")
	_expect(session.get("player_position") == session.call("_race_start_position"), "R01 starts at the start line")
	_expect(not session.get("race_clock").running, "clock remains stopped during countdown")
	await create_timer(3.2).timeout
	_expect(session.get("screen") == 2 and session.get("race_clock").running, "clock starts when countdown ends")
	await create_timer(0.08).timeout
	_expect(session.get("race_clock").elapsed_seconds() > 0.0, "race clock uses elapsed monotonic time")
	var jump = session.get("jump_motion")
	_expect(jump.start(), "jump can be started before losing focus")
	jump.advance(jump.duration * 0.25)
	session.set("touch_direction", Vector2.RIGHT)
	Input.action_press("move_right")
	var focus_out_position: Vector2 = session.get("player_position")
	var focus_out_jump_height: float = jump.height()
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var paused_time: float = session.get("race_clock").elapsed_seconds()
	var paused_at_usec: int = session.get("race_clock").paused_at_usec
	session.call("_notification", Node.NOTIFICATION_APPLICATION_PAUSED)
	await create_timer(0.08).timeout
	_expect(session.get("race_clock").paused and absf(session.get("race_clock").elapsed_seconds() - paused_time) < 0.025, "window focus loss pauses the race timer")
	_expect(session.get("race_clock").paused_at_usec == paused_at_usec, "duplicate platform pause notifications do not restart the pause interval")
	session.call("_physics_process", 0.08)
	_expect(session.get("player_position") == focus_out_position and is_zero_approx(jump.height() - focus_out_jump_height), "blur during a jump freezes the player and airborne height")
	_expect(session.get("touch_direction") == Vector2.ZERO and not Input.is_action_pressed("move_right"), "focus loss clears joystick and held keyboard movement")
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	session.call("_notification", Node.NOTIFICATION_APPLICATION_RESUMED)
	_expect(not session.get("race_clock").paused and session.get("race_clock").running, "window focus regain resumes the race timer")
	var resumed_time: float = session.get("race_clock").elapsed_seconds()
	await create_timer(0.08).timeout
	_expect(session.get("race_clock").elapsed_seconds() > resumed_time, "the clock continues once after duplicate resume notifications")
	_expect(session.get("player_position") == focus_out_position, "cleared input does not resume moving the player")
	jump.advance(jump.duration * 0.25)
	_expect(jump.height() >= 50.0, "jump has a distinct airborne height")
	var before_air_move: Vector2 = session.get("player_position")
	Input.action_press("move_right")
	session.call("_physics_process", 0.05)
	Input.action_release("move_right")
	_expect(session.get("player_position") != before_air_move and jump.active, "movement remains available during a jump")
	var low_hurdle: Vector2 = session.call("_low_hurdle_position")
	_expect(not session.call("_blocked_by_obstacle", low_hurdle, session.get("player_position")), "airborne player can cross the low hurdle")
	jump.advance(jump.duration * 0.5)
	_expect(not jump.active and jump.just_landed, "jump reaches the landing state")
	var route: PackedVector2Array = session.call("_race_points")
	var hurdle_forward := (route[4] - route[2]).normalized()
	_expect(not session.call("_blocked_by_obstacle", low_hurdle - hurdle_forward * 4.0, low_hurdle + hurdle_forward * 4.0), "player can retreat from the low hurdle")
	_expect(session.call("_blocked_by_obstacle", low_hurdle + hurdle_forward * 4.0, low_hurdle - hurdle_forward * 4.0), "ground movement cannot cross the low hurdle")
	jump.start()
	jump.advance(jump.duration * 0.5)
	var high_log: Vector2 = session.call("_high_log_position")
	_expect(session.call("_blocked_by_obstacle", high_log, session.get("player_position")), "jumping does not disable high-log collision")
	jump.active = false
	session.set("screen", 2)
	session.set("sweep_bar_angle", 0.0)
	var sweep_center: Vector2 = session.call("_sweep_bar_position")
	_expect(not session.call("_sweep_bar_blocks", sweep_center), "rotating sweep leaves a clear timing window through the center")
	session.set("sweep_bar_angle", PI * 0.5)
	_expect(session.call("_sweep_bar_blocks", sweep_center), "sweeping bar blocks the center while crossing the road")
	jump.start()
	jump.advance(jump.duration * 0.5)
	_expect(not session.call("_sweep_bar_blocks", sweep_center), "jumping clears the rotating sweep")
	jump.active = false
	var mud_center: Vector2 = session.call("_mud_patch_position")
	var mud_side := Vector2.RIGHT.rotated(float(session.call("_mud_patch_angle"))).orthogonal()
	_expect(session.call("_is_in_mud", mud_center), "mud patch slows runners who choose the direct line")
	_expect(not session.call("_is_in_mud", mud_center + mud_side * 26.0), "mud patch keeps a dry edge for players who steer around it")
	session.set("player_position", session.call("_rainbow_boost_position"))
	session.call("_update_rainbow_boost")
	_expect(session.get("rainbow_boost_remaining") > 1.0 and not session.get("rainbow_boost_ready"), "rainbow strip grants a time-limited speed boost once per run")
	var cp: Vector2 = session.call("_checkpoint_positions")[0]
	var cp_direction := (route[11] - route[9]).normalized()
	session.set("last_player_position", cp - cp_direction * 4.0)
	session.set("player_position", cp + cp_direction * 4.0)
	session.call("_update_checkpoints")
	_expect(session.get("checkpoint_index") == 1, "middle checkpoint activates at its route marker")
	var elapsed_before_recovery: float = session.get("race_clock").elapsed_seconds()
	session.call("_return_to_checkpoint")
	_expect(session.get("player_position") == session.get("race_checkpoint"), "manual recovery returns to the latest safe marker")
	_expect(session.get("race_clock").elapsed_seconds() >= elapsed_before_recovery, "checkpoint recovery preserves the running timer")
	var checkpoint_focus_position: Vector2 = session.get("player_position")
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await create_timer(0.06).timeout
	_expect(session.get("player_position") == checkpoint_focus_position and session.get("race_clock").paused, "focus loss after checkpoint recovery keeps the player at the safe marker")
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_expect(session.get("race_clock").running and not session.get("race_clock").paused, "focus regain after checkpoint recovery resumes the same race")
	# Unit-level crossing setup; real browser gameplay is exercised separately.
	session.set("checkpoint_index", 2)
	session.set("route_segment", route.size() - 2)
	var goal: Vector2 = session.call("_race_finish_position")
	session.set("player_position", goal + Vector2(-5, 5))
	Input.action_press("move_right")
	Input.action_press("move_up")
	session.call("_physics_process", 0.06)
	Input.action_release("move_right")
	Input.action_release("move_up")
	_expect(session.get("screen") == 3, "reaching the goal opens the result card")
	_expect(not session.get("race_clock").running, "finishing stops the race clock")
	_expect(session.get("race_elapsed_at_finish") > 0.0, "finish records the current run time")
	_expect(session.get("replay_button").visible, "finish offers a replay")
	_expect(session.get("return_hub_button").visible, "finish offers a return to the hub")
	var completed_time: float = session.get("race_elapsed_at_finish")
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_expect(not session.get("race_clock").running and absf(session.get("race_clock").elapsed_seconds() - completed_time) < 0.025, "focus changes after finish do not restart or change the result")
	session.call("_start_race")
	_expect(session.get("screen") == 4 and session.get("checkpoint_index") == 0 and not session.get("race_clock").running, "replay resets race and checkpoint state before countdown")
	_expect(session.get("jump_motion").height() == 0.0, "replay clears airborne state")
	_test_resized_race()
	session.call("_return_to_hub")
	_expect(session.get("screen") == 0 and not session.get("race_clock").running, "returning to the hub releases race state")
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	session.call("_notification", Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_expect(session.get("screen") == 0 and not session.get("race_clock").running, "focus changes in the hub do not leave a paused race timer")
	session.set("player_position", Vector2(320.0, 270.0))
	session.call("_on_action_pressed")
	_expect(str(session.get("message")).contains("准备比赛"), "AI entrance is clearly marked as unavailable")
	session.set("player_position", Vector2(998.0, 285.0))
	session.call("_on_action_pressed")
	_expect(str(session.get("message")).contains("好友竞技即将开放"), "friends entrance is clearly marked as unavailable")
	session.call("_on_back_pressed")
	_expect(close_count == 1, "hub can return to the life island")
	if session != null and is_instance_valid(session):
		session.queue_free()
	await process_frame
	var main_script := load("res://scripts/boot/main.gd") as Script
	island = main_script.new() as Control
	root.add_child(island)
	await process_frame
	var state = island.get("game_state")
	state.reset()
	island.set("player_position", Vector2(190.0, 440.0))
	island.call("_update_interact_button")
	_expect(island.get("interaction_button_label") == "先修小桥", "life-island gate explains Q001 lock")
	island.call("_try_collect_nearby")
	_expect(island.get("competition_session") == null, "unfinished Q001 cannot enter competition")
	for board_id in range(3):
		state.collect_board(board_id)
		state.place_board(board_id, board_id)
	island.call("_update_interact_button")
	_expect(island.get("interaction_button_label") == "去竞技岛", "Q001 completion unlocks the gate")
	island.call("_try_collect_nearby")
	var opened = island.get("competition_session")
	_expect(opened != null, "life island enters the separate competition session")
	_expect(state.is_complete() and not state.is_q012_complete(), "competition entry leaves first-stage quest state intact")
	if opened != null:
		opened.emit_signal("close_requested")
	_expect(island.get("competition_session") == null, "competition returns to the existing life-island scene")
	island.queue_free()
	await process_frame
	_quit_with_report()

func _test_resized_race() -> void:
	# Resize in both directions with an active checkpoint. The player's route,
	# saved recovery point and obstacles must stay in the same coordinate frame.
	session.call("_update_world_layout", Vector2(1280, 720))
	session.call("_physics_process", 3.1)
	var route: PackedVector2Array = session.call("_race_points")
	var cp: Vector2 = session.call("_checkpoint_positions")[0]
	var direction := (route[11] - route[9]).normalized()
	session.set("last_player_position", cp - direction * 4.0)
	session.set("player_position", cp + direction * 4.0)
	session.call("_update_checkpoints")
	session.call("_return_to_checkpoint")
	var start_offset: Vector2 = session.get("player_position") - session.call("_race_start_position")
	var low_offset: Vector2 = session.call("_low_hurdle_position") - session.call("_race_start_position")
	var high_offset: Vector2 = session.call("_high_log_position") - session.call("_race_start_position")
	for view in [Vector2(1630, 870), Vector2(844, 390), Vector2(932, 430), Vector2(1280, 720)]:
		session.call("_update_world_layout", view)
		var start: Vector2 = session.call("_race_start_position")
		_expect((session.get("player_position") - start).is_equal_approx(start_offset), "resize preserves player progress at %s" % view)
		_expect((session.call("_low_hurdle_position") - start).is_equal_approx(low_offset), "resize keeps low hurdle aligned at %s" % view)
		_expect((session.call("_high_log_position") - start).is_equal_approx(high_offset), "resize keeps high log aligned at %s" % view)
		session.set("player_position", session.get("player_position") + Vector2(20, 0))
		session.call("_return_to_checkpoint")
		_expect(session.get("player_position").is_equal_approx(session.call("_checkpoint_positions")[0]), "resized recovery returns to visible checkpoint at %s" % view)
	# Before the first marker, the saved checkpoint is the start line.
	session.call("_start_race")
	session.call("_update_world_layout", Vector2(844, 390))
	_expect(session.get("race_checkpoint").is_equal_approx(session.call("_race_start_position")), "resize before checkpoint preserves the saved start line")
	session.call("_update_world_layout", Vector2(1280, 720))

func _on_close_requested() -> void:
	close_count += 1

func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures.append(description)
		push_error("FAIL: " + description)

func _quit_with_report() -> void:
	if failures.is_empty():
		print("COMPETITION TESTS PASS")
	else:
		printerr("COMPETITION TESTS FAIL: %d/%d" % [failures.size(), 12])
	quit(0 if failures.is_empty() else 1)
