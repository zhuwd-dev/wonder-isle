extends SceneTree

var failures := 0
var save_path := ""
var main


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for index in range(max(args.size() - 1, 0)):
		if str(args[index]) == "--test-save-path":
			save_path = str(args[index + 1])
	call_deferred("_run")


func _run() -> void:
	if save_path.is_empty():
		_fail("animal interaction test requires --test-save-path")
		_finish()
		return
	main = load("res://scenes/boot/Main.tscn").instantiate()
	root.size = Vector2i(1280, 720)
	root.add_child(main)
	await process_frame
	_expect(main.get("save_path") == save_path, "animal interaction test must use its isolated save")
	main._restart_game()
	main.player_position = main.Q012_RABBIT_POSITION
	main._update_interact_button()
	_expect(main.interaction_button_label == "问兔子", "the initial rabbit remains the active Q001 guide")
	main._try_collect_nearby()
	_expect(main.rabbit_dialog_open and main.message.contains("帮我修好小桥"), "the initial rabbit still explains Q001 on demand")
	_expect(main.game_state.to_save_data().has("q012_completed") and not main.game_state.to_save_data().has("animal_interaction_cooldowns"), "greetings do not add save fields")

	_complete_through_q005()
	main.game_state.place_q006_decoration(0, 0)
	main.game_state.place_q006_decoration(1, 1)
	main.game_state.place_q006_decoration(2, 2)
	_expect(main.game_state.can_start_q012(), "fixture has reached the Q012 celebration")
	main.game_state.complete_q012()
	main.celebration_remaining = 0.0
	main.player_position = main.RABBIT_HOME_POSITION
	main._update_interact_button()
	_expect(main.interaction_button_label == "问兔子", "after the finale the rabbit is a low-key optional interaction")
	main._try_collect_nearby()
	_expect(main.message.contains("谢谢你和大家一起建设小岛"), "rabbit greeting reflects the completed island")
	_expect(main._should_show_hud_message(), "rabbit feedback is visible as a non-modal message toast")
	var rabbit_message: String = main.message
	main._try_collect_nearby()
	_expect(main.message == rabbit_message, "rapid repeat taps do not reset or repeat the rabbit toast")
	_expect(main.animal_interaction_cooldowns.has("rabbit"), "rabbit ambient response has a transient cooldown")
	main._tick_animal_interaction_cooldowns(1.0)
	main._try_collect_nearby()
	_expect(main.animal_interaction_cooldowns.has("rabbit"), "cooldown remains active before its duration elapses")
	main._tick_animal_interaction_cooldowns(2.6)
	main._try_collect_nearby()
	_expect(main.animal_interaction_cooldowns.has("rabbit"), "a greeting becomes available again after the cooldown")

	main.player_position = main.HOUSE_POSITION
	main._try_collect_nearby()
	_expect(main.message.contains("狐狸：新家真舒服"), "fox greeting is linked to the completed cottage")
	_complete_q009()
	for seed_id in range(3):
		main.game_state.collect_q010_seed(seed_id)
	main._save_game()
	main.player_position = Vector2(600, 470)
	_expect(main._nearby_ambient_animal_id() == "bird", "when fox and bird ranges overlap, the closest animal is selected")
	main.player_position = Vector2(800, 100)
	_expect(main._nearby_ambient_animal_id().is_empty(), "leaving all animal ranges clears the optional interaction target")
	main.player_position = main.Q009_BIRD_POSITION
	main._try_collect_nearby()
	_expect(main.message.contains("小鸟：新家很温暖"), "bird greeting reflects the completed birdhouse and island progress")
	main.player_position = main.Q005_TURTLE_POSITION
	main._try_collect_nearby()
	_expect(main.message.contains("乌龟：花园布置得真漂亮"), "turtle greeting reflects the completed garden without moving the turtle")
	_expect(main.turtle_position == main.Q005_TURTLE_POSITION, "ambient interaction does not enable turtle patrol")
	_expect(main.game_state.to_save_data().get("q012_completed") == true, "ambient interactions leave task completion intact")

	main.queue_free()
	await process_frame
	_finish()


func _complete_through_q005() -> void:
	for board_id in range(3):
		main.game_state.collect_board(board_id)
		main.game_state.place_board(board_id, board_id)
	main.game_state.collect_seed()
	main.game_state.plant_seed()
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


func _complete_q009() -> void:
	main.game_state.collect_q007_shell()
	for material_id in range(3):
		main.game_state.collect_q009_material(material_id)
	for _delivery_id in range(3):
		main.game_state.deliver_next_q009_material()


func _expect(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		push_error("[AnimalInteractionRuntimeTest] " + detail)


func _fail(detail: String) -> void:
	failures += 1
	push_error("[AnimalInteractionRuntimeTest] " + detail)


func _finish() -> void:
	if failures == 0:
		print("[AnimalInteractionRuntimeTest] PASS")
	else:
		push_error("[AnimalInteractionRuntimeTest] FAIL: %d assertions" % failures)
	quit(failures)
