extends SceneTree

var failures := 0
var save_path := ""
var main


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for index in range(max(args.size() - 1, 0)):
		if str(args[index]) == "--test-save-path":
			save_path = str(args[index + 1])
			break
	call_deferred("_run")


func _run() -> void:
	if save_path.is_empty():
		_fail("Q006 runtime test requires --test-save-path")
		_finish()
		return
	var scene := load("res://scenes/boot/Main.tscn")
	main = scene.instantiate()
	root.size = Vector2i(1280, 720)
	root.add_child(main)
	await process_frame
	_expect(main.get("save_path") == save_path, "Q006 runtime must use the isolated save path")
	main._restart_game()
	_complete_q002_runtime()
	_expect(main.game_state.can_start_q006(), "Q002 completion must unlock Q006 at runtime")
	_expect(not main.game_state.is_pond_complete(), "Q006 runtime must not require Q003")
	_expect(not main.game_state.is_q004_complete(), "Q006 runtime must not require Q004")
	_expect(not main.game_state.is_q005_complete(), "Q006 runtime must not require Q005")
	_expect(not main._can_use_q006_build_mode(), "Q006 must remain hidden until the main story is complete")
	_expect(not main.build_button.visible, "the build button must stay hidden while the fox and pond stories remain")

	main._toggle_build_mode()
	_expect(not main.build_mode, "the build mode must not interrupt an active main story task")
	_complete_main_story_runtime()
	_expect(main._can_use_q006_build_mode(), "the main story must unlock Q006 runtime controls")
	_expect(not main._can_use_q007_side_task(), "the shell task must remain hidden until Q006 is complete")
	_expect(not main._should_show_q006_slots(), "legacy fixed slots must stay hidden outside build mode")
	main._toggle_build_mode()
	_expect(main.build_mode, "the build button must enter Q006 build mode")
	_expect(main._should_show_q006_slots(), "the free garden plot must be visible in build mode")
	_expect(main._task_prompt_text() == "任务：布置花园装饰。已完成 0/3。", "Q006 build prompt must be visible")
	_expect(main._task_stage_label() == "主线 6/7", "the garden decoration task must be identified as the sixth main-story step")
	_expect(main._task_action_hint_text().contains("两座岛的空草地"), "the decoration instruction must allow free placement on either island")
	for decor_id in range(3):
		var scenic_spot: Vector2 = main.Q006_DECOR_SUGGESTIONS[decor_id][0]
		_expect(main._q006_decor_drop_is_valid(decor_id, scenic_spot), "each decoration should have a clear suggested spot suited to its garden role")
	for material_position in main.Q009_MATERIAL_POSITIONS:
		_expect(not main._q006_decor_drop_is_valid(0, material_position), "free decoration must preserve each optional birdhouse material pickup")
	for seed_position in main.Q010_SEED_POSITIONS:
		_expect(not main._q006_decor_drop_is_valid(0, seed_position), "free decoration must preserve each optional seed pickup")
	_expect(not main._q006_decor_drop_is_valid(0, main.Q009_BIRDHOUSE_POSITION), "free decoration must keep the birdhouse delivery space open")
	_expect(main._q006_decor_drop_is_valid(0, Vector2(410, 472)), "the fence must be placeable beside the cottage")
	_expect(main._q006_decor_drop_is_valid(2, Vector2(642, 430)), "the lantern must be placeable beside the footpath while leaving the bridge approach open")
	_expect(not main._q006_decor_drop_is_valid(0, main.HOUSE_POSITION), "a decoration must not cover the cottage")
	_expect(not main._q006_decor_drop_is_valid(0, main.POND_RECT.get_center()), "a decoration must not be placed in the pond")

	# Use the current map's curated, collision-safe suggestions so this runtime
	# test follows the same valid placement space shown to players.
	var decor_positions := [
		main.Q006_DECOR_SUGGESTIONS[0][0],
		main.Q006_DECOR_SUGGESTIONS[1][0],
		main.Q006_DECOR_SUGGESTIONS[2][0],
	]
	var first_inventory := _center(main._q006_decor_inventory_rect(0))
	_mouse_button(first_inventory, true)
	_expect(main.dragging_q006_decor == 0, "Q006 inventory input must start decoration dragging")
	_mouse_motion(Vector2(800, 400))
	_mouse_button(Vector2(800, 400), false)
	_expect(not main.game_state.q006_decor_placed[0], "an invalid decoration release must not place it")
	_expect(main.game_state.q006_decor_inventory[0], "an invalid decoration release must preserve inventory")

	_mouse_button(first_inventory, true)
	_mouse_motion(main.Q005_PLANT_POSITIONS[0])
	_expect(not main._q006_decor_drop_is_valid(0, main.Q005_PLANT_POSITIONS[0]), "a decoration must not cover the flower garden")
	_mouse_button(main.Q005_PLANT_POSITIONS[0], false)
	_expect(main.game_state.q006_decor_inventory[0], "a blocked drop must remain available in the tray")

	_mouse_button(first_inventory, true)
	_mouse_motion(decor_positions[0])
	_expect(main._q006_decor_drop_is_valid(0, decor_positions[0]), "the garden area must accept a valid free position")
	_expect(main._q006_decor_slot_at(decor_positions[0]) == 0, "the green placement preview must follow the pointer rather than fixed slots")
	_mouse_button(decor_positions[0], false)
	_expect(main.game_state.q006_decor_placed[0] and main.game_state.q006_decor_positions[0] == decor_positions[0], "the fence must be stored at the selected coordinate")
	_expect(_read_save().get("q006_decor_positions")[0] == [decor_positions[0].x, decor_positions[0].y], "valid free placement must save the exact coordinate immediately")

	for decor_id in [1, 2]:
		_mouse_button(_center(main._q006_decor_inventory_rect(decor_id)), true)
		_mouse_motion(decor_positions[decor_id])
		_expect(main._q006_decor_drop_is_valid(decor_id, decor_positions[decor_id]), "each decoration must accept a distinct open position")
		_mouse_button(decor_positions[decor_id], false)
		_expect(main.game_state.q006_decor_placed[decor_id] and main.game_state.q006_decor_positions[decor_id] == decor_positions[decor_id], "each decoration must retain its selected coordinate")

	_expect(main.game_state.is_q006_complete(), "three runtime decoration placements must complete Q006")
	_expect(main.game_state.q006_windmill_unlocked, "Q006 runtime completion must unlock the windmill")
	_expect(main.game_state.can_start_q012(), "Q006 completion must start the main story ending step")
	_expect(main._task_stage_label() == "主线 7/7", "the ending interaction must be identified as the seventh main-story step")
	_expect(main._task_prompt_text() == "最后一步：走到兔子身边，点右下角“庆祝”。", "Q006 completion must clearly guide the player to the ending")
	_expect(main.interact_button.text == "庆祝", "Q006 completion must expose the named final action")
	_expect(main.build_button.visible and main.build_button.text == "调整装饰", "decoration editing must remain available before the ending interaction")
	main._toggle_build_mode()
	_expect(main.build_mode, "the player must be able to re-enter decoration mode immediately after Q006 completes")
	main._toggle_build_mode()
	_expect(not main.build_mode, "the player must be able to return to the Q012 ending step")
	main.q006_decor_drag_start_screen_position = Vector2(100, 100)
	main.q006_decor_drag_moved = false
	main._update_q006_decor_drag(Vector2(110, 100))
	_expect(not main.q006_decor_drag_moved, "small pointer jitter below the screen threshold must remain a tap")
	main._update_q006_decor_drag(Vector2(113, 100))
	_expect(main.q006_decor_drag_moved, "a deliberate screen-space drag must be recognized consistently")
	main.q006_decor_drag_moved = false
	_expect(not main._can_use_q007_side_task(), "optional tasks must wait until the main story ending")
	_expect(not main._can_use_q009_side_task(), "the birdhouse task must stay hidden until the shell is found")
	_expect(not main._can_use_q010_side_task(), "the seed task must stay hidden until the birdhouse is complete")
	_expect(not main._can_use_q008_side_task(), "the path task must stay hidden until seed collection is complete")
	_expect(not main._can_use_q011_mode(), "the arrange mode must stay hidden until the path is complete")
	_expect(_read_save().get("q006_windmill_unlocked") == true, "Q006 reward must save immediately")
	main.player_position = Vector2.ZERO
	main._try_collect_nearby()
	_expect(not main.game_state.is_q012_complete(), "the ending must require reaching the rabbit")
	main.player_position = main.Q012_RABBIT_POSITION
	main._update_interact_button()
	_expect(main.interaction_button_ready, "the celebration action must become ready beside the rabbit")
	main._try_collect_nearby()
	_expect(main.game_state.is_q012_complete(), "interacting with the rabbit must complete Q012")
	_expect(main.celebration_remaining > 0.0 and main.task_transition_remaining > 0.0, "the final story action must start the celebration transition")
	_expect(_read_save().get("q012_completed") == true, "the ending completion must save immediately")
	_expect(main._can_use_q007_side_task(), "the ending must unlock optional exploration")
	main.celebration_remaining = 0.0
	main._refresh_build_controls()
	_expect(main.build_button.visible, "the build control must return after the ending")
	_expect(not main._should_show_q011_area_contents(), "Q011 tray slots must stay hidden before the start button is pressed")
	main._toggle_build_mode()
	_expect(main.build_mode, "the build button must remain available for post-ending editing")
	main._toggle_build_mode()
	_expect(not main.build_mode, "the build button must exit Q006 build mode")
	_expect(main._task_prompt_text() == "主线故事完成！可选支线：到池塘边寻找隐藏贝壳。", "the first side task must be labeled optional after the ending")
	main._toggle_build_mode()
	_expect(main.build_mode, "the player must be able to re-enter decoration mode after the ending")

	var moved_position := Vector2(1040, 580)
	_mouse_button(decor_positions[1], true)
	_expect(main.dragging_q006_decor == 1, "a placed decoration must start a move drag")
	_mouse_motion(moved_position)
	_expect(main._q006_decor_drop_is_valid(1, moved_position), "a placed decoration must move to another open patch")
	_mouse_button(moved_position, false)
	_expect(main.game_state.q006_decor_positions[1] == moved_position, "moving a decoration must store its new coordinate")
	_expect(_read_save().get("q006_decor_positions")[1] == [1040.0, 580.0], "moving a decoration must save its new coordinate")

	_mouse_button(decor_positions[0], true)
	_mouse_button(decor_positions[0], false)
	_expect(not main.game_state.q006_decor_placed[0], "a direct click must collect a placed decoration without entering a separate mode")
	_expect(main.game_state.q006_decor_inventory[0], "a direct click must return the decoration to the tray")
	_expect(main.game_state.is_q006_complete(), "collecting after completion must not roll back Q006")
	_mouse_button(_center(main._q006_decor_inventory_rect(0)), true)
	_mouse_motion(decor_positions[0])
	_mouse_button(decor_positions[0], false)
	_expect(main.game_state.q006_decor_placed[0] and main.game_state.q006_decor_positions[0] == decor_positions[0], "a removed decoration must be reusable at a chosen position")

	main._restart_game()
	_expect(not main.game_state.is_q006_complete(), "restart must reset Q006")
	_expect(not main.game_state.is_q012_complete(), "restart must reset the main story ending")
	_expect(main.game_state.q006_decor_inventory == [false, false, false], "restart must remove Q006 inventory")
	_expect(not main.game_state.q006_windmill_unlocked, "restart must remove the windmill reward")
	main.queue_free()
	await process_frame
	_finish()

func _complete_q002_runtime() -> void:
	for board_id in range(3):
		main.game_state.collect_board(board_id)
		main.game_state.place_board(board_id, board_id)
	main.game_state.collect_seed()
	main.game_state.plant_seed()
	main._save_game()


func _complete_main_story_runtime() -> void:
	for wood_id in range(3):
		main.game_state.collect_wood(wood_id)
		main.game_state.deliver_wood(wood_id)
	for stone_id in range(3):
		main.game_state.place_pond_stone(stone_id)
	main.game_state.water_q005()
	for plant_id in range(3):
		main.game_state.collect_q005_plant(plant_id)
		main.game_state.place_q005_plant(plant_id, plant_id)
	main.game_state.deliver_q005_harvest()
	main._save_game()


func _center(rect: Rect2) -> Vector2:
	return rect.position + rect.size / 2.0


func _mouse_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = pressed
	main._input(event)


func _mouse_motion(position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = position
	main._input(event)


func _read_save():
	if not FileAccess.file_exists(save_path):
		return null
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return null
	return JSON.parse_string(file.get_as_text())


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


func _fail(message: String) -> void:
	failures += 1
	push_error("[Q006RuntimeTest] " + message)


func _finish() -> void:
	if failures == 0:
		print("[Q006RuntimeTest] PASS")
	else:
		push_error("[Q006RuntimeTest] FAIL: %d assertions" % failures)
	quit(failures)
