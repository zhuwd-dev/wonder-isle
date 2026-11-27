extends Control

const GameState = preload("res://scripts/game/game_state.gd")
const IslandGuidance = preload("res://scripts/game/island_guidance.gd")
const AnimalInteraction = preload("res://scripts/game/animal_interaction.gd")
const GroundFocus = preload("res://scripts/visual/ground_focus.gd")
const SceneArt = preload("res://scripts/visual/scene_art_registry.gd")
const UI_FONT = preload("res://assets/fonts/NotoSansCJKsc-Regular.otf")
const PlayerAnimation = preload("res://scripts/visual/player_animation.gd")
const CompetitionSessionScene: PackedScene = preload("res://scenes/competition/CompetitionSession.tscn")
const MOUSE_FRAMES: SpriteFrames = preload("res://assets/art/animation/mouse-frames.tres")
const MOUSE_IDLE_FRAMES: SpriteFrames = preload("res://assets/art/animation/mouse-idle-frames.tres")
const MOUSE_ART: Texture2D = preload("res://assets/art/characters/mouse.png")
const RABBIT_ART: Texture2D = preload("res://assets/art/characters/rabbit.png")
const FOX_ART: Texture2D = preload("res://assets/art/characters/fox.png")
const TURTLE_ART: Texture2D = preload("res://assets/art/characters/turtle.png")
const BIRD_ART: Texture2D = preload("res://assets/art/characters/bird.png")
const ISLAND_BACKGROUND: Texture2D = preload("res://assets/art/environment/floating-garden-bg.jpg")
const BRIDGE_ART: Texture2D = preload("res://assets/art/environment/bridge/woodland-footbridge-complete.png")
const PLANK_ART: Texture2D = preload("res://assets/art/props/weathered-planks.png")
const CRATE_ART: Texture2D = preload("res://assets/art/props/island-wood-crate.png")
const COMPETITION_GATE_ART: Texture2D = preload("res://assets/art/competition/life-island-entrance.png")
const SAVE_PATH := "user://qxisland_stage2_save.json"
const WEB_SAVE_MIRROR_KEY := "wonder-isle-save-v1"
const WEB_SAVE_MIRROR_FORMAT := "wonder-isle-save-mirror-v2"
const WORLD_SIZE := Vector2(1280, 720)
const PLAYER_SPEED := 260.0
const PLAYER_FOOT_OFFSET := Vector2(0, 36)
const PLAYER_COLLISION_HALF_WIDTH := 9.0
const PLAYER_COLLISION_HALF_DEPTH := 5.0
const PLAYER_MOVE_SUBSTEP := 4.0
const CAMERA_MIN_ZOOM := 1.0
const CAMERA_MAX_ZOOM := 1.35
const CAMERA_ZOOM_STEP := 1.2
const COLLECTION_RADIUS := 72.0
const RIVER_RECT := Rect2(700, 110, 220, 530)
const BRIDGE_RECT := Rect2(760, 330, 120, 90)
const BRIDGE_CENTER := Vector2(820, 375)
const BRIDGE_ROTATION := 0.24
# Foot-level bridge deck, including the overlapping approaches at both banks.
# The polygon follows the visible planks, rather than the ornamental railing.
var bridge_walk_polygon := PackedVector2Array([
	Vector2(690, 337), Vector2(744, 343), Vector2(820, 342),
	Vector2(900, 338), Vector2(940, 332), Vector2(940, 414),
	Vector2(900, 413), Vector2(820, 414), Vector2(744, 415), Vector2(690, 414),
])
const BRIDGE_DRAW_SIZE := Vector2(210, 136)
const BOARD_POSITIONS := [Vector2(350, 250), Vector2(475, 500), Vector2(625, 555)]
const SEED_POSITION := Vector2(1010, 350)
const FLOWERBED_POSITION := Vector2(1080, 480)
const FLOWERBED_INTERACTION_RADIUS := 76.0
const POND_RECT := Rect2(936, 270, 190, 130)
const POND_STONE_POSITIONS := [Vector2(945, 470), Vector2(1170, 340), Vector2(1170, 520)]
const POND_INSTALL_POSITIONS := [Vector2(1000, 335), Vector2(1044, 351), Vector2(1081, 331)]
# Legacy test/inspection rectangles identify the three final artwork positions.
# They are never drawn and are not used as the drag acceptance test.
const POND_SLOTS := [
	Rect2(984, 321, 32, 28),
	Rect2(1028, 337, 32, 28),
	Rect2(1065, 317, 32, 28),
]
const POND_PLACEMENT_POLYGON := [
	Vector2(971, 327), Vector2(987, 316), Vector2(1012, 311), Vector2(1040, 313),
	Vector2(1068, 317), Vector2(1092, 328), Vector2(1097, 343), Vector2(1087, 357),
	Vector2(1062, 365), Vector2(1036, 367), Vector2(1009, 363), Vector2(985, 353), Vector2(973, 342),
]
const Q005_WATERING_POINT_POSITION := Vector2(976, 520)
const Q005_WATERING_ANIMATION_DURATION := 1.5
# Give the small garden actions a forgiving touch target at browser/mobile scale.
const Q005_INTERACTION_RADIUS := 42.0
const Q005_WATERING_RADIUS := 64.0
const Q005_PLANT_POSITIONS := [Vector2(1028, 480), Vector2(1080, 480), Vector2(1132, 480)]
const Q005_PLANT_SLOTS := [
	Rect2(1012, 466, 32, 28),
	Rect2(1064, 466, 32, 28),
	Rect2(1116, 466, 32, 28),
]
const Q005_GARDEN_RECT := Rect2(1000, 438, 160, 84)
const Q005_TURTLE_POSITION := Vector2(1160, 280)
const Q005_TURTLE_INTERACTION_RADIUS := 72.0
const WOOD_POSITIONS := [Vector2(160, 330), Vector2(360, 400), Vector2(620, 540)]
const HOUSE_POSITION := Vector2(520, 500)
const HOUSE_INTERACTION_RADIUS := 88.0
const HOUSE_RECT := Rect2(448, 442, 144, 116)
const Q012_RABBIT_POSITION := Vector2(592, 226)
const POND_RIPPLE_OFFSETS := [Vector2(-34, 2), Vector2(30, -8)]
const RABBIT_HOME_POSITION := Vector2(430, 195)
const COMPETITION_GATE_POSITION := Vector2(190, 440)
const COMPETITION_GATE_RADIUS := 72.0
const Q006_DECOR_LEFT_BOUNDS := Rect2(64, 114, 652, 532)
const Q006_DECOR_LEFT_ISLAND_POLYGON := [
	Vector2(64, 148), Vector2(94, 126), Vector2(170, 118), Vector2(286, 126),
	Vector2(430, 114), Vector2(570, 126), Vector2(680, 154), Vector2(716, 220),
	Vector2(712, 570), Vector2(670, 626), Vector2(528, 642), Vector2(380, 632),
	Vector2(210, 646), Vector2(100, 616), Vector2(62, 548),
]
const Q006_DECOR_RIGHT_BOUNDS := Rect2(914, 148, 308, 484)
const Q006_DECOR_RIGHT_ISLAND_POLYGON := [
	Vector2(925, 202), Vector2(946, 176), Vector2(982, 154), Vector2(1056, 150),
	Vector2(1136, 156), Vector2(1185, 178), Vector2(1204, 216), Vector2(1214, 280),
	Vector2(1212, 455), Vector2(1198, 506), Vector2(1174, 540), Vector2(1138, 562),
	Vector2(1080, 590), Vector2(1012, 582), Vector2(964, 558), Vector2(936, 539),
	Vector2(921, 508), Vector2(918, 288),
]
const Q006_DECOR_SUGGESTIONS := [
	[Vector2(410, 472), Vector2(410, 526), Vector2(980, 422), Vector2(1185, 422)], # Fence: cottage or garden edge.
	[Vector2(980, 500), Vector2(650, 420), Vector2(1185, 480), Vector2(640, 548)], # Planter: by cottage or flowerbed.
	[Vector2(642, 430), Vector2(645, 584), Vector2(970, 540), Vector2(980, 420)], # Lantern: path or pond approach.
]
const Q006_DECOR_SLOTS := [
	Rect2(940, 547, 76, 24),
	Rect2(1034, 547, 76, 24),
	Rect2(1128, 547, 76, 24),
]
const Q006_DECOR_INVENTORY_ORIGIN := Vector2(922, 614)
const Q006_DECOR_INVENTORY_STEP := 64.0
const Q006_DRAG_THRESHOLD_SCREEN := 12.0
const Q007_SHELL_POSITION := Vector2(930, 430)
const Q007_REWARD_POSITION := Vector2(930, 430)
const Q008_PATH_MATERIAL_POSITIONS := [Vector2(938, 661), Vector2(1018, 661), Vector2(1098, 661)]
const Q008_PATH_SLOT_RECTS := [
	Rect2(532, 362, 56, 26),
	Rect2(592, 362, 56, 26),
	Rect2(652, 362, 56, 26),
]
const Q009_MATERIAL_POSITIONS := [Vector2(240, 570), Vector2(300, 300), Vector2(650, 510)]
const Q009_MATERIAL_LABELS := ["树枝", "羽毛", "草绳"]
const Q009_BIRDHOUSE_POSITION := Vector2(650, 500)
const Q009_BIRD_POSITION := Vector2(650, 465)
const Q009_BIRD_INTERACTION_RADIUS := 72.0
const Q009_BIRDHOUSE_INTERACTION_RADIUS := 82.0
const Q010_SEED_POSITIONS := [Vector2(180, 430), Vector2(550, 300), Vector2(260, 430)]
const Q010_SEED_LABELS := ["红花种子", "蓝花种子", "金色种子"]
const Q011_AREA_RECT := Rect2(196, 568, 188, 56)
const Q011_SLOT_RECTS := [
	Rect2(210, 576, 48, 24),
	Rect2(270, 576, 48, 24),
	Rect2(330, 576, 48, 24),
]
const Q011_ITEM_NAMES := ["木箱", "布包", "竹篮"]
const Q011_INVENTORY_ORIGIN := Vector2(904, 620)
const Q011_INVENTORY_STEP := 80.0
const JOYSTICK_CENTER := Vector2(96, 622)
const JOYSTICK_RADIUS := 54.0
const JOYSTICK_DEADZONE := 0.14
const JOYSTICK_HIT_RADIUS := 88.0
const INTERACT_BUTTON_SIZE := Vector2(116, 92)
const INVENTORY_PANEL_RECT := Rect2(890, 574, 264, 112)
const INVENTORY_ORIGIN := Vector2(904, 624)
const INVENTORY_STEP := 80.0
const COLLECT_SPARKLE_DURATION := 0.72
const Q005_GROWTH_DURATION := 1.4
const FREE_PLANT_GROWTH_DURATION := 12.0
const FISH_BITE_DURATION := 2.4
const BRIDGE_REPAIR_DURATION := 1.05
const CELEBRATION_DURATION := 2.4
const TASK_TRANSITION_DURATION := 1.15
const POND_INTERACTION_RADIUS := 112.0
const BRIDGE_SLOTS := [
	Rect2(785, 362, 24, 14),
	Rect2(819, 357, 24, 14),
	Rect2(851, 354, 24, 14),
]
const VISUAL_PALETTE := {
	"sky": Color("c8edf0"),
	"sky_band": Color("e7f5e7"),
	"sun": Color("ffd986"),
	"cloud": Color("fffdf1"),
	"island_grass": Color("82c77c"),
	"island_highlight": Color("b7d98b"),
	"island_shadow": Color(0.20, 0.32, 0.25, 0.24),
	"right_locked": Color("83c47a"),
	"right_open": Color("82c77c"),
	"river": Color("55b7ca"),
	"river_light": Color("a8e0d8"),
	"river_edge": Color("f2d39b"),
	"bridge_damaged": Color("6b4b37"),
	"bridge_repaired": Color("9a6940"),
	"bridge_edge": Color("e1b66f"),
	"target_idle": Color("ffe38a"),
	"target_idle_fill": Color(1.0, 0.89, 0.54, 0.16),
	"target_valid": Color("62c982"),
	"target_valid_fill": Color(0.38, 0.79, 0.51, 0.25),
	"board": Color("d5a468"),
	"board_collected": Color("f2c879"),
	"board_outline": Color("704d35"),
	"player": Color("e86c65"),
	"player_outline": Color("70363a"),
	"rabbit_request": Color("fff4df"),
	"rabbit_complete": Color("e9ffe8"),
	"panel": Color(0.99, 0.97, 0.87, 0.96),
	"panel_border": Color("c4b27d"),
	"ink": Color("294438"),
}

var game_state
var competition_session: Control
var save_path := SAVE_PATH
var save_mirror_key := WEB_SAVE_MIRROR_KEY
var save_namespace := "production"
var save_revision := 0
var mirror_revision := -1
var web_save_pending := false
var web_save_request_serial := 0
var web_save_active_request := 0
var web_save_pending_text := ""
var web_save_pending_revision := 0
var web_save_queued := false
var web_save_queued_data: Dictionary = {}
var preview_build := false
var player_position := Vector2(250, 500)
var player_facing := Vector2.RIGHT
var player_animation := PlayerAnimation.new(MOUSE_FRAMES if SceneArt.mouse_enabled() else MOUSE_IDLE_FRAMES)
var camera_center := WORLD_SIZE * 0.5
var camera_zoom := 1.0
var camera_pan_active := false
var camera_pan_touch_index := -1
var camera_pan_last_screen := Vector2.ZERO
var camera_touch_points := {}
var camera_pinch_consumed := {}
var camera_pinch_active := false
var animation_time := 0.0
var mobile_ui_scale_cache := 1.0
var player_walk_phase := 0.0
var player_is_moving := false
var turtle_position := Q005_TURTLE_POSITION
var test_telemetry_enabled := false
var test_telemetry_elapsed := 0.0
var build_revision := "local"
var test_instance_id := ""
var collect_sparkle_remaining := 0.0
var collect_sparkle_position := Vector2.ZERO
var collect_sparkle_color := Color("fff1a8")
var q005_growth_remaining := 0.0
var free_plant_growth_remaining: Array[float] = [0.0, 0.0, 0.0]
var fishing_bite_remaining := 0.0
var watering_animation_remaining := 0.0
var bridge_repair_remaining := 0.0
var celebration_remaining := 0.0
var fox_welcome_remaining := 0.0
var animal_interaction_cooldowns: Dictionary = {}
var task_transition_remaining := 0.0
var task_transition_position := Vector2.ZERO
var task_transition_text := ""
var pond_ripple_remaining := 0.0
var pond_ripple_position := Vector2(1030, 340)
var touch_direction := Vector2.ZERO
var virtual_joystick_active := false
var virtual_joystick_mouse_active := false
var virtual_joystick_touch_index := -1
var virtual_joystick_offset := Vector2.ZERO
var dragging_board := -1
var drag_position := Vector2.ZERO
var dragging_pond_stone := -1
var pond_drag_position := Vector2.ZERO
var dragging_q005_plant := -1
var q005_plant_drag_position := Vector2.ZERO
var dragging_q006_decor := -1
var q006_decor_drag_from_slot := -1
var q006_decor_drag_position := Vector2.ZERO
var q006_decor_drag_start_screen_position := Vector2.ZERO
var q006_decor_drag_moved := false
var q006_left_grass_polygon := PackedVector2Array(Q006_DECOR_LEFT_ISLAND_POLYGON)
var q006_right_grass_polygon := PackedVector2Array(Q006_DECOR_RIGHT_ISLAND_POLYGON)
var dragging_q008_path := -1
var q008_path_drag_position := Vector2.ZERO
var dragging_q011_item := -1
var q011_drag_start_position := Vector2.ZERO
var q011_drag_position := Vector2.ZERO
var build_mode := false
var q011_mode := false
var message_remaining_seconds := 0.0
var message: String = "兔子需要帮助：收集 3 块木板，修好小桥。":
	set(value):
		message = value
		message_remaining_seconds = 4.0 if not message.is_empty() else 0.0
var message_color := Color("fff7cf")
var menu_button: Button
var task_card_button: Button
var game_menu_popup: PopupMenu
var restart_confirmation: Control
var restart_confirmation_panel: PanelContainer
var restart_cancel_button: Button
var restart_confirm_button: Button
var task_details_open := false
var garden_focus: Node2D
var house_focus: Node2D
var help_focus: Node2D
var garden_focus_level := 0.0
var house_focus_level := 0.0
var rabbit_target_remaining := 0.0
var rabbit_intro_remaining := 0.0
var rabbit_help_requested := false
var rabbit_dialog_open := true
var interact_button: Button
var zoom_out_button: Button
var zoom_in_button: Button
var zoom_reset_button: Button
var interaction_button_label := ""
var interaction_button_ready := false
var interaction_button_tooltip := ""
var build_button: Button
var q011_button: Button
var panel_style_cache: Dictionary = {}
var soft_panel_style_cache: Dictionary = {}
var slot_card_style: StyleBoxFlat
var left_island_walk_polygon := PackedVector2Array([
	Vector2(58, 204), Vector2(82, 174), Vector2(132, 151), Vector2(224, 141),
	Vector2(350, 143), Vector2(486, 147), Vector2(590, 159), Vector2(651, 180),
	Vector2(682, 211), Vector2(710, 258), Vector2(714, 402), Vector2(704, 469), Vector2(686, 512),
	Vector2(658, 548), Vector2(634, 572), Vector2(601, 586), Vector2(548, 595),
	Vector2(451, 596), Vector2(350, 593), Vector2(250, 591), Vector2(170, 578),
	Vector2(116, 550), Vector2(76, 515), Vector2(54, 470), Vector2(43, 410),
	Vector2(42, 326), Vector2(46, 250),
])
var right_island_walk_polygon := PackedVector2Array([
	Vector2(920, 197), Vector2(944, 170), Vector2(980, 150), Vector2(1056, 143),
	Vector2(1137, 149), Vector2(1192, 171), Vector2(1222, 211), Vector2(1232, 280),
	Vector2(1230, 458), Vector2(1211, 514), Vector2(1182, 552), Vector2(1146, 577),
	Vector2(1080, 589), Vector2(1010, 586), Vector2(958, 573), Vector2(926, 548),
	Vector2(908, 512), Vector2(903, 288),
])
var pond_collision_polygon := PackedVector2Array([
	Vector2(952, 319), Vector2(973, 308), Vector2(1001, 303), Vector2(1032, 300),
	Vector2(1065, 303), Vector2(1090, 309), Vector2(1110, 321), Vector2(1118, 340),
	Vector2(1110, 360), Vector2(1091, 376), Vector2(1063, 386), Vector2(1035, 390),
	Vector2(1007, 386), Vector2(978, 376), Vector2(957, 360), Vector2(947, 340),
])


func _ready() -> void:
	test_telemetry_enabled = "--test-telemetry" in OS.get_cmdline_user_args()
	if test_telemetry_enabled:
		test_instance_id = str(Time.get_ticks_usec())
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--build-revision="):
			var revision := str(arg).trim_prefix("--build-revision=")
			if revision == "local" or (revision.length() in [7, 40] and revision.is_valid_hex_number(false)):
				build_revision = revision
		elif str(arg) == "--development-preview":
			preview_build = true
	var ui_theme := Theme.new()
	ui_theme.default_font = UI_FONT
	theme = ui_theme
	game_state = GameState.new()
	_configure_runtime_inputs()
	_configure_save_path()
	_load_game()
	for plant_id in range(GameState.FREE_PLANT_TOTAL):
		if game_state.free_plant_phase[plant_id] == 2:
			free_plant_growth_remaining[plant_id] = FREE_PLANT_GROWTH_DURATION
	if game_state.fishing_phase == 1:
		fishing_bite_remaining = FISH_BITE_DURATION
	rabbit_dialog_open = false
	_create_environment_focus()
	_create_controls()
	get_viewport().size_changed.connect(_layout_controls)
	get_viewport().size_changed.connect(_update_mobile_ui_scale)
	_update_mobile_ui_scale()
	_layout_controls()
	if message_remaining_seconds <= 0.0 and not message.is_empty():
		message_remaining_seconds = 4.0
	queue_redraw()
	print("奇趣小岛绘本场景加载成功")
	print("存档路径: ", save_path)


func _physics_process(delta: float) -> void:
	if competition_session != null:
		return
	animation_time += delta
	rabbit_target_remaining = maxf(0.0, rabbit_target_remaining - delta)
	rabbit_intro_remaining = maxf(0.0, rabbit_intro_remaining - delta)
	collect_sparkle_remaining = maxf(collect_sparkle_remaining - delta, 0.0)
	q005_growth_remaining = maxf(q005_growth_remaining - delta, 0.0)
	for plant_id in range(GameState.FREE_PLANT_TOTAL):
		if game_state != null and game_state.free_plant_phase[plant_id] == 2:
			free_plant_growth_remaining[plant_id] = maxf(0.0, free_plant_growth_remaining[plant_id] - delta)
			if free_plant_growth_remaining[plant_id] <= 0.0 and game_state.mature_free_plant(plant_id):
				message = "%s长大啦，可以收获了！" % Q010_SEED_LABELS[plant_id]
				message_color = Color("fff1a8")
				_save_game()
	if game_state != null and game_state.fishing_phase == 1:
		if player_position.distance_to(POND_RECT.get_center()) > POND_INTERACTION_RADIUS + 24.0:
			game_state.cancel_fishing()
			fishing_bite_remaining = 0.0
			message = "你走远了，鱼竿收好了。想钓鱼时可以再回来。"
			message_color = Color("fff7cf")
			_save_game()
		else:
			fishing_bite_remaining = maxf(0.0, fishing_bite_remaining - delta)
			if fishing_bite_remaining <= 0.0 and game_state.fish_bite():
				message = "浮漂动啦！快点互动收竿。"
				message_color = Color("fff1a8")
				_save_game()
	watering_animation_remaining = maxf(0.0, watering_animation_remaining - delta)
	bridge_repair_remaining = maxf(bridge_repair_remaining - delta, 0.0)
	celebration_remaining = maxf(celebration_remaining - delta, 0.0)
	fox_welcome_remaining = maxf(fox_welcome_remaining - delta, 0.0)
	_tick_animal_interaction_cooldowns(delta)
	task_transition_remaining = maxf(task_transition_remaining - delta, 0.0)
	pond_ripple_remaining = maxf(pond_ripple_remaining - delta, 0.0)
	player_is_moving = false
	_tick_transient_message(delta)
	if Input.is_action_just_pressed("interact"):
		_try_collect_nearby()

	var position_before_move := player_position
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_direction != Vector2.ZERO:
		direction = touch_direction
	if direction.length() > 1.0:
		direction = direction.normalized()
	if direction != Vector2.ZERO:
		player_facing = direction
		player_is_moving = _move_player_safely(direction * PLAYER_SPEED * delta)
		if player_is_moving:
			player_walk_phase = fposmod(player_walk_phase + delta * TAU * 3.2, TAU)
			_keep_player_in_view(delta)
	player_animation.update(player_position - position_before_move, delta)
	_keep_turtle_at_habitat()
	_update_environment_focus(delta)
	_update_interact_button()
	_update_interact_button_animation()
	_poll_web_save_mirror_result()
	if test_telemetry_enabled:
		test_telemetry_elapsed += delta
		if test_telemetry_elapsed >= 0.033:
			test_telemetry_elapsed = 0.0
			print("TEST_POSITION ", JSON.stringify({"x": player_position.x, "y": player_position.y, "turtle_x": turtle_position.x, "turtle_y": turtle_position.y, "action": interaction_button_label, "ready": interaction_button_ready, "message": message, "bridge": game_state.bridge_repaired, "planting_hint": _can_show_planting_hint(), "garden_focus": garden_focus_level, "house_delivery": _house_delivery_available(), "house_focus": house_focus_level, "fox_greeting": _fox_should_greet_player(), "build_mode": build_mode, "guide_stage": IslandGuidance.stage(game_state, build_mode, q011_mode), "camera_zoom": camera_zoom, "animation": player_animation.animation, "official_mouse_frames": SceneArt.mouse_enabled() and player_animation.has_complete_set(), "move_input": [direction.x, direction.y], "mobile_ui_scale": _mobile_ui_scale(), "task_details_open": task_details_open, "task_card_size": [task_card_button.size.x, task_card_button.size.y] if is_instance_valid(task_card_button) else [0.0, 0.0], "right_clear": _is_walkable(player_position + Vector2(4, 0)), "left_clear": _is_walkable(player_position + Vector2(-4, 0)), "q005_completed": game_state.is_q005_complete(), "q010_completed": game_state.is_q010_complete(), "q011_completed": game_state.is_q011_complete(), "build_revision": build_revision, "test_instance_id": test_instance_id, "test_save_data": game_state.to_save_data()}))
	queue_redraw()


func _keep_turtle_at_habitat() -> void:
	if game_state == null or not game_state.is_pond_complete():
		turtle_position = Q005_TURTLE_POSITION
		return
	# turtle.png is a single standing pose, not a crawl cycle. Keep the NPC
	# beside its pond until approved movement frames are available; do not make
	# a planted pose slide around the island.
	turtle_position = Q005_TURTLE_POSITION


func _start_collect_sparkles(position: Vector2, color := Color("fff1a8")) -> void:
	collect_sparkle_position = position
	collect_sparkle_color = color
	collect_sparkle_remaining = COLLECT_SPARKLE_DURATION
	queue_redraw()


func _start_task_transition(position: Vector2, label: String) -> void:
	task_transition_position = position
	task_transition_text = label
	task_transition_remaining = TASK_TRANSITION_DURATION
	_start_collect_sparkles(position, Color("fff1a8"))


func _character_bob(phase: float, amplitude := 1.8) -> float:
	return sin(animation_time * 2.2 + phase) * amplitude


func _character_is_blinking(phase: float) -> bool:
	var blink_cycle := fposmod(animation_time + phase, 4.2)
	return blink_cycle > 4.02 and blink_cycle < 4.16


func _tick_transient_message(delta: float) -> void:
	if message_remaining_seconds <= 0.0:
		return
	message_remaining_seconds = maxf(message_remaining_seconds - delta, 0.0)
	if message_remaining_seconds == 0.0:
		message = ""


func _input(event: InputEvent) -> void:
	if competition_session != null:
		return
	# Let modal menu and confirmation controls receive pointer/key input without
	# forwarding the same event into world movement or collection logic.
	if (game_menu_popup != null and game_menu_popup.visible) or (restart_confirmation != null and restart_confirmation.visible):
		if event is InputEventScreenTouch and not event.pressed:
			camera_touch_points.erase(event.index)
			camera_pinch_consumed.erase(event.index)
			camera_pinch_active = false
		return
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			_change_camera_zoom(CAMERA_ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / CAMERA_ZOOM_STEP, event.position)
			get_viewport().set_input_as_handled()
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			if _handle_interact_button_pointer(event.position, true):
				return
			if _is_virtual_joystick_hit(event.position) and _begin_virtual_joystick(event.position, -1, true):
				get_viewport().set_input_as_handled()
				return
			if _is_button_control_position(event.position):
				return
			_begin_world_pointer(event.position, -1)
		else:
			if camera_pan_active and camera_pan_touch_index == -1:
				_end_camera_pan()
				get_viewport().set_input_as_handled()
				return
			if _handle_interact_button_pointer(event.position, false):
				return
			if virtual_joystick_mouse_active:
				_end_virtual_joystick()
				get_viewport().set_input_as_handled()
				return
			if _is_button_control_position(event.position):
				return
			_pointer_up(_screen_to_world(event.position), event.position)
	elif event is InputEventMouseMotion:
		if virtual_joystick_mouse_active:
			_update_virtual_joystick(event.position)
		elif camera_pan_active and camera_pan_touch_index == -1:
			_update_camera_pan(event.position)
		elif dragging_board >= 0:
			drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_pond_stone >= 0:
			pond_drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_q005_plant >= 0:
			q005_plant_drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_q006_decor >= 0:
			_update_q006_decor_drag(event.position)
		elif dragging_q008_path >= 0:
			q008_path_drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_q011_item >= 0:
			q011_drag_position = _screen_to_world(event.position)
			queue_redraw()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if camera_pinch_active:
				camera_pinch_consumed[event.index] = true
				get_viewport().set_input_as_handled()
				return
			if _handle_interact_button_pointer(event.position, true):
				return
			if not virtual_joystick_active and _is_virtual_joystick_hit(event.position) and _begin_virtual_joystick(event.position, event.index, false):
				get_viewport().set_input_as_handled()
				return
			if _is_button_control_position(event.position):
				return
			if not virtual_joystick_active and not _is_world_drag_active() and _can_begin_camera_pan(_screen_to_world(event.position), event.position, true) and _screen_to_world(event.position).distance_to(_rabbit_position()) > 75.0:
				camera_touch_points[event.index] = event.position
				if camera_touch_points.size() == 2:
					_end_camera_pan()
					camera_pinch_active = true
					for index in camera_touch_points:
						camera_pinch_consumed[index] = true
					get_viewport().set_input_as_handled()
					return
			_begin_world_pointer(event.position, event.index)
		else:
			camera_touch_points.erase(event.index)
			if camera_pinch_consumed.has(event.index):
				camera_pinch_consumed.erase(event.index)
				camera_pinch_active = false
				get_viewport().set_input_as_handled()
				return
			if camera_pan_active and camera_pan_touch_index == event.index:
				_end_camera_pan()
				get_viewport().set_input_as_handled()
				return
			if _handle_interact_button_pointer(event.position, false):
				return
			if virtual_joystick_active and not virtual_joystick_mouse_active and virtual_joystick_touch_index == event.index:
				_end_virtual_joystick()
				get_viewport().set_input_as_handled()
				return
			if _is_button_control_position(event.position):
				return
			_pointer_up(_screen_to_world(event.position), event.position)
	elif event is InputEventScreenDrag:
		if camera_touch_points.has(event.index):
			if camera_pinch_active and camera_touch_points.size() == 2:
				_update_camera_pinch(event.index, event.position)
				get_viewport().set_input_as_handled()
				return
			camera_touch_points[event.index] = event.position
		if virtual_joystick_active and not virtual_joystick_mouse_active and virtual_joystick_touch_index == event.index:
			_update_virtual_joystick(event.position)
			get_viewport().set_input_as_handled()
		elif camera_pan_active and camera_pan_touch_index == event.index:
			_update_camera_pan(event.position)
			get_viewport().set_input_as_handled()
		elif dragging_board >= 0:
			drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_pond_stone >= 0:
			pond_drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_q005_plant >= 0:
			q005_plant_drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_q006_decor >= 0:
			_update_q006_decor_drag(event.position)
		elif dragging_q008_path >= 0:
			q008_path_drag_position = _screen_to_world(event.position)
			queue_redraw()
		elif dragging_q011_item >= 0:
			q011_drag_position = _screen_to_world(event.position)
			queue_redraw()


func _begin_world_pointer(screen_position: Vector2, touch_index: int) -> void:
	var world_position := _screen_to_world(screen_position)
	if _handle_rabbit_dialog_pointer(world_position):
		get_viewport().set_input_as_handled()
		return
	if _can_begin_camera_pan(world_position, screen_position):
		camera_pan_active = true
		camera_pan_touch_index = touch_index
		camera_pan_last_screen = screen_position
		get_viewport().set_input_as_handled()
		return
	_pointer_down(world_position, screen_position)


func _update_q006_decor_drag(screen_position: Vector2) -> void:
	q006_decor_drag_position = _screen_to_world(screen_position)
	# Compare in screen pixels so tap-vs-drag feels the same at every zoom level.
	# This also absorbs normal finger jitter without trapping deliberate drags.
	q006_decor_drag_moved = q006_decor_drag_moved or screen_position.distance_to(q006_decor_drag_start_screen_position) >= Q006_DRAG_THRESHOLD_SCREEN
	queue_redraw()


func _handle_rabbit_dialog_pointer(world_position: Vector2) -> bool:
	if not _should_show_rabbit_area():
		return false
	var dialog_rect := _rabbit_dialog_rect()
	if rabbit_dialog_open and dialog_rect.has_point(world_position):
		rabbit_dialog_open = false
		queue_redraw()
		return true
	return false


func _can_begin_camera_pan(world_position: Vector2, screen_position: Vector2, allow_at_full_view := false) -> bool:
	if not allow_at_full_view and camera_zoom <= CAMERA_MIN_ZOOM + 0.01:
		return false
	# Fixed trays remain usable while the world is zoomed. A drag beginning on
	# one of these cards should always pick up its item, never move the map.
	for board_id in range(GameState.BOARD_TOTAL):
		if _inventory_rect(board_id).has_point(screen_position):
			return false
	for material_id in range(GameState.Q008_PATH_SLOT_TOTAL):
		if _q008_path_material_rect(material_id).grow(12).has_point(screen_position):
			return false
	for decor_id in range(GameState.Q006_DECOR_TOTAL):
		if _q006_decor_inventory_rect(decor_id).has_point(screen_position):
			return false
	for item_id in range(GameState.Q011_ITEM_TOTAL):
		if _q011_item_inventory_rect(item_id).has_point(screen_position):
			return false
	for board_id in range(GameState.BOARD_TOTAL):
		if not game_state.collected[board_id] and _board_rect(board_id).grow(12).has_point(world_position):
			return false
	if _can_start_pond_stage():
		for stone_id in range(GameState.POND_STONE_TOTAL):
			if not game_state.pond_stones_placed[stone_id] and _pond_stone_rect(stone_id).grow(12).has_point(world_position):
				return false
	if build_mode:
		for decor_id in range(GameState.Q006_DECOR_TOTAL):
			if game_state.q006_slot_for_decoration(decor_id) >= 0 and _q006_decor_rect(decor_id).grow(12).has_point(world_position):
				return false
	return true


func _screen_to_world(screen_position: Vector2) -> Vector2:
	return camera_center + (screen_position - _camera_viewport_size() * 0.5) / _camera_zoom_scale()


func _world_to_screen(world_position: Vector2) -> Vector2:
	return _camera_viewport_size() * 0.5 + (world_position - camera_center) * _camera_zoom_scale()


func _camera_viewport_size() -> Vector2:
	return Vector2(maxf(WORLD_SIZE.x, size.x), maxf(WORLD_SIZE.y, size.y))


func _camera_fit_scale() -> float:
	var viewport_size := _camera_viewport_size()
	var viewport_aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var world_aspect := WORLD_SIZE.x / WORLD_SIZE.y
	if viewport_aspect > world_aspect:
		# Wide phones and desktop monitors use the full width. The island art is
		# cropped slightly at the top and bottom instead of leaving gray bars.
		return viewport_size.x / WORLD_SIZE.x
	return minf(viewport_size.x / WORLD_SIZE.x, viewport_size.y / WORLD_SIZE.y)


func _update_mobile_ui_scale() -> void:
	# The Web export keeps a 1280x720 logical window while CSS scales its canvas
	# to the browser viewport. Read the CSS viewport once on resize so phone text
	# can be compensated without enlarging the game world or polling JS per frame.
	var window_size := DisplayServer.window_get_size()
	var viewport_height := float(window_size.y)
	var viewport_aspect := float(window_size.x) / maxf(viewport_height, 1.0)
	if OS.has_feature("web"):
		var browser_height := float(JavaScriptBridge.eval("window.innerHeight || 0"))
		var browser_aspect := float(JavaScriptBridge.eval("window.innerWidth / Math.max(window.innerHeight, 1)"))
		if browser_height > 0.0 and browser_aspect > 0.0:
			viewport_height = browser_height
			viewport_aspect = browser_aspect
	if viewport_aspect < 1.25 or viewport_height >= float(WORLD_SIZE.y):
		mobile_ui_scale_cache = 1.0
		return
	mobile_ui_scale_cache = clampf(float(WORLD_SIZE.y) / maxf(viewport_height, 1.0), 1.0, 1.65)


func _mobile_ui_scale() -> float:
	return mobile_ui_scale_cache


func _camera_zoom_scale() -> float:
	return _camera_fit_scale() * camera_zoom


func _camera_draw_offset() -> Vector2:
	return _camera_viewport_size() * 0.5 - camera_center * _camera_zoom_scale()


func _set_world_draw_transform() -> void:
	draw_set_transform(_camera_draw_offset(), 0.0, Vector2.ONE * _camera_zoom_scale())


func _restore_world_draw_transform() -> void:
	_set_world_draw_transform()


func _change_camera_zoom(factor: float, screen_anchor: Vector2) -> void:
	var world_anchor := _screen_to_world(screen_anchor)
	camera_zoom = clampf(camera_zoom * factor, CAMERA_MIN_ZOOM, CAMERA_MAX_ZOOM)
	camera_center = world_anchor - (screen_anchor - _camera_viewport_size() * 0.5) / _camera_zoom_scale()
	_clamp_camera_center()
	queue_redraw()


func _zoom_in() -> void:
	_change_camera_zoom(CAMERA_ZOOM_STEP, _world_to_screen(player_position))


func _zoom_out() -> void:
	_change_camera_zoom(1.0 / CAMERA_ZOOM_STEP, _world_to_screen(player_position))


func _reset_camera() -> void:
	camera_zoom = CAMERA_MIN_ZOOM
	camera_center = WORLD_SIZE * 0.5
	queue_redraw()


func _keep_player_in_view(delta: float) -> void:
	if camera_zoom <= CAMERA_MIN_ZOOM + 0.01:
		return
	var viewport_size := _camera_viewport_size()
	var player_screen := _world_to_screen(player_position)
	var safe_min := viewport_size * Vector2(0.18, 0.20)
	var safe_max := viewport_size * Vector2(0.82, 0.80)
	var target_screen := Vector2(clampf(player_screen.x, safe_min.x, safe_max.x), clampf(player_screen.y, safe_min.y, safe_max.y))
	camera_center += (player_screen - target_screen) / _camera_zoom_scale() * minf(delta * 8.0, 1.0)
	_clamp_camera_center()


func _update_camera_pinch(index: int, position: Vector2) -> void:
	var indices := camera_touch_points.keys()
	var old_a: Vector2 = camera_touch_points[indices[0]]
	var old_b: Vector2 = camera_touch_points[indices[1]]
	var old_distance := old_a.distance_to(old_b)
	var old_midpoint := (old_a + old_b) * 0.5
	camera_touch_points[index] = position
	var new_a: Vector2 = camera_touch_points[indices[0]]
	var new_b: Vector2 = camera_touch_points[indices[1]]
	var new_midpoint := (new_a + new_b) * 0.5
	if old_distance > 8.0:
		_change_camera_zoom(new_a.distance_to(new_b) / old_distance, old_midpoint)
		camera_center -= (new_midpoint - old_midpoint) / _camera_zoom_scale()
		_clamp_camera_center()
		queue_redraw()


func _clamp_camera_center() -> void:
	var half_view := _camera_viewport_size() * 0.5 / _camera_zoom_scale()
	camera_center.x = WORLD_SIZE.x * 0.5 if half_view.x >= WORLD_SIZE.x * 0.5 else clampf(camera_center.x, half_view.x, WORLD_SIZE.x - half_view.x)
	camera_center.y = WORLD_SIZE.y * 0.5 if half_view.y >= WORLD_SIZE.y * 0.5 else clampf(camera_center.y, half_view.y, WORLD_SIZE.y - half_view.y)


func _update_camera_pan(screen_position: Vector2) -> void:
	var screen_delta := screen_position - camera_pan_last_screen
	camera_center -= screen_delta / _camera_zoom_scale()
	camera_pan_last_screen = screen_position
	_clamp_camera_center()
	queue_redraw()


func _end_camera_pan() -> void:
	camera_pan_active = false
	camera_pan_touch_index = -1
	camera_pan_last_screen = Vector2.ZERO


func _is_world_drag_active() -> bool:
	return dragging_board >= 0 or dragging_pond_stone >= 0 or dragging_q005_plant >= 0 or dragging_q006_decor >= 0 or dragging_q008_path >= 0 or dragging_q011_item >= 0


func _handle_interact_button_pointer(position: Vector2, pressed: bool) -> bool:
	if interact_button == null or not interact_button.visible or not interact_button.get_global_rect().has_point(position):
		return false
	# Process the main touch action before the Control GUI pass; this keeps the
	# thumb-sized target reliable in WebGL and multitouch browsers.
	if pressed:
		_try_collect_nearby()
	get_viewport().set_input_as_handled()
	return true


func _is_virtual_joystick_hit(position: Vector2) -> bool:
	return position.distance_to(_virtual_joystick_center()) <= JOYSTICK_HIT_RADIUS


func _is_button_control_position(position: Vector2) -> bool:
	for control in [menu_button, task_card_button, build_button, q011_button, interact_button, zoom_out_button, zoom_in_button, zoom_reset_button]:
		if control != null and control.visible and control.get_global_rect().has_point(position):
			return true
	return false


func _begin_virtual_joystick(position: Vector2, touch_index: int, is_mouse: bool) -> bool:
	if virtual_joystick_active:
		return false
	virtual_joystick_active = true
	virtual_joystick_mouse_active = is_mouse
	virtual_joystick_touch_index = touch_index
	_update_virtual_joystick(position)
	return true


func _update_virtual_joystick(position: Vector2) -> void:
	virtual_joystick_offset = (position - _virtual_joystick_center()).limit_length(JOYSTICK_RADIUS)
	var strength := virtual_joystick_offset.length() / JOYSTICK_RADIUS
	if strength <= JOYSTICK_DEADZONE:
		touch_direction = Vector2.ZERO
	else:
		var adjusted_strength := inverse_lerp(JOYSTICK_DEADZONE, 1.0, strength)
		touch_direction = virtual_joystick_offset.normalized() * adjusted_strength
	queue_redraw()


func _end_virtual_joystick() -> void:
	virtual_joystick_active = false
	virtual_joystick_mouse_active = false
	virtual_joystick_touch_index = -1
	virtual_joystick_offset = Vector2.ZERO
	touch_direction = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and (virtual_joystick_active or camera_pan_active or not camera_touch_points.is_empty() or camera_pinch_active or _is_world_drag_active()):
		_end_virtual_joystick()
		_end_camera_pan()
		camera_touch_points.clear()
		camera_pinch_consumed.clear()
		camera_pinch_active = false
		dragging_board = -1
		drag_position = Vector2.ZERO
		dragging_pond_stone = -1
		pond_drag_position = Vector2.ZERO
		dragging_q005_plant = -1
		q005_plant_drag_position = Vector2.ZERO
		dragging_q006_decor = -1
		q006_decor_drag_from_slot = -1
		q006_decor_drag_position = Vector2.ZERO
		dragging_q008_path = -1
		q008_path_drag_position = Vector2.ZERO
		dragging_q011_item = -1
		q011_drag_start_position = Vector2.ZERO
		q011_drag_position = Vector2.ZERO
		q011_mode = false
		message = "窗口失去焦点，拖拽已取消，资源没有丢失。"
		message_color = Color("ffe1b8")
		queue_redraw()


func _configure_runtime_inputs() -> void:
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("move_up", [KEY_W, KEY_UP])
	_bind_keys("move_down", [KEY_S, KEY_DOWN])
	_bind_keys("interact", [KEY_E, KEY_SPACE, KEY_ENTER])


func _configure_save_path() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if str(arg).begins_with("--save-namespace="):
			var candidate := str(arg).trim_prefix("--save-namespace=").to_lower()
			if candidate.is_valid_identifier():
				save_namespace = candidate
				save_path = "user://qxisland_stage2_save_%s.json" % candidate
				save_mirror_key = "wonder-isle-save-%s-v2" % candidate
			break
	for index in range(max(args.size() - 1, 0)):
		if str(args[index]) == "--test-save-path":
			var candidate := str(args[index + 1])
			if not candidate.is_empty():
				save_path = candidate
			break


func _bind_keys(action_name: String, key_codes: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var existing := InputMap.action_get_events(action_name)
	for key_code in key_codes:
		var found := false
		for event in existing:
			if event is InputEventKey and event.physical_keycode == key_code:
				found = true
				break
		if found:
			continue
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key_code
		InputMap.action_add_event(action_name, key_event)


func _create_controls() -> void:
	menu_button = Button.new()
	menu_button.name = "MenuButton"
	menu_button.text = "菜单"
	menu_button.position = Vector2(1168, 20)
	menu_button.size = Vector2(96, 48)
	menu_button.add_theme_font_size_override("font_size", 18)
	menu_button.add_theme_color_override("font_color", Color("253b32"))
	menu_button.tooltip_text = "打开游戏菜单"
	menu_button.pressed.connect(_open_game_menu)
	add_child(menu_button)
	_apply_button_style(menu_button, false)

	task_card_button = Button.new()
	task_card_button.name = "TaskCardButton"
	task_card_button.position = Vector2(18, 14)
	task_card_button.size = _task_card_control_size()
	task_card_button.tooltip_text = "点击查看当前任务说明"
	task_card_button.focus_mode = Control.FOCUS_NONE
	task_card_button.pressed.connect(_toggle_task_details)
	add_child(task_card_button)
	var empty_style := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		task_card_button.add_theme_stylebox_override(state, empty_style)

	game_menu_popup = PopupMenu.new()
	game_menu_popup.name = "GameMenuPopup"
	game_menu_popup.add_item("继续探索", 0)
	game_menu_popup.add_separator()
	game_menu_popup.add_item("重新开始…", 1)
	game_menu_popup.add_separator()
	game_menu_popup.add_item(("Development Preview · " if preview_build else "版本 ") + build_revision, 2)
	game_menu_popup.set_item_disabled(game_menu_popup.item_count - 1, true)
	game_menu_popup.id_pressed.connect(_on_game_menu_item_pressed)
	add_child(game_menu_popup)
	var menu_panel_style := StyleBoxFlat.new()
	menu_panel_style.bg_color = Color("fff9ed")
	menu_panel_style.border_color = Color("d5bd83")
	menu_panel_style.set_border_width_all(2)
	menu_panel_style.set_corner_radius_all(14)
	menu_panel_style.shadow_color = Color(0.12, 0.18, 0.12, 0.22)
	menu_panel_style.shadow_size = 8
	game_menu_popup.add_theme_stylebox_override("panel", menu_panel_style)
	game_menu_popup.add_theme_color_override("font_color", Color("294438"))
	game_menu_popup.add_theme_color_override("font_hover_color", Color("294438"))
	game_menu_popup.add_theme_color_override("font_separator_color", Color("9b8455"))

	restart_confirmation = Control.new()
	restart_confirmation.name = "RestartConfirmation"
	restart_confirmation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	restart_confirmation.mouse_filter = Control.MOUSE_FILTER_STOP
	restart_confirmation.visible = false
	restart_confirmation.z_index = 100
	add_child(restart_confirmation)
	var confirmation_dimmer := ColorRect.new()
	confirmation_dimmer.name = "Dimmer"
	confirmation_dimmer.color = Color(0.08, 0.16, 0.12, 0.52)
	confirmation_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirmation_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	restart_confirmation.add_child(confirmation_dimmer)
	restart_confirmation_panel = PanelContainer.new()
	restart_confirmation_panel.name = "ConfirmationCard"
	restart_confirmation_panel.position = Vector2((WORLD_SIZE.x - 460.0) * 0.5, (WORLD_SIZE.y - 220.0) * 0.5)
	restart_confirmation_panel.size = Vector2(460, 220)
	restart_confirmation.add_child(restart_confirmation_panel)
	var confirmation_panel_style := StyleBoxFlat.new()
	confirmation_panel_style.bg_color = Color("fff9ed")
	confirmation_panel_style.border_color = Color("d5bd83")
	confirmation_panel_style.set_border_width_all(2)
	confirmation_panel_style.set_corner_radius_all(20)
	confirmation_panel_style.shadow_color = Color(0.12, 0.18, 0.12, 0.28)
	confirmation_panel_style.shadow_size = 12
	confirmation_panel_style.content_margin_left = 24.0
	confirmation_panel_style.content_margin_right = 24.0
	confirmation_panel_style.content_margin_top = 20.0
	confirmation_panel_style.content_margin_bottom = 20.0
	restart_confirmation_panel.add_theme_stylebox_override("panel", confirmation_panel_style)
	var confirmation_content := VBoxContainer.new()
	confirmation_content.add_theme_constant_override("separation", 10)
	restart_confirmation_panel.add_child(confirmation_content)
	var confirmation_title := Label.new()
	confirmation_title.text = "重新开始？"
	confirmation_title.add_theme_font_size_override("font_size", 24)
	confirmation_title.add_theme_color_override("font_color", Color("294438"))
	confirmation_content.add_child(confirmation_title)
	var confirmation_text := Label.new()
	confirmation_text.text = "当前任务进度会清零。确定要从头开始吗？"
	confirmation_text.add_theme_font_size_override("font_size", 17)
	confirmation_text.add_theme_color_override("font_color", Color("536b57"))
	confirmation_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirmation_text.custom_minimum_size = Vector2(400, 44)
	confirmation_content.add_child(confirmation_text)
	var confirmation_actions := HBoxContainer.new()
	confirmation_actions.alignment = BoxContainer.ALIGNMENT_END
	confirmation_actions.add_theme_constant_override("separation", 12)
	confirmation_content.add_child(confirmation_actions)
	restart_cancel_button = Button.new()
	restart_cancel_button.text = "继续探索"
	restart_cancel_button.custom_minimum_size = Vector2(132, 46)
	restart_cancel_button.pressed.connect(_cancel_restart_confirmation)
	confirmation_actions.add_child(restart_cancel_button)
	_apply_button_style(restart_cancel_button, false)
	restart_confirm_button = Button.new()
	restart_confirm_button.text = "重新开始"
	restart_confirm_button.custom_minimum_size = Vector2(132, 46)
	restart_confirm_button.pressed.connect(_restart_game)
	confirmation_actions.add_child(restart_confirm_button)
	_apply_button_style(restart_confirm_button, true)

	zoom_out_button = Button.new()
	zoom_out_button.name = "ZoomOutButton"
	zoom_out_button.text = "−"
	zoom_out_button.position = Vector2(648, 30)
	zoom_out_button.size = Vector2(48, 44)
	zoom_out_button.add_theme_font_size_override("font_size", 24)
	zoom_out_button.add_theme_color_override("font_color", Color("425d48"))
	zoom_out_button.tooltip_text = "缩小地图"
	zoom_out_button.pressed.connect(_zoom_out)
	add_child(zoom_out_button)
	_apply_button_style(zoom_out_button, false)

	zoom_in_button = Button.new()
	zoom_in_button.name = "ZoomInButton"
	zoom_in_button.text = "+"
	zoom_in_button.position = Vector2(702, 30)
	zoom_in_button.size = Vector2(48, 44)
	zoom_in_button.add_theme_font_size_override("font_size", 24)
	zoom_in_button.add_theme_color_override("font_color", Color("425d48"))
	zoom_in_button.tooltip_text = "放大地图；放大后可拖动画布查看各处"
	zoom_in_button.pressed.connect(_zoom_in)
	add_child(zoom_in_button)
	_apply_button_style(zoom_in_button, false)

	zoom_reset_button = Button.new()
	zoom_reset_button.name = "ZoomResetButton"
	zoom_reset_button.text = "全景"
	zoom_reset_button.position = Vector2(756, 30)
	zoom_reset_button.size = Vector2(82, 44)
	zoom_reset_button.add_theme_font_size_override("font_size", 14)
	zoom_reset_button.add_theme_color_override("font_color", Color("425d48"))
	zoom_reset_button.tooltip_text = "恢复全地图视野"
	zoom_reset_button.pressed.connect(_reset_camera)
	add_child(zoom_reset_button)
	_apply_button_style(zoom_reset_button, false)

	build_button = Button.new()
	build_button.name = "BuildButton"
	build_button.text = "建造"
	build_button.position = Vector2(860, 24)
	build_button.size = Vector2(180, 56)
	build_button.add_theme_font_size_override("font_size", 22)
	build_button.add_theme_color_override("font_color", Color("253b32"))
	build_button.tooltip_text = "打开或关闭花园装饰建造模式"
	build_button.pressed.connect(_toggle_build_mode)
	add_child(build_button)

	q011_button = Button.new()
	q011_button.name = "Q011Button"
	q011_button.text = "整理"
	q011_button.position = Vector2(860, 88)
	q011_button.size = Vector2(180, 48)
	q011_button.add_theme_font_size_override("font_size", 18)
	q011_button.add_theme_color_override("font_color", Color("253b32"))
	q011_button.tooltip_text = "打开或关闭额外地块整理模式"
	q011_button.pressed.connect(_toggle_q011_mode)
	q011_button.visible = false
	add_child(q011_button)
	_apply_button_style(q011_button, false)

	interact_button = Button.new()
	interact_button.name = "InteractButton"
	interact_button.text = "互动"
	interact_button.position = Vector2(1156, 616)
	interact_button.size = INTERACT_BUTTON_SIZE
	interact_button.add_theme_font_size_override("font_size", 22)
	interact_button.add_theme_color_override("font_color", Color("253b32"))
	interact_button.tooltip_text = "收集、浇水、交付或与伙伴互动"
	# Pointer presses are handled in _input before Control's GUI pass. Connecting
	# pressed here would process the same click twice and could deliver multiple
	# quest items from one tap. Keyboard interaction stays on the shared action.
	add_child(interact_button)
	_apply_button_style(interact_button, true)
	_refresh_build_controls()
	_layout_controls()


func _layout_controls() -> void:
	if menu_button == null:
		return
	var visible_size := size
	var layout_width := maxf(WORLD_SIZE.x, visible_size.x)
	if restart_confirmation_panel != null:
		restart_confirmation_panel.position = (visible_size - restart_confirmation_panel.size) * 0.5
	menu_button.position = Vector2(layout_width - 112.0, 20.0)
	zoom_out_button.position = Vector2(layout_width - 632.0, 30.0)
	zoom_in_button.position = Vector2(layout_width - 578.0, 30.0)
	zoom_reset_button.position = Vector2(layout_width - 524.0, 30.0)
	build_button.position = Vector2(layout_width - 420.0, 24.0)
	q011_button.position = Vector2(layout_width - 420.0, 88.0)
	interact_button.position = Vector2(layout_width - INTERACT_BUTTON_SIZE.x - 8.0, maxf(8.0, visible_size.y - INTERACT_BUTTON_SIZE.y - 12.0))
	interact_button.pivot_offset = INTERACT_BUTTON_SIZE * 0.5
	task_card_button.size = _task_card_control_size()
	if game_menu_popup.visible:
		game_menu_popup.position = Vector2i(roundi(menu_button.position.x), roundi(menu_button.position.y + menu_button.size.y))
	_update_interact_button()
	_update_interact_button_animation()


func _open_game_menu() -> void:
	if game_menu_popup == null:
		return
	game_menu_popup.position = Vector2i(roundi(menu_button.position.x), roundi(menu_button.position.y + menu_button.size.y))
	game_menu_popup.popup()


func _on_game_menu_item_pressed(item_id: int) -> void:
	if item_id == 1:
		game_menu_popup.hide()
		restart_confirmation.visible = true
		restart_confirmation_panel.position = (size - restart_confirmation_panel.size) * 0.5
		restart_confirm_button.grab_focus()


func _cancel_restart_confirmation() -> void:
	if restart_confirmation != null:
		restart_confirmation.visible = false


func _toggle_task_details() -> void:
	task_details_open = not task_details_open
	if task_card_button != null:
		task_card_button.size = _task_card_control_size()
	queue_redraw()


func _task_card_control_size() -> Vector2:
	if _mobile_ui_scale() > 1.0:
		return Vector2(440, 284) if task_details_open else Vector2(420, 84)
	return Vector2(400, 196) if task_details_open else Vector2(360, 68)


func _update_interact_button_animation() -> void:
	if interact_button == null:
		return
	if interact_button.visible and interaction_button_ready:
		var pulse := 1.0 + sin(animation_time * 3.0) * 0.012
		interact_button.scale = Vector2.ONE * pulse
	else:
		interact_button.scale = Vector2.ONE


func _update_interact_button() -> void:
	if interact_button == null or game_state == null:
		return
	var action_label := "找木板"
	var action_ready := false
	var action_tooltip := "走近当前目标，使用互动按钮"

	if not build_mode and not q011_mode and player_position.distance_to(COMPETITION_GATE_POSITION) <= COMPETITION_GATE_RADIUS and not _competition_gate_task_conflict():
		action_label = "去竞技岛" if game_state.is_complete() else "先修小桥"
		action_ready = game_state.is_complete()
		action_tooltip = "前往欢乐竞技岛" if action_ready else "完成 Q001 修好小桥后开放"
	elif q011_mode:
		action_label = "放物品"
		action_tooltip = "把右下角托盘物品拖进左侧空槽"
	elif build_mode:
		action_label = "摆装饰"
		action_tooltip = "把托盘里的装饰拖到两座岛的安全草地"
	elif game_state.can_start_q012():
		action_label = "庆祝"
		action_ready = player_position.distance_to(Q012_RABBIT_POSITION) <= COLLECTION_RADIUS
		action_tooltip = "靠近兔子，参加小岛庆祝"
	elif not game_state.is_q012_complete() and player_position.distance_to(_rabbit_position()) <= COLLECTION_RADIUS:
		action_label = "问兔子"
		action_ready = true
		action_tooltip = "点击右下角，请兔子告诉你下一步"
	elif _nearby_ambient_animal_id() != "" and not _has_nearby_active_task_interaction():
		action_label = "打招呼" if _nearby_ambient_animal_id() != "rabbit" else "问兔子"
		action_ready = true
		action_tooltip = "和附近的小伙伴打个招呼"
	elif _can_use_q007_side_task() and game_state.can_start_q007():
		action_label = "捡贝壳"
		action_ready = player_position.distance_to(Q007_SHELL_POSITION) <= COLLECTION_RADIUS
		action_tooltip = "靠近池塘边的隐藏贝壳并收集"
	elif _can_start_q005_stage():
		var watering_distance := player_position.distance_to(Q005_WATERING_POINT_POSITION)
		var nearby_plant_id := _nearest_uncollected_q005_plant()
		var turtle_distance := player_position.distance_to(turtle_position)
		var pond_distance := player_position.distance_to(POND_RECT.get_center())
		if game_state.q005_plant_count() == GameState.Q005_PLANT_TOTAL and not game_state.q005_harvest_delivered:
			action_label = "送花" if turtle_distance <= Q005_TURTLE_INTERACTION_RADIUS else "找乌龟"
			action_ready = turtle_distance <= Q005_TURTLE_INTERACTION_RADIUS
			action_tooltip = "把采好的花交给乌龟" if action_ready else "花已采齐，回到乌龟身边交给它"
		elif turtle_distance <= Q005_TURTLE_INTERACTION_RADIUS:
			action_label = "问乌龟"
			action_ready = true
			action_tooltip = "和乌龟聊聊花园的照料方法"
		elif pond_distance <= POND_INTERACTION_RADIUS:
			action_label = "看池塘"
			action_ready = true
			action_tooltip = "看看刚整理好的池塘"
		elif not game_state.q005_watered:
			action_label = "浇水"
			action_ready = watering_distance <= Q005_WATERING_RADIUS
			action_tooltip = "先给乌龟花园浇水，花苗才会长大"
		else:
			if nearby_plant_id >= 0:
				action_label = "采花"
				action_ready = true
				action_tooltip = "采下这朵花；花圃会保留盛开的植株"
			else:
				action_label = "采花"
				action_tooltip = "沿着花圃寻找还没采过的花"
	elif game_state.can_use_free_life() and _nearest_free_plant_id() >= 0:
		var free_plant_id := _nearest_free_plant_id()
		var free_phase: int = game_state.free_plant_phase[free_plant_id]
		action_ready = true
		match free_phase:
			0:
				action_label = "种%s" % Q010_SEED_LABELS[free_plant_id]
				action_tooltip = "把收集的种子种进对应小花圃"
			1:
				action_label = "浇水"
				action_tooltip = "给这株刚种下的植物浇水"
			2:
				action_label = "照料中"
				action_ready = false
				action_tooltip = "植物正在慢慢长大"
			3:
				action_label = "收获"
				action_tooltip = "收获成熟植物，之后还可以再次种植"
	elif game_state.is_q012_complete() and player_position.distance_to(POND_RECT.get_center()) <= POND_INTERACTION_RADIUS:
		action_ready = true
		match game_state.fishing_phase:
			0:
				action_label = "开始钓鱼"
				action_tooltip = "在池塘边抛竿，等浮漂动了再收竿"
			1:
				action_label = "收竿"
				action_tooltip = "等待浮漂；再点一次可以收竿退出"
			2:
				action_label = "收竿！"
				action_tooltip = "有鱼咬钩了，点击收竿"
	elif _can_use_q010_side_task() and game_state.can_start_q010():
		action_label = "收种子"
		action_ready = _nearest_uncollected_q010_seed() >= 0
		if action_ready:
			action_tooltip = "靠近红花、蓝花或金色种子并收集"
		elif _can_use_q009_side_task() and game_state.q009_bird_interaction_unlocked() and player_position.distance_to(Q009_BIRD_POSITION) <= Q009_BIRD_INTERACTION_RADIUS:
			action_label = "打招呼"
			action_ready = true
			action_tooltip = "靠近小鸟打招呼"
		else:
			action_tooltip = "寻找并收集红花、蓝花和金色种子"
	elif game_state.can_start_q004():
		var near_house := player_position.distance_to(HOUSE_POSITION) <= HOUSE_INTERACTION_RADIUS
		var near_wood_id := _nearest_uncollected_wood()
		var has_wood_to_deliver: bool = game_state.wood_count() > game_state.delivered_wood_count()
		if near_house and has_wood_to_deliver:
			action_label = "交木材"
			action_ready = true
			action_tooltip = "把收集的木材交给狐狸，或查看建屋要求"
		elif near_wood_id >= 0 and game_state.wood_count() < GameState.Q004_WOOD_TOTAL:
			action_label = "收木材"
			action_ready = true
			action_tooltip = "靠近木材并收集"
		elif near_house:
			action_label = "互动"
			action_ready = true
			action_tooltip = "木材还不够；先收集三份，再回到小屋交付"
		else:
			action_label = "收木材" if game_state.wood_count() < GameState.Q004_WOOD_TOTAL else "交木材"
			action_ready = near_wood_id >= 0
			action_tooltip = "木材齐了就去狐狸小屋交付" if game_state.wood_count() >= GameState.Q004_WOOD_TOTAL else "靠近木材并收集"
	elif _can_use_q009_side_task() and game_state.can_start_q009():
		if game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL:
			var near_birdhouse := player_position.distance_to(Q009_BIRDHOUSE_POSITION) <= Q009_BIRDHOUSE_INTERACTION_RADIUS
			action_label = "交材料" if near_birdhouse else "去鸟屋"
			action_ready = near_birdhouse
			action_tooltip = "在鸟屋旁逐份交付材料（%d/3）" % game_state.q009_material_delivery_count()
		else:
			action_label = "收材料"
			action_ready = _nearest_uncollected_q009_material() >= 0
			action_tooltip = "靠近树枝、羽毛或草绳并收集；集齐后到鸟屋交付"
	elif _can_use_q009_side_task() and game_state.q009_bird_interaction_unlocked() and player_position.distance_to(Q009_BIRD_POSITION) <= Q009_BIRD_INTERACTION_RADIUS:
		action_label = "打招呼"
		action_ready = true
		action_tooltip = "靠近小鸟打招呼"
	elif game_state.can_collect_seed():
		action_label = "收种子"
		action_ready = player_position.distance_to(SEED_POSITION) <= COLLECTION_RADIUS
		action_tooltip = "靠近发光的种子并收集"
	elif game_state.can_plant_seed():
		action_label = "种下"
		action_ready = player_position.distance_to(FLOWERBED_POSITION) <= FLOWERBED_INTERACTION_RADIUS
		action_tooltip = "靠近右侧花圃种下种子"
	elif not game_state.is_complete():
		var nearby_board_id := _nearest_uncollected_board()
		if nearby_board_id >= 0:
			action_label = "收木板"
			action_ready = true
			action_tooltip = "捡起这块木板；收集三块后修复小桥"
		else:
			action_label = "找木板"
			action_tooltip = "沿着岛上的木板标记移动，靠近后收集"
	elif _can_show_pond_area() and player_position.distance_to(POND_RECT.get_center()) <= POND_INTERACTION_RADIUS:
		action_label = "看池塘"
		action_ready = true
		action_tooltip = "按下互动按钮，看看池塘的变化"
	elif player_position.distance_to(turtle_position) <= Q005_TURTLE_INTERACTION_RADIUS and game_state.is_pond_complete():
		action_label = "问乌龟"
		action_ready = true
		action_tooltip = "和乌龟聊聊小岛上的新变化"

	if action_label == interaction_button_label and action_ready == interaction_button_ready and action_tooltip == interaction_button_tooltip:
		interact_button.visible = _should_show_interact_button()
		return
	interaction_button_label = action_label
	interaction_button_ready = action_ready
	interaction_button_tooltip = action_tooltip
	interact_button.text = action_label
	interact_button.tooltip_text = action_tooltip
	var style := StyleBoxFlat.new()
	style.bg_color = Color("459b63") if action_ready else Color("f5f0dc")
	style.border_color = Color("287548") if action_ready else Color("b9c9a7")
	style.set_border_width_all(2)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0.05, 0.20, 0.15, 0.24)
	style.shadow_size = 8 if action_ready else 4
	style.shadow_offset = Vector2(0, 4)
	style.anti_aliasing = true
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("58b779") if action_ready else Color("fff9e9")
	var pressed := style.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("348653") if action_ready else Color("e8e2cf")
	interact_button.add_theme_stylebox_override("normal", style)
	interact_button.add_theme_stylebox_override("hover", hover)
	interact_button.add_theme_stylebox_override("pressed", pressed)
	interact_button.add_theme_color_override("font_color", Color("fff9e8") if action_ready else Color("405d4c"))
	interact_button.add_theme_color_override("font_hover_color", Color("ffffff") if action_ready else Color("294c3a"))
	interact_button.add_theme_color_override("font_pressed_color", Color("f8ffe9") if action_ready else Color("294c3a"))
	interact_button.visible = _should_show_interact_button()


func _should_show_interact_button() -> bool:
	if game_state == null or q011_mode or build_mode:
		return false
	if game_state.is_q012_complete() and celebration_remaining > 0.0:
		return false
	if player_position.distance_to(COMPETITION_GATE_POSITION) <= COMPETITION_GATE_RADIUS:
		return true
	if game_state.can_start_q012():
		return true
	if not game_state.is_q012_complete() and player_position.distance_to(_rabbit_position()) <= COLLECTION_RADIUS:
		return true
	if game_state.is_q004_complete() and player_position.distance_to(HOUSE_POSITION) <= 142.0:
		return true
	if _can_use_q007_side_task() and game_state.can_start_q007():
		return true
	if _can_start_q005_stage():
		return true
	if game_state.can_use_free_life() and _nearest_free_plant_id() >= 0:
		return true
	if game_state.is_q012_complete() and player_position.distance_to(POND_RECT.get_center()) <= POND_INTERACTION_RADIUS:
		return true
	if _can_use_q010_side_task() and game_state.can_start_q010():
		return true
	if game_state.can_start_q004():
		return true
	if _can_use_q009_side_task() and game_state.can_start_q009():
		return true
	if _can_use_q008_side_task() and game_state.can_start_q008():
		return false
	if _can_use_q011_mode():
		return false
	if _can_use_q009_side_task() and game_state.q009_bird_interaction_unlocked() and player_position.distance_to(Q009_BIRD_POSITION) <= Q009_BIRD_INTERACTION_RADIUS:
		return true
	if game_state.can_collect_seed() or game_state.can_plant_seed():
		return true
	if not game_state.is_complete():
		return game_state.board_count() < GameState.BOARD_TOTAL
	return (
		(_can_show_pond_area() and player_position.distance_to(POND_RECT.get_center()) <= POND_INTERACTION_RADIUS)
		or _nearby_ambient_animal_id() != ""
	)


func _nearest_uncollected_board() -> int:
	return _nearest_available_position(BOARD_POSITIONS, game_state.collected, COLLECTION_RADIUS)


func _nearest_uncollected_q005_plant() -> int:
	return _nearest_available_position(Q005_PLANT_POSITIONS, game_state.q005_plants_collected, Q005_INTERACTION_RADIUS)


func _nearest_free_plant_id() -> int:
	if game_state == null or not game_state.can_use_free_life():
		return -1
	var target_id := -1
	var target_distance := Q005_INTERACTION_RADIUS
	for plant_id in range(GameState.FREE_PLANT_TOTAL):
		var distance: float = player_position.distance_to(Q005_PLANT_POSITIONS[plant_id])
		if distance <= target_distance:
			target_id = plant_id
			target_distance = distance
	return target_id


func _nearest_uncollected_q010_seed() -> int:
	return _nearest_available_position(Q010_SEED_POSITIONS, game_state.q010_seeds_collected, COLLECTION_RADIUS)


func _q010_seed_interaction_nearby() -> bool:
	return _can_use_q010_side_task() and game_state.can_start_q010() and _nearest_uncollected_q010_seed() >= 0


func _competition_gate_task_conflict() -> bool:
	# Materials next to the gate must remain collectible when their task is active.
	if _q010_seed_interaction_nearby():
		return true
	if game_state.can_start_q004() and _nearest_uncollected_wood() >= 0:
		return true
	return _can_use_q009_side_task() and game_state.can_start_q009() and _nearest_uncollected_q009_material() >= 0


func _nearest_uncollected_wood() -> int:
	return _nearest_available_position(WOOD_POSITIONS, game_state.wood_collected, COLLECTION_RADIUS)


func _nearest_uncollected_q009_material() -> int:
	return _nearest_available_position(Q009_MATERIAL_POSITIONS, game_state.q009_materials_collected, COLLECTION_RADIUS)


func _nearest_available_position(positions: Array, unavailable: Array, radius: float) -> int:
	var nearest_id := -1
	var nearest_distance := radius
	for item_id in range(mini(positions.size(), unavailable.size())):
		if unavailable[item_id]:
			continue
		var target_position: Vector2 = positions[item_id]
		var distance: float = player_position.distance_to(target_position)
		if distance <= nearest_distance:
			nearest_id = item_id
			nearest_distance = distance
	return nearest_id


func _toggle_build_mode() -> void:
	if not _can_use_q006_build_mode():
		message = "完成狐狸小屋、池塘和花园任务后，就可以布置花园装饰。"
		message_color = Color("ffe1b8")
		return
	build_mode = not build_mode
	q011_mode = false
	dragging_q011_item = -1
	q011_drag_start_position = Vector2.ZERO
	q011_drag_position = Vector2.ZERO
	dragging_q006_decor = -1
	q006_decor_drag_from_slot = -1
	q006_decor_drag_position = Vector2.ZERO
	if build_mode:
		message = "布置区已打开：两座岛的安全草地都可摆放，暖色光斑给出装饰建议。"
		message_color = Color("fff7cf")
	else:
		message = "已退出花园装饰模式。"
		message_color = Color("fff7cf")
	_refresh_build_controls()
	queue_redraw()


func _toggle_q011_mode() -> void:
	if not _can_use_q011_mode():
		q011_mode = false
		dragging_q011_item = -1
		q011_drag_start_position = Vector2.ZERO
		q011_drag_position = Vector2.ZERO
		_refresh_build_controls()
		return
	q011_mode = not q011_mode
	build_mode = false
	dragging_q006_decor = -1
	q006_decor_drag_from_slot = -1
	q006_decor_drag_position = Vector2.ZERO
	dragging_q008_path = -1
	q008_path_drag_position = Vector2.ZERO
	dragging_q011_item = -1
	q011_drag_start_position = Vector2.ZERO
	q011_drag_position = Vector2.ZERO
	if q011_mode:
		message = "帮忙整理：把木箱、布包和竹篮放进任意空槽。"
		message_color = Color("fff7cf")
	else:
		message = "已退出额外地块整理模式。"
		message_color = Color("fff7cf")
	_refresh_build_controls()
	queue_redraw()


func _refresh_build_controls() -> void:
	if build_button == null:
		return
	var available := _can_use_q006_build_mode()
	# Decoration is a reusable sandbox after the Q006 goal is reached. Keep it
	# available during the short Q012 ending step as well; it never resets progress.
	build_button.visible = available
	var next_step: bool = available and not game_state.is_q006_complete() and not build_mode
	if next_step:
		build_button.text = "开始布置"
	elif build_mode:
		build_button.text = "退出建造"
	else:
		build_button.text = "调整装饰" if game_state.is_q006_complete() else "建造"
	_apply_build_button_style(next_step)
	q011_button.visible = _can_use_q011_mode() and not build_mode
	var q011_next_step := q011_button.visible and not q011_mode
	q011_button.text = "退出整理" if q011_mode else "开始整理"
	_apply_button_style(q011_button, q011_next_step)
	_update_interact_button()


func _apply_build_button_style(highlighted: bool) -> void:
	_apply_button_style(build_button, highlighted)
	build_button.add_theme_color_override("font_color", Color("fff9e8") if highlighted else Color("405d4c"))
	build_button.add_theme_color_override("font_hover_color", Color("ffffff") if highlighted else Color("294c3a"))
	build_button.add_theme_color_override("font_pressed_color", Color("f8ffe9") if highlighted else Color("294c3a"))
	build_button.add_theme_font_size_override("font_size", 20 if highlighted else 22)


func _apply_button_style(button: Button, highlighted: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("459b63") if highlighted else Color("f5f0dc")
	normal.border_color = Color("287548") if highlighted else Color("b9c9a7")
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(16)
	normal.shadow_color = Color(0.05, 0.20, 0.15, 0.20)
	normal.shadow_size = 6 if highlighted else 4
	normal.shadow_offset = Vector2(0, 3)
	normal.anti_aliasing = true
	normal.content_margin_left = 10.0
	normal.content_margin_right = 10.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("58b779") if highlighted else Color("fff9e9")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("348653") if highlighted else Color("e8e2cf")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", Color("253b32"))
	button.add_theme_color_override("font_hover_color", Color("173d2b"))
	button.add_theme_color_override("font_pressed_color", Color("173d2b"))


func _are_core_tasks_complete() -> bool:
	return game_state != null and game_state.is_complete() and game_state.is_seed_complete() and game_state.is_q004_complete() and game_state.is_pond_complete() and game_state.is_q005_complete()


func _can_start_pond_stage() -> bool:
	return game_state != null and game_state.is_q004_complete() and game_state.can_start_pond_task()


func _can_show_pond_area() -> bool:
	return game_state != null and game_state.is_q004_complete() and (game_state.can_start_pond_task() or game_state.is_pond_complete())


func _can_start_q005_stage() -> bool:
	return game_state != null and game_state.is_q004_complete() and game_state.can_start_q005()


func _can_use_q006_build_mode() -> bool:
	return _are_core_tasks_complete() and (game_state.can_edit_q006() or game_state.is_q006_complete())


func _can_use_q007_side_task() -> bool:
	return _are_core_tasks_complete() and game_state.is_q012_complete() and (game_state.can_start_q007() or game_state.is_q007_complete())


func _can_use_q008_side_task() -> bool:
	return _are_core_tasks_complete() and game_state.is_q012_complete() and game_state.is_q010_complete() and (game_state.can_start_q008() or game_state.is_q008_complete())


func _can_use_q009_side_task() -> bool:
	return _are_core_tasks_complete() and game_state.is_q012_complete() and game_state.is_q007_complete() and (game_state.can_start_q009() or game_state.is_q009_complete())


func _can_use_q010_side_task() -> bool:
	return _are_core_tasks_complete() and game_state.is_q012_complete() and game_state.is_q009_complete() and (game_state.can_start_q010() or game_state.is_q010_complete())


func _should_show_q009_task_card() -> bool:
	return _can_use_q009_side_task() and not game_state.is_q010_complete()


func _should_show_q010_task_card() -> bool:
	return _can_use_q010_side_task() and not game_state.is_q010_complete()


func _can_use_q011_mode() -> bool:
	return _can_show_q011_area() and game_state.can_start_q011()


func _can_show_q011_area() -> bool:
	return _are_core_tasks_complete() and game_state.is_q012_complete() and game_state.is_q008_complete() and (game_state.can_start_q011() or game_state.is_q011_complete())


func _should_show_q011_area_contents() -> bool:
	return _can_show_q011_area() and (q011_mode or game_state.is_q011_complete())


func _pointer_down(position: Vector2, screen_position := Vector2(-1.0, -1.0)) -> void:
	if screen_position.x < 0.0:
		screen_position = position
	if dragging_board >= 0 or dragging_pond_stone >= 0 or dragging_q005_plant >= 0 or dragging_q006_decor >= 0 or dragging_q008_path >= 0 or dragging_q011_item >= 0:
		return
	if q011_mode:
		if _can_use_q011_mode():
			for item_id in range(GameState.Q011_ITEM_TOTAL):
				if game_state.q011_item_is_available(item_id) and _q011_item_inventory_rect(item_id).has_point(screen_position):
					dragging_q011_item = item_id
					q011_drag_start_position = position
					q011_drag_position = position
					message = "把%s拖到任意空槽，绿色时松开。" % Q011_ITEM_NAMES[item_id]
					message_color = Color("fff7cf")
					queue_redraw()
					return
		message = "请从整理托盘中选择尚未放置的物品。"
		message_color = Color("ffe1b8")
		queue_redraw()
		return
	if build_mode and _can_use_q006_build_mode():
		for placed_decor_id in range(GameState.Q006_DECOR_TOTAL):
			var placed_slot: int = game_state.q006_slot_for_decoration(placed_decor_id)
			if placed_slot >= 0 and _q006_decor_rect(placed_decor_id).grow(12).has_point(position):
				dragging_q006_decor = placed_decor_id
				q006_decor_drag_from_slot = placed_slot
				q006_decor_drag_position = position
				q006_decor_drag_start_screen_position = screen_position
				q006_decor_drag_moved = false
				message = "点一下收回装饰，拖动可以换个位置。"
				message_color = Color("fff7cf")
				queue_redraw()
				return
		for decor_id in range(GameState.Q006_DECOR_TOTAL):
			if game_state.q006_decor_is_available(decor_id) and _q006_decor_inventory_rect(decor_id).has_point(screen_position):
				dragging_q006_decor = decor_id
				q006_decor_drag_from_slot = -1
				q006_decor_drag_position = position
				q006_decor_drag_start_screen_position = screen_position
				q006_decor_drag_moved = false
				message = "把装饰拖到岛上空地，暖金光圈亮起时松开。"
				message_color = Color("fff7cf")
				queue_redraw()
				return
		message = "请选择装饰，或点击已放置的装饰开始移动。"
		message_color = Color("fff7cf")
		queue_redraw()
		return
	if _can_start_pond_stage():
		for stone_id in range(GameState.POND_STONE_TOTAL):
			if game_state.pond_stones_placed[stone_id]:
				continue
			if _pond_stone_rect(stone_id).grow(12).has_point(position):
				dragging_pond_stone = stone_id
				pond_drag_position = position
				message = "把石头拖进池塘，水波亮起时松手。"
				message_color = Color("fff7cf")
				queue_redraw()
				return

	if _can_start_q005_stage():
		# Flower collection is an interaction step; the bloom remains in its bed,
		# so there is no second inventory-to-the-same-plot drag operation.
		pass

	if _can_use_q008_side_task() and game_state.can_start_q008():
		for material_id in range(GameState.Q008_PATH_SLOT_TOTAL):
			if not game_state.q008_path_material_is_available(material_id):
				continue
			if _q008_path_material_rect(material_id).grow(12).has_point(screen_position):
				dragging_q008_path = material_id
				q008_path_drag_position = position
				message = "把路面石板拖到小路的空槽位。"
				message_color = Color("fff7cf")
				queue_redraw()
				return

	for board_id in range(GameState.BOARD_TOTAL):
		if not game_state.collected[board_id] and _board_rect(board_id).grow(12).has_point(position):
			_try_collect_board(board_id)
			return

	for board_id in range(GameState.BOARD_TOTAL):
		if game_state.can_place_board(board_id) and _inventory_rect(board_id).has_point(screen_position):
			dragging_board = board_id
			drag_position = position
			message = "拖动木板到桥面缺口，松手放下。"
			message_color = Color("fff7cf")
			queue_redraw()
			return


func _pointer_up(position: Vector2, _screen_position := Vector2(-1.0, -1.0)) -> void:
	if dragging_q011_item >= 0:
		var item_id := dragging_q011_item
		var target_slot := _q011_slot_at(position)
		dragging_q011_item = -1
		q011_drag_start_position = Vector2.ZERO
		q011_drag_position = Vector2.ZERO
		if target_slot >= 0 and game_state.place_q011_item(item_id, target_slot):
			message = "%s放置成功！整理进度 %d/3。" % [Q011_ITEM_NAMES[item_id], game_state.q011_placed_count()]
			message_color = Color("d9ffd0")
			_save_game()
			if game_state.is_q011_complete():
				q011_mode = false
				message = "额外地块整理完成！可以自由探索，或点击“建造”调整花园。"
				message_color = Color("fff1a8")
		else:
			message = "这个位置不合适，%s没有丢失。" % Q011_ITEM_NAMES[item_id]
			message_color = Color("ffe1b8")
		_refresh_build_controls()
		queue_redraw()
		return

	if dragging_q006_decor >= 0:
		var decor_id := dragging_q006_decor
		var from_slot := q006_decor_drag_from_slot
		var q006_was_complete: bool = game_state.is_q006_complete()
		var drop_valid := _q006_decor_drop_is_valid(decor_id, position)
		var was_click := from_slot >= 0 and not q006_decor_drag_moved
		dragging_q006_decor = -1
		q006_decor_drag_from_slot = -1
		q006_decor_drag_position = Vector2.ZERO
		q006_decor_drag_start_screen_position = Vector2.ZERO
		q006_decor_drag_moved = false
		var placed_successfully := false
		if was_click:
			placed_successfully = game_state.remove_q006_decoration(decor_id, from_slot)
			if placed_successfully:
				message = "装饰已收回托盘，拖到喜欢的位置再摆下。"
				message_color = Color("d9ffd0")
				_save_game()
		elif drop_valid and from_slot >= 0:
			placed_successfully = game_state.move_q006_decoration_to(decor_id, from_slot, position)
		elif drop_valid:
			placed_successfully = game_state.place_q006_decoration_at(decor_id, position)
		if placed_successfully and not was_click:
			_start_task_transition(position, "装饰摆好了")
			message = "摆放成功！两座岛的空草地都可以调整装饰。"
			message_color = Color("d9ffd0")
			_save_game()
			if not q006_was_complete and game_state.is_q006_complete():
				build_mode = false
				_start_task_transition(position, "花园布置完成")
				message = "花园装饰完成！回到兔子身边参加小岛庆祝。"
				message_color = Color("fff1a8")
		elif not placed_successfully:
			message = "这个位置不合适，装饰没有丢失。"
			message_color = Color("ffe1b8")
		_refresh_build_controls()
		queue_redraw()
		return

	if dragging_pond_stone >= 0:
		var stone_id := dragging_pond_stone
		var target_slot := _pond_drag_target_at(position)
		dragging_pond_stone = -1
		pond_drag_position = Vector2.ZERO
		if target_slot >= 0 and game_state.place_pond_stone(stone_id):
			pond_ripple_position = position
			pond_ripple_remaining = 1.0
			_start_collect_sparkles(position, Color("a9e7f0"))
			message = "池边石头放好 %d/3！" % game_state.pond_stones_placed.count(true)
			message_color = Color("d9ffd0")
			_save_game()
			if game_state.is_pond_complete():
				_start_task_transition(POND_RECT.get_center(), "池塘恢复清澈")
				message = "池塘整理好了！下一步：去照料乌龟的花园。"
				message_color = Color("fff1a8")
		else:
			message = "这个位置不合适，石头没有丢失。"
			message_color = Color("ffe1b8")
		queue_redraw()
		return

	if dragging_q005_plant >= 0:
		dragging_q005_plant = -1
		q005_plant_drag_position = Vector2.ZERO
		message = "花苗已经留在花圃里，不需要再拖回去。走近乌龟交花束即可。"
		message_color = Color("fff1a8")
		queue_redraw()
		return

	if dragging_q008_path >= 0:
		var material_id := dragging_q008_path
		var target_slot := _q008_path_slot_at(position)
		dragging_q008_path = -1
		q008_path_drag_position = Vector2.ZERO
		if target_slot >= 0 and game_state.place_q008_path(material_id, target_slot):
			_start_collect_sparkles(Q008_PATH_SLOT_RECTS[target_slot].get_center(), Color("fff1a8"))
			message = "路面石板放好 %d/3！" % game_state.q008_path_placed_count()
			message_color = Color("d9ffd0")
			_save_game()
			if game_state.is_q008_complete():
				_start_task_transition(Q008_PATH_SLOT_RECTS[target_slot].get_center(), "小路连起来了")
				message = "三块石板连成小路！小路整理完成。"
				message_color = Color("fff1a8")
		else:
			message = "这个位置不合适，路面石板没有丢失。"
			message_color = Color("ffe1b8")
		queue_redraw()
		return

	if dragging_board < 0:
		return
	var board_id := dragging_board
	var target_slot := _drag_target_slot_at(position)
	dragging_board = -1
	if target_slot >= 0 and game_state.place_board(board_id, target_slot):
		_start_collect_sparkles(BRIDGE_SLOTS[game_state.placed_count() - 1].get_center(), Color("fff1a8"))
		message = "桥板放好 %d/3！" % game_state.placed_count()
		message_color = Color("d9ffd0")
		_save_game()
		if game_state.is_complete():
			bridge_repair_remaining = BRIDGE_REPAIR_DURATION
			if not rabbit_help_requested:
				rabbit_intro_remaining = 12.0
			rabbit_dialog_open = false
			task_details_open = false
			if task_card_button != null:
				task_card_button.size = _task_card_control_size()
			_start_task_transition(BRIDGE_RECT.get_center(), "小桥修好了")
			message = "太棒了！小桥修好了，右侧区域已经开放！"
			message_color = Color("fff1a8")
	else:
		message = "还差一点：把木板拖到桥面缺口，松手放下。木板没有丢失。"
		message_color = Color("ffe1b8")
	queue_redraw()


func _try_collect_nearby() -> void:
	if not build_mode and not q011_mode and player_position.distance_to(COMPETITION_GATE_POSITION) <= COMPETITION_GATE_RADIUS and not _competition_gate_task_conflict():
		if game_state.is_complete():
			_open_competition_session()
		else:
			message = "先和兔子一起修好小桥，竞技岛就会开放。"
			message_color = Color("fff1a8")
		queue_redraw()
		return
	if game_state.is_q012_complete() and celebration_remaining > 0.0:
		return
	if game_state.can_start_q012():
		if player_position.distance_to(Q012_RABBIT_POSITION) <= COLLECTION_RADIUS:
			if game_state.complete_q012():
				celebration_remaining = CELEBRATION_DURATION
				_start_task_transition(Q012_RABBIT_POSITION, "主线完成 · 开始庆祝")
				_save_game()
				message = "主线故事完成！和兔子一起庆祝吧，之后可自由探索。"
				message_color = Color("fff1a8")
		else:
			message = "主线最后一步：走到兔子身边，按互动键参加小岛庆祝。"
			message_color = Color("fff1a8")
		queue_redraw()
		return
	if _nearby_ambient_animal_id() != "" and not _has_nearby_active_task_interaction():
		_try_nearby_animal_greeting()
		queue_redraw()
		return

	if not game_state.is_q012_complete() and player_position.distance_to(_rabbit_position()) <= COLLECTION_RADIUS:
		rabbit_dialog_open = true
		rabbit_help_requested = true
		rabbit_target_remaining = 6.0
		rabbit_intro_remaining = 0.0
		message = _rabbit_feedback_text()
		message_color = Color("d9ffd0")
		_update_interact_button()
		queue_redraw()
		return

	if _can_use_q007_side_task() and game_state.can_start_q007() and _try_q007_interaction():
		queue_redraw()
		return

	if _can_start_q005_stage() and _try_q005_interaction():
		queue_redraw()
		return
	if _try_free_plant_interaction():
		queue_redraw()
		return

	if _try_pond_interaction():
		queue_redraw()
		return

	if _can_use_q010_side_task() and game_state.can_start_q010() and _try_q010_interaction():
		queue_redraw()
		return

	if game_state.can_start_q004():
		_try_q004_interaction()
		queue_redraw()
		return

	if _can_use_q009_side_task() and game_state.can_start_q009() and _try_q009_interaction():
		queue_redraw()
		return

	if _can_use_q009_side_task() and game_state.q009_bird_interaction_unlocked() and _try_q009_bird_interaction():
		queue_redraw()
		return

	if game_state.can_collect_seed():
		if player_position.distance_to(SEED_POSITION) <= COLLECTION_RADIUS:
			if game_state.collect_seed():
				_start_collect_sparkles(SEED_POSITION, Color("f2c879"))
				message = "找到种子啦！现在去右侧花圃种下。"
				message_color = Color("d9ffd0")
				_save_game()
		else:
			message = "过桥后到右侧找一找闪亮的种子。"
			message_color = Color("fff1a8")
		queue_redraw()
		return

	if game_state.can_plant_seed():
		if player_position.distance_to(FLOWERBED_POSITION) <= FLOWERBED_INTERACTION_RADIUS:
			if game_state.plant_seed():
				rabbit_dialog_open = false
				_start_task_transition(FLOWERBED_POSITION, "种子种下了")
				message = "种植成功！幼苗长出来了！"
				message_color = Color("d9ffd0")
				_save_game()
		else:
			message = "带着种子到右侧花圃，再按互动键种下。"
			message_color = Color("fff1a8")
		queue_redraw()
		return

	if _try_nearby_animal_greeting():
		queue_redraw()
		return

	if game_state.is_seed_complete():
		if not game_state.is_q004_complete():
			message = "幼苗长出来了！下一步：帮狐狸收集木材、建好小屋。"
		elif not game_state.is_pond_complete():
			message = "狐狸已经入住了！下一步：把石头拖进池塘，水波亮起时松手。"
		else:
			message = "幼苗长出来了，继续探索右侧区域吧！"
		message_color = Color("d9ffd0")
		queue_redraw()
		return

	var nearest_id := -1
	var nearest_distance := COLLECTION_RADIUS
	for board_id in range(GameState.BOARD_TOTAL):
		if game_state.collected[board_id]:
			continue
		var distance := player_position.distance_to(BOARD_POSITIONS[board_id])
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_id = board_id
	if nearest_id >= 0:
		_try_collect_board(nearest_id)
	else:
		message = "请走到木板旁边，再按右下角按钮或 E 键。"
		message_color = Color("ffe1b8")


func _try_q007_interaction() -> bool:
	if player_position.distance_to(Q007_SHELL_POSITION) > COLLECTION_RADIUS:
		return false
	if game_state.collect_q007_shell():
		_start_collect_sparkles(Q007_SHELL_POSITION, Color("fff1a8"))
		_save_game()
		message = "隐藏的贝壳完成！获得珍珠贝壳摆件。"
		message_color = Color("fff1a8")
		return true
	return false


func _try_q005_interaction() -> bool:
	var turtle_distance := player_position.distance_to(turtle_position)
	if game_state.q005_plant_count() == GameState.Q005_PLANT_TOTAL and not game_state.q005_harvest_delivered:
		if turtle_distance <= Q005_TURTLE_INTERACTION_RADIUS and game_state.deliver_q005_harvest():
			_start_task_transition(turtle_position, "乌龟收到花束")
			_save_game()
			message = "花束交给乌龟了！花园恢复生机，可以开始布置装饰。"
			message_color = Color("fff1a8")
		else:
			message = "花束已经采好，走到乌龟身边点“送花”。"
			message_color = Color("fff7cf")
		return true
	if turtle_distance <= Q005_TURTLE_INTERACTION_RADIUS:
		if not game_state.q005_watered:
			message = "乌龟：先给浇水点浇水，花苗长好后再采花。"
		elif game_state.q005_plant_count() < GameState.Q005_PLANT_TOTAL:
			message = "乌龟：花已经开了，采下三朵后带回来给我看看吧。"
		message_color = Color("d9ffd0")
		return true
	var watering_distance := player_position.distance_to(Q005_WATERING_POINT_POSITION)
	# Match the button label and tutorial order: before the garden is watered,
	# the watering point always wins over overlapping flower hit areas.
	if not game_state.q005_watered and watering_distance <= Q005_WATERING_RADIUS:
		if game_state.water_q005():
			q005_growth_remaining = Q005_GROWTH_DURATION
			_start_task_transition(Q005_WATERING_POINT_POSITION, "花苗喝饱水了")
			_save_game()
			message = "浇水成功！等花苗长好，再逐株采下三朵花。"
			message_color = Color("d9ffd0")
		else:
			message = "花园已经浇过水了。走近盛开的花，逐株采收。"
			message_color = Color("fff1a8")
		return true
	var target_id := -1
	var nearest_distance := Q005_INTERACTION_RADIUS
	for plant_id in range(GameState.Q005_PLANT_TOTAL):
		if game_state.q005_plants_collected[plant_id]:
			continue
		var distance := player_position.distance_to(Q005_PLANT_POSITIONS[plant_id])
		if distance <= nearest_distance:
			target_id = plant_id
			nearest_distance = distance
	if target_id >= 0 and not game_state.q005_watered:
		message = "先给花园浇水，植物长好后才能采集。"
		message_color = Color("fff1a8")
		return true
	if target_id >= 0 and game_state.collect_q005_plant(target_id):
		_start_task_transition(Q005_PLANT_POSITIONS[target_id], "采下一朵花")
		_save_game()
		if game_state.q005_plant_count() == GameState.Q005_PLANT_TOTAL:
			message = "三朵花都采好了！花圃仍然盛开，回到乌龟身边交花束。"
			message_color = Color("fff1a8")
		else:
			message = "采到一朵花！收获 %d/3；花圃会保留盛开的植株。" % game_state.q005_plant_count()
			message_color = Color("d9ffd0")
		return true
	if _can_show_pond_area() and player_position.distance_to(POND_RECT.get_center()) <= POND_INTERACTION_RADIUS:
		return _try_pond_interaction()
	return false


func _try_pond_interaction() -> bool:
	if not _can_show_pond_area() or player_position.distance_to(POND_RECT.get_center()) > POND_INTERACTION_RADIUS:
		return false
	if game_state.is_q012_complete():
		if game_state.fishing_phase == 0:
			if game_state.start_fishing():
				fishing_bite_remaining = FISH_BITE_DURATION
				message = "鱼竿抛进池塘啦，耐心等浮漂动起来。"
				message_color = Color("d9ffd0")
				_save_game()
		elif game_state.fishing_phase == 1:
			game_state.cancel_fishing()
			fishing_bite_remaining = 0.0
			message = "你收起鱼竿了，想继续时再抛竿吧。"
			message_color = Color("fff7cf")
			_save_game()
		elif game_state.reel_fish():
			fishing_bite_remaining = 0.0
			_start_collect_sparkles(POND_RECT.get_center(), Color("a9e4e8"))
			message = "钓到一条小鱼！累计 %d 条，还可以再钓。" % game_state.fish_count
			message_color = Color("d9ffd0")
			_save_game()
		return true
	if game_state.is_pond_complete():
		pond_ripple_position = POND_RECT.get_center()
		pond_ripple_remaining = 1.0
		message = "池塘水面荡开一圈涟漪，乌龟开心地探出头。"
		message_color = Color("d9ffd0")
	else:
		message = "池塘还需要 %d 块石头；拖进水里，水波亮起时松手。" % (GameState.POND_STONE_TOTAL - game_state.pond_stones_placed.count(true))
		message_color = Color("fff7cf")
	return true


func _try_free_plant_interaction() -> bool:
	var plant_id := _nearest_free_plant_id()
	if plant_id < 0:
		return false
	var plant_position: Vector2 = Q005_PLANT_POSITIONS[plant_id]
	match game_state.free_plant_phase[plant_id]:
		0:
			if game_state.start_free_plant(plant_id):
				message = "%s种下了！靠近它再浇水。" % Q010_SEED_LABELS[plant_id]
				message_color = Color("d9ffd0")
				_start_collect_sparkles(plant_position, Color("a9df88"))
				_save_game()
		1:
			if game_state.water_free_plant(plant_id):
				free_plant_growth_remaining[plant_id] = FREE_PLANT_GROWTH_DURATION
				message = "%s喝饱水了，等它慢慢长大。" % Q010_SEED_LABELS[plant_id]
				message_color = Color("d9ffd0")
				_start_task_transition(plant_position, "植物开始生长")
				_save_game()
		2:
			message = "%s正在长大，再过一会儿就能收获。" % Q010_SEED_LABELS[plant_id]
			message_color = Color("fff7cf")
		3:
			if game_state.harvest_free_plant(plant_id):
				free_plant_growth_remaining[plant_id] = 0.0
				message = "收获了%s！已经收获 %d 次，还能继续种。" % [Q010_SEED_LABELS[plant_id], game_state.free_plant_harvests[plant_id]]
				message_color = Color("fff1a8")
				_start_collect_sparkles(plant_position, Color("f0cb72"))
				_save_game()
	return true


func _try_turtle_interaction() -> bool:
	if not game_state.is_pond_complete() or player_position.distance_to(turtle_position) > Q005_TURTLE_INTERACTION_RADIUS:
		return false
	return _show_animal_greeting("turtle", turtle_position, Color("a9df88"))


func _try_fox_interaction() -> bool:
	if not game_state.is_q004_complete() or player_position.distance_to(HOUSE_POSITION) > 142.0:
		return false
	return _show_animal_greeting("fox", HOUSE_POSITION, Color("f0ba74"))


func _try_q004_interaction() -> void:
	var near_house := player_position.distance_to(HOUSE_POSITION) <= HOUSE_INTERACTION_RADIUS
	if near_house and game_state.wood_count() > game_state.delivered_wood_count():
		if game_state.deliver_next_wood():
			_start_collect_sparkles(HOUSE_POSITION + Vector2(0, 38), Color("fff1a8"))
			_save_game()
			if game_state.is_q004_complete():
				fox_welcome_remaining = 5.0
				_start_task_transition(HOUSE_POSITION, "狐狸搬进新家")
				message = "小屋建好了！狐狸入住了！下一步：整理池塘边的石头。"
				message_color = Color("fff1a8")
			else:
				message = "木材交付成功！还需要 %d 份。" % (GameState.Q004_WOOD_TOTAL - game_state.delivered_wood_count())
				message_color = Color("d9ffd0")
			return

	var nearest_id := -1
	var nearest_distance := COLLECTION_RADIUS
	for wood_id in range(GameState.Q004_WOOD_TOTAL):
		if game_state.wood_collected[wood_id]:
			continue
		var distance := player_position.distance_to(WOOD_POSITIONS[wood_id])
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_id = wood_id
	if nearest_id >= 0 and game_state.collect_wood(nearest_id):
		_start_collect_sparkles(WOOD_POSITIONS[nearest_id], Color("f2c879"))
		_save_game()
		message = "木材收集成功：%d/%d。" % [game_state.wood_count(), GameState.Q004_WOOD_TOTAL]
		message_color = Color("d9ffd0")
	elif near_house and game_state.wood_count() < GameState.Q004_WOOD_TOTAL:
		message = "木材还不够，请先收集 %d 份。" % (GameState.Q004_WOOD_TOTAL - game_state.wood_count())
		message_color = Color("fff1a8")
	elif near_house:
		message = "木材已经集齐，继续按互动键交付。"
		message_color = Color("fff1a8")
	elif game_state.wood_count() < GameState.Q004_WOOD_TOTAL:
		message = "请在岛上找到木材，再按互动键收集。"
		message_color = Color("fff1a8")
	else:
		message = "木材已集齐，请到小屋旁交付。"
		message_color = Color("fff1a8")


func _try_q009_interaction() -> bool:
	if game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL:
		if player_position.distance_to(Q009_BIRDHOUSE_POSITION) > Q009_BIRDHOUSE_INTERACTION_RADIUS:
			message = "材料已经找齐了！走到鸟屋旁边点“交材料”，亲手帮小鸟搭建。"
			message_color = Color("fff1a8")
			return true
		if game_state.deliver_next_q009_material():
			_start_task_transition(Q009_BIRDHOUSE_POSITION, "鸟屋逐渐搭起来")
			_save_game()
			if game_state.is_q009_complete():
				_release_player_from_completed_birdhouse()
				_start_task_transition(Q009_BIRDHOUSE_POSITION, "小鸟有新家了")
				message = "鸟屋建好了！去小鸟身边和它打个招呼。"
				message_color = Color("fff1a8")
			else:
				message = "材料交付 %d/3，小鸟正在搭建鸟屋。" % game_state.q009_material_delivery_count()
				message_color = Color("d9ffd0")
			return true
	var nearest_id := -1
	var nearest_distance := COLLECTION_RADIUS
	for material_id in range(GameState.Q009_MATERIAL_TOTAL):
		if game_state.q009_materials_collected[material_id]:
			continue
		var distance := player_position.distance_to(Q009_MATERIAL_POSITIONS[material_id])
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_id = material_id
	if nearest_id >= 0 and game_state.collect_q009_material(nearest_id):
		_start_collect_sparkles(Q009_MATERIAL_POSITIONS[nearest_id], Color("fff1a8"))
		_save_game()
		if game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL:
			message = "材料收集齐了！现在去鸟屋旁边逐份交付。"
			message_color = Color("fff1a8")
		else:
			message = "找到%s！材料收集 %d/3。" % [Q009_MATERIAL_LABELS[nearest_id], game_state.q009_material_count()]
			message_color = Color("d9ffd0")
		return true
	message = "请在岛上找到 3 份鸟屋材料，靠近后按互动键收集。"
	message_color = Color("fff1a8")
	return true


func _try_q009_bird_interaction() -> bool:
	if player_position.distance_to(Q009_BIRD_POSITION) > Q009_BIRD_INTERACTION_RADIUS:
		return false
	return _show_animal_greeting("bird", Q009_BIRD_POSITION, Color("fff1a8"))


func _nearby_ambient_animal_id() -> String:
	var candidate_id := ""
	var candidate_distance := INF
	var rabbit_distance := player_position.distance_to(_rabbit_position())
	if game_state.is_complete() and rabbit_distance <= COLLECTION_RADIUS and AnimalInteraction.ambient_response("rabbit", game_state) != "":
		candidate_id = "rabbit"
		candidate_distance = rabbit_distance
	var fox_distance := player_position.distance_to(HOUSE_POSITION)
	if fox_distance <= 142.0 and AnimalInteraction.ambient_response("fox", game_state) != "" and fox_distance < candidate_distance:
		candidate_id = "fox"
		candidate_distance = fox_distance
	var turtle_distance := player_position.distance_to(turtle_position)
	if turtle_distance <= Q005_TURTLE_INTERACTION_RADIUS and AnimalInteraction.ambient_response("turtle", game_state) != "" and turtle_distance < candidate_distance:
		candidate_id = "turtle"
		candidate_distance = turtle_distance
	var bird_distance := player_position.distance_to(Q009_BIRD_POSITION)
	if bird_distance <= Q009_BIRD_INTERACTION_RADIUS and AnimalInteraction.ambient_response("bird", game_state) != "" and bird_distance < candidate_distance:
		candidate_id = "bird"
	return candidate_id


func _has_nearby_active_task_interaction() -> bool:
	if _can_use_q007_side_task() and game_state.can_start_q007() and player_position.distance_to(Q007_SHELL_POSITION) <= COLLECTION_RADIUS:
		return true
	if _can_start_q005_stage():
		if player_position.distance_to(turtle_position) <= Q005_TURTLE_INTERACTION_RADIUS:
			return true
		if not game_state.q005_watered and player_position.distance_to(Q005_WATERING_POINT_POSITION) <= Q005_WATERING_RADIUS:
			return true
		if game_state.q005_watered and _nearest_uncollected_q005_plant() >= 0:
			return true
	if game_state.can_use_free_life() and _nearest_free_plant_id() >= 0:
		return true
	if game_state.is_q012_complete() and player_position.distance_to(POND_RECT.get_center()) <= POND_INTERACTION_RADIUS:
		return true
	if _can_use_q010_side_task() and game_state.can_start_q010() and _nearest_uncollected_q010_seed() >= 0:
		return true
	if game_state.can_start_q004() and (player_position.distance_to(HOUSE_POSITION) <= HOUSE_INTERACTION_RADIUS or _nearest_uncollected_wood() >= 0):
		return true
	if _can_use_q009_side_task() and game_state.can_start_q009():
		if game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL:
			if player_position.distance_to(Q009_BIRDHOUSE_POSITION) <= Q009_BIRDHOUSE_INTERACTION_RADIUS:
				return true
		elif _nearest_uncollected_q009_material() >= 0:
			return true
	if _can_use_q009_side_task() and game_state.q009_bird_interaction_unlocked() and player_position.distance_to(Q009_BIRD_POSITION) <= Q009_BIRD_INTERACTION_RADIUS:
		return true
	if game_state.can_collect_seed() and player_position.distance_to(SEED_POSITION) <= COLLECTION_RADIUS:
		return true
	if game_state.can_plant_seed() and player_position.distance_to(FLOWERBED_POSITION) <= FLOWERBED_INTERACTION_RADIUS:
		return true
	return not game_state.is_complete() and _nearest_uncollected_board() >= 0


func _try_nearby_animal_greeting() -> bool:
	match _nearby_ambient_animal_id():
		"rabbit":
			return _show_animal_greeting("rabbit", _rabbit_position(), Color("d9df9f"))
		"fox":
			return _try_fox_interaction()
		"turtle":
			return _try_turtle_interaction()
		"bird":
			return _try_q009_bird_interaction()
	return false


func _show_animal_greeting(animal_id: String, position: Vector2, sparkle_color: Color) -> bool:
	var response: String = AnimalInteraction.ambient_response(animal_id, game_state)
	if response.is_empty():
		return false
	if float(animal_interaction_cooldowns.get(animal_id, 0.0)) <= 0.0:
		message = response
		message_color = Color("d9ffd0")
		_start_collect_sparkles(position, sparkle_color)
		animal_interaction_cooldowns[animal_id] = AnimalInteraction.AMBIENT_REPEAT_COOLDOWN
	return true


func _tick_animal_interaction_cooldowns(delta: float) -> void:
	for animal_id in animal_interaction_cooldowns.keys():
		var remaining: float = maxf(float(animal_interaction_cooldowns[animal_id]) - delta, 0.0)
		if remaining == 0.0:
			animal_interaction_cooldowns.erase(animal_id)
		else:
			animal_interaction_cooldowns[animal_id] = remaining


func _try_q010_interaction() -> bool:
	var nearest_id := -1
	var nearest_distance := COLLECTION_RADIUS
	for seed_id in range(GameState.Q010_SEED_TOTAL):
		if game_state.q010_seeds_collected[seed_id]:
			continue
		var distance := player_position.distance_to(Q010_SEED_POSITIONS[seed_id])
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_id = seed_id
	if nearest_id < 0 or not game_state.collect_q010_seed(nearest_id):
		return false
	_start_collect_sparkles(Q010_SEED_POSITIONS[nearest_id], Color("fff1a8"))
	_save_game()
	if game_state.is_q010_complete():
		message = "种子收藏完成！植物外观已解锁。"
		message_color = Color("fff1a8")
	else:
		message = "收集成功！%s：%d/3。" % [Q010_SEED_LABELS[nearest_id], game_state.q010_seed_count()]
		message_color = Color("d9ffd0")
	return true


func _try_collect_board(board_id: int) -> void:
	if player_position.distance_to(BOARD_POSITIONS[board_id]) > COLLECTION_RADIUS:
		message = "还要再靠近一点，就能捡起这块木板。"
		message_color = Color("ffe1b8")
		return
	if game_state.collect_board(board_id):
		_start_collect_sparkles(BOARD_POSITIONS[board_id], Color("f2c879"))
		message = "收集成功！木板：%d/3。" % game_state.board_count()
		message_color = Color("d9ffd0")
		_save_game()
	if game_state.board_count() == GameState.BOARD_TOTAL:
		message = "木板集齐了！拖动下方木板到桥面缺口。"
		message_color = Color("fff1a8")
	queue_redraw()


func _move_player_safely(displacement: Vector2) -> bool:
	var distance := displacement.length()
	if distance <= 0.001:
		return false
	var step_count := maxi(1, ceili(distance / PLAYER_MOVE_SUBSTEP))
	var step := displacement / float(step_count)
	var moved := false
	for _step_id in range(step_count):
		var foot := player_position + PLAYER_FOOT_OFFSET
		var toward_bridge := (step.x > 0.0 and player_position.x >= 680.0 and player_position.x <= 760.0) or (step.x < 0.0 and player_position.x >= 885.0 and player_position.x <= 945.0)
		var guide_lower_entry: bool = game_state.bridge_repaired and toward_bridge and step.y <= 0.01 and absf(step.y) <= absf(step.x) and foot.y > 398.0 and foot.y < 442.0
		if guide_lower_entry:
			var tangent := Vector2(step.x, -absf(step.x) * 0.65).limit_length(step.length())
			if _is_walkable(player_position + tangent):
				player_position += tangent
				moved = true
				continue
		var combined := player_position + step
		if _is_walkable(combined):
			player_position = combined
			moved = true
			continue
		# At a lower bridge entrance, a horizontal push can meet the curved
		# deck before reaching its safe lane. Correct gently uphill on solid
		# ground only; never steer outward input or assist in the river middle.
		if guide_lower_entry:
			var guided := player_position + Vector2(0, -minf(absf(step.x) * 0.65, foot.y - 390.0))
			if _is_walkable(guided):
				player_position = guided
				moved = true
				continue
		# Resolve each axis separately after a blocked diagonal step. This lets
		# the character slide along shores, the bridge head and building walls.
		var first_axis := Vector2(step.x, 0) if absf(step.x) >= absf(step.y) else Vector2(0, step.y)
		var second_axis := Vector2(0, step.y) if absf(step.x) >= absf(step.y) else Vector2(step.x, 0)
		var first_candidate := player_position + first_axis
		if first_axis.length_squared() > 0.0 and _is_walkable(first_candidate):
			player_position = first_candidate
			moved = true
		var second_candidate := player_position + second_axis
		if second_axis.length_squared() > 0.0 and _is_walkable(second_candidate):
			player_position = second_candidate
			moved = true
	return moved


func _is_walkable(position: Vector2) -> bool:
	if game_state == null:
		return false
	var foot := position + PLAYER_FOOT_OFFSET
	var sample_offsets := [
		Vector2.ZERO,
		Vector2(-PLAYER_COLLISION_HALF_WIDTH, 0), Vector2(PLAYER_COLLISION_HALF_WIDTH, 0),
		Vector2(0, -PLAYER_COLLISION_HALF_DEPTH), Vector2(0, PLAYER_COLLISION_HALF_DEPTH),
		Vector2(-PLAYER_COLLISION_HALF_WIDTH * 0.7, -PLAYER_COLLISION_HALF_DEPTH * 0.7),
		Vector2(PLAYER_COLLISION_HALF_WIDTH * 0.7, -PLAYER_COLLISION_HALF_DEPTH * 0.7),
		Vector2(-PLAYER_COLLISION_HALF_WIDTH * 0.7, PLAYER_COLLISION_HALF_DEPTH * 0.7),
		Vector2(PLAYER_COLLISION_HALF_WIDTH * 0.7, PLAYER_COLLISION_HALF_DEPTH * 0.7),
	]
	for offset in sample_offsets:
		if not _is_ground_support(foot + offset):
			return false
	return not _player_overlaps_solid_obstacle(foot)


func _is_ground_support(point: Vector2) -> bool:
	if Geometry2D.is_point_in_polygon(point, left_island_walk_polygon):
		return true
	if game_state.bridge_repaired and Geometry2D.is_point_in_polygon(point, right_island_walk_polygon):
		return true
	return game_state.bridge_repaired and _is_on_bridge_deck(point)


func _is_on_bridge_deck(point: Vector2) -> bool:
	if not game_state.bridge_repaired:
		return false
	return Geometry2D.is_point_in_polygon(point, bridge_walk_polygon)


func _player_overlaps_solid_obstacle(foot: Vector2) -> bool:
	var foot_rect := Rect2(
		foot - Vector2(PLAYER_COLLISION_HALF_WIDTH, PLAYER_COLLISION_HALF_DEPTH),
		Vector2(PLAYER_COLLISION_HALF_WIDTH * 2.0, PLAYER_COLLISION_HALF_DEPTH * 2.0)
	)
	for obstacle in SceneArt.BACKGROUND_OBSTACLES:
		var center: Vector2 = obstacle["center"]
		var radius: float = obstacle["radius"]
		if foot.distance_to(center) < radius + PLAYER_COLLISION_HALF_WIDTH:
			return true
	if game_state.seed_planted:
		var house_footprint := Rect2(466, 476, 108, 76)
		if foot_rect.intersects(house_footprint):
			return true
	if game_state.bridge_repaired and Geometry2D.is_point_in_polygon(foot, pond_collision_polygon):
		return true
	if game_state.is_q009_complete():
		# Keep the wall collision on the birdhouse's planted base. The canopy and
		# roof are artwork; a narrower base preserves the west-side walking lane.
		var birdhouse_footprint := Rect2(Q009_BIRDHOUSE_POSITION + Vector2(-26, -12), Vector2(52, 44))
		if foot_rect.intersects(birdhouse_footprint):
			return true
	# Turtle is a friendly walk-through NPC. It pauses for close interactions,
	# but never becomes a hard blocker on the narrow island paths.
	for decor_id in range(GameState.Q006_DECOR_TOTAL):
		if not game_state.q006_decor_placed[decor_id]:
			continue
		var decor_position: Vector2 = game_state.q006_decor_positions[decor_id]
		var decor_radius := 22.0 if decor_id == 0 else 16.0
		if foot.distance_to(decor_position) < decor_radius + PLAYER_COLLISION_HALF_WIDTH:
			return true
	return false


func _release_player_from_completed_birdhouse() -> void:
	var footprint := Rect2(Q009_BIRDHOUSE_POSITION + Vector2(-26, -12), Vector2(52, 44))
	var foot_rect := Rect2(
		player_position + PLAYER_FOOT_OFFSET - Vector2(PLAYER_COLLISION_HALF_WIDTH, PLAYER_COLLISION_HALF_DEPTH),
		Vector2(PLAYER_COLLISION_HALF_WIDTH * 2.0, PLAYER_COLLISION_HALF_DEPTH * 2.0)
	)
	if not foot_rect.intersects(footprint):
		return
	var safe_exit := Q009_BIRDHOUSE_POSITION + Vector2(-54, -48)
	if _is_walkable(safe_exit):
		player_position = safe_exit
	else:
		push_warning("Could not find the usual west-side exit from the completed birdhouse")


func _board_rect(board_id: int) -> Rect2:
	return Rect2(BOARD_POSITIONS[board_id] - Vector2(28, 14), Vector2(56, 28))


func _inventory_rect(board_id: int) -> Rect2:
	return Rect2(INVENTORY_ORIGIN + Vector2(INVENTORY_STEP * board_id, 0), Vector2(76, 46))


func _pond_stone_rect(stone_id: int) -> Rect2:
	return Rect2(POND_STONE_POSITIONS[stone_id] - Vector2(22, 16), Vector2(44, 32))


func _pond_drag_target_at(position: Vector2) -> int:
	if dragging_pond_stone < 0 or not game_state.can_place_pond_stone(dragging_pond_stone):
		return -1
	if not _pond_position_is_valid(position):
		return -1
	return game_state.pond_stone_install_order.find(-1)


func _pond_position_is_valid(position: Vector2) -> bool:
	var water_polygon := PackedVector2Array(POND_PLACEMENT_POLYGON)
	if Geometry2D.is_point_in_polygon(position, water_polygon):
		return true
	# A small forgiving edge around the natural water shape avoids requiring a
	# pixel-perfect drop while still rejecting the shore and surrounding island.
	for point_id in range(water_polygon.size()):
		var start: Vector2 = water_polygon[point_id]
		var finish: Vector2 = water_polygon[(point_id + 1) % water_polygon.size()]
		if position.distance_to(Geometry2D.get_closest_point_to_segment(position, start, finish)) <= 12.0:
			return true
	return false


func _q005_plant_inventory_rect(plant_id: int) -> Rect2:
	return Rect2(INVENTORY_ORIGIN + Vector2(INVENTORY_STEP * plant_id, 0), Vector2(76, 46))


func q005_plant_count() -> int:
	return game_state.q005_plant_count()


func _q005_plant_drag_target_at(position: Vector2) -> int:
	if dragging_q005_plant < 0 or not game_state.can_place_q005_plant(dragging_q005_plant, dragging_q005_plant):
		return -1
	if dragging_q005_plant >= Q005_PLANT_SLOTS.size():
		return -1
	return dragging_q005_plant if Q005_PLANT_SLOTS[dragging_q005_plant].grow(18).has_point(position) else -1


func _q005_plant_slot_is_drop_target(slot_id: int) -> bool:
	return dragging_q005_plant == slot_id and game_state.can_place_q005_plant(dragging_q005_plant, slot_id)


func _q005_plant_slot_is_hovered(slot_id: int) -> bool:
	return _q005_plant_slot_is_drop_target(slot_id) and Q005_PLANT_SLOTS[slot_id].grow(18).has_point(q005_plant_drag_position)


func _q006_decor_inventory_rect(decor_id: int) -> Rect2:
	return Rect2(Q006_DECOR_INVENTORY_ORIGIN + Vector2(Q006_DECOR_INVENTORY_STEP * decor_id, 0), Vector2(58, 40))


func _q006_decor_slot_rect(slot_id: int) -> Rect2:
	return Q006_DECOR_SLOTS[slot_id]


func _q006_decor_rect(decor_id: int) -> Rect2:
	if decor_id < 0 or decor_id >= game_state.q006_decor_positions.size():
		return Rect2()
	return Rect2(game_state.q006_decor_positions[decor_id] - Vector2(28, 23), Vector2(56, 46))


func _q006_decor_drop_is_valid(decor_id: int, position: Vector2) -> bool:
	if decor_id < 0 or decor_id >= GameState.Q006_DECOR_TOTAL:
		return false
	var on_left_grass := Q006_DECOR_LEFT_BOUNDS.grow(-16.0).has_point(position) and Geometry2D.is_point_in_polygon(position, q006_left_grass_polygon)
	var on_right_grass := Q006_DECOR_RIGHT_BOUNDS.grow(-14.0).has_point(position) and Geometry2D.is_point_in_polygon(position, q006_right_grass_polygon)
	if not on_left_grass and not on_right_grass:
		return false
	if position.distance_to(COMPETITION_GATE_POSITION) < 55.0:
		return false
	# Keep the bridge approaches, task path, pond, garden, house entrances and
	# NPC interaction space open while allowing the rest of both grassy islands.
	if POND_RECT.grow(18.0).has_point(position) or Q005_GARDEN_RECT.grow(18.0).has_point(position):
		return false
	if HOUSE_RECT.grow(24.0).has_point(position) or position.distance_to(RABBIT_HOME_POSITION) < 38.0:
		return false
	if Rect2(510, 344, 210, 62).has_point(position):
		return false
	if position.distance_to(Vector2(710, 392)) < 64.0 or position.distance_to(Vector2(922, 392)) < 64.0:
		return false
	if position.distance_to(Vector2(620, 478)) < 48.0 or position.distance_to(Vector2(638, 510)) < 38.0:
		return false
	if position.distance_to(turtle_position) < 88.0 or position.distance_to(Q012_RABBIT_POSITION) < 72.0:
		return false
	if position.distance_to(Q007_REWARD_POSITION) < 40.0:
		return false
	# Keep uncollected optional-task objects clear so decorations cannot hide
	# them or make their interaction radius awkward to reach.
	for material_id in range(GameState.Q009_MATERIAL_TOTAL):
		if not game_state.q009_materials_collected[material_id] and position.distance_to(Q009_MATERIAL_POSITIONS[material_id]) < 42.0:
			return false
	for seed_id in range(GameState.Q010_SEED_TOTAL):
		if not game_state.q010_seeds_collected[seed_id] and position.distance_to(Q010_SEED_POSITIONS[seed_id]) < 42.0:
			return false
	if (
		_can_use_q009_side_task()
		and game_state.can_start_q009()
		and game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL
		and position.distance_to(Q009_BIRDHOUSE_POSITION) < Q009_BIRDHOUSE_INTERACTION_RADIUS + 30.0
	):
		return false
	if game_state.is_q009_complete() and position.distance_to(Q009_BIRD_POSITION) < 54.0:
		return false
	for slot_id in range(GameState.Q011_ITEM_TOTAL):
		if game_state.q011_slot_occupants[slot_id] >= 0 and position.distance_to(Q011_SLOT_RECTS[slot_id].get_center()) < 44.0:
			return false
	for obstacle in SceneArt.BACKGROUND_OBSTACLES:
		if position.distance_to(obstacle["center"]) < float(obstacle["radius"]) + 28.0:
			return false
	for flower_position in [Vector2(1182, 205), Vector2(1182, 584)]:
		if position.distance_to(flower_position) < 34.0:
			return false
	for stone_id in range(GameState.POND_STONE_TOTAL):
		if game_state.pond_stones_placed[stone_id] and position.distance_to(POND_STONE_POSITIONS[stone_id]) < 34.0:
			return false
	for other_id in range(GameState.Q006_DECOR_TOTAL):
		if other_id == decor_id or not game_state.q006_decor_placed[other_id]:
			continue
		var item_clearance := 30.0 if decor_id == 1 or other_id == 1 else 38.0
		if position.distance_to(game_state.q006_decor_positions[other_id]) < item_clearance:
			return false
	return true


func _q006_decor_slot_at(position: Vector2) -> int:
	if dragging_q006_decor < 0:
		return -1
	return dragging_q006_decor if _q006_decor_drop_is_valid(dragging_q006_decor, position) else -1


func _q006_decor_slot_is_drop_target(slot_id: int) -> bool:
	return dragging_q006_decor >= 0 and slot_id == dragging_q006_decor and _q006_decor_drop_is_valid(dragging_q006_decor, q006_decor_drag_position)


func _q006_decor_slot_is_hovered(slot_id: int) -> bool:
	return _q006_decor_slot_is_drop_target(slot_id)


func _q008_path_material_rect(material_id: int) -> Rect2:
	return Rect2(Q008_PATH_MATERIAL_POSITIONS[material_id] - Vector2(28, 14), Vector2(56, 28))


func _q008_path_slot_at(position: Vector2) -> int:
	if not _can_use_q008_side_task() or dragging_q008_path < 0 or not game_state.q008_path_material_is_available(dragging_q008_path):
		return -1
	for slot_id in range(GameState.Q008_PATH_SLOT_TOTAL):
		if game_state.q008_path_slot_occupants[slot_id] < 0 and Q008_PATH_SLOT_RECTS[slot_id].grow(12).has_point(position):
			return slot_id
	return -1


func _q008_path_slot_is_drop_target(slot_id: int) -> bool:
	return _can_use_q008_side_task() and dragging_q008_path >= 0 and game_state.can_place_q008_path(dragging_q008_path, slot_id)


func _q008_path_slot_is_hovered(slot_id: int) -> bool:
	return _q008_path_slot_is_drop_target(slot_id) and Q008_PATH_SLOT_RECTS[slot_id].grow(12).has_point(q008_path_drag_position)


func _q011_item_inventory_rect(item_id: int) -> Rect2:
	return Rect2(Q011_INVENTORY_ORIGIN + Vector2(Q011_INVENTORY_STEP * item_id, 0), Vector2(76, 44))


func _q011_slot_at(position: Vector2) -> int:
	if not q011_mode or dragging_q011_item < 0 or not game_state.q011_item_is_available(dragging_q011_item):
		return -1
	for slot_id in range(GameState.Q011_ITEM_TOTAL):
		if game_state.q011_slot_occupants[slot_id] < 0 and Q011_SLOT_RECTS[slot_id].grow(12).has_point(position):
			return slot_id
	return -1


func _q009_material_rect(material_id: int) -> Rect2:
	return Rect2(Q009_MATERIAL_POSITIONS[material_id] - Vector2(24, 18), Vector2(48, 36))


func _slot_drop_rect(slot_id: int) -> Rect2:
	return BRIDGE_SLOTS[slot_id].grow(18)


func _drag_target_slot_at(position: Vector2) -> int:
	if dragging_board < 0 or not game_state.can_place_board(dragging_board):
		return -1
	# The save format associates each placed flag with its inventory board.
	# Accept the whole damaged deck while retaining those existing flags.
	var drop_area := Rect2(Vector2(773, 335), Vector2(115, 69))
	return dragging_board if drop_area.has_point(position) else -1


func _restart_game() -> void:
	game_state.reset()
	garden_focus_level = 0.0
	house_focus_level = 0.0
	rabbit_target_remaining = 0.0
	rabbit_intro_remaining = 0.0
	rabbit_help_requested = false
	rabbit_dialog_open = false
	task_details_open = false
	if game_menu_popup != null:
		game_menu_popup.hide()
	if restart_confirmation != null:
		restart_confirmation.visible = false
	if task_card_button != null:
		task_card_button.size = _task_card_control_size()
	player_position = Vector2(250, 500)
	turtle_position = Q005_TURTLE_POSITION
	player_facing = Vector2.RIGHT
	player_walk_phase = 0.0
	player_is_moving = false
	_reset_camera()
	collect_sparkle_remaining = 0.0
	q005_growth_remaining = 0.0
	watering_animation_remaining = 0.0
	pond_ripple_remaining = 0.0
	bridge_repair_remaining = 0.0
	celebration_remaining = 0.0
	fox_welcome_remaining = 0.0
	animal_interaction_cooldowns.clear()
	dragging_board = -1
	dragging_pond_stone = -1
	pond_drag_position = Vector2.ZERO
	dragging_q005_plant = -1
	q005_plant_drag_position = Vector2.ZERO
	build_mode = false
	dragging_q006_decor = -1
	q006_decor_drag_from_slot = -1
	q006_decor_drag_position = Vector2.ZERO
	q006_decor_drag_start_screen_position = Vector2.ZERO
	q006_decor_drag_moved = false
	dragging_q008_path = -1
	q008_path_drag_position = Vector2.ZERO
	q011_mode = false
	dragging_q011_item = -1
	q011_drag_start_position = Vector2.ZERO
	q011_drag_position = Vector2.ZERO
	_save_game()
	_refresh_build_controls()
	message = "已经重新开始：请先去帮助兔子收集 3 块木板。"
	message_color = Color("fff7cf")
	queue_redraw()


func _save_game() -> void:
	var save_data: Dictionary = game_state.to_save_data()
	if OS.has_feature("web"):
		if web_save_pending:
			# Keep only the newest in-memory snapshot while the browser lock is held.
			web_save_queued_data = save_data
			web_save_queued = true
			return
		_begin_web_save(save_data)
		return
	var next_revision := save_revision + 1
	save_data["_save_revision"] = next_revision
	var save_text := JSON.stringify(save_data)
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		message = "进度暂时无法保存，请检查设备存储权限。"
		message_color = Color("ffcfb3")
		return
	file.store_string(save_text)
	file.flush()
	file.close()
	save_revision = next_revision
	_refresh_build_controls()


func _begin_web_save(save_data: Dictionary) -> void:
	var next_revision := save_revision + 1
	save_data["_save_revision"] = next_revision
	web_save_pending_text = JSON.stringify(save_data)
	web_save_pending_revision = next_revision
	web_save_pending = true
	web_save_request_serial += 1
	web_save_active_request = web_save_request_serial
	var envelope := {"format": WEB_SAVE_MIRROR_FORMAT, "namespace": save_namespace, "revision": next_revision, "payload": save_data}
	var encoded := JSON.stringify(envelope)
	var script := """(() => {
	const request = %d;
	const key = %s;
	const namespace = %s;
	const expectedRevision = %d;
	const nextRevision = %d;
	const encoded = %s;
	const result = (status, revision) => { window.__wonderIsleSaveMirrorResult = [request, status, revision]; };
	window.__wonderIsleSaveMirrorResult = [request, 'pending', -1];
	try {
		const opening = indexedDB.open('wonder-isle-save-mirror-ledger', 1);
		opening.onupgradeneeded = () => { if (!opening.result.objectStoreNames.contains('mirrors')) opening.result.createObjectStore('mirrors'); };
		opening.onerror = () => result('unavailable', -1);
		opening.onsuccess = () => {
			const db = opening.result;
			let failure = 'unavailable';
			let settled = false;
			let tx;
			const finish = (status, revision) => { if (settled) return; settled = true; db.close(); result(status, revision); };
			try { tx = db.transaction('mirrors', 'readwrite'); }
			catch (_) { finish('unavailable', -1); return; }
			tx.oncomplete = () => finish('saved', nextRevision);
			tx.onabort = () => finish(failure, -1);
			tx.onerror = () => { failure = 'unavailable'; };
			const store = tx.objectStore('mirrors');
			const get = store.get(key);
			get.onerror = () => { failure = 'unavailable'; try { tx.abort(); } catch (_) {} };
			get.onsuccess = () => {
				try {
					const currentText = window.localStorage.getItem(key) || '';
					let localRevision = -1;
					if (currentText) {
						const current = JSON.parse(currentText);
						if (current && current.format === 'wonder-isle-save-mirror-v2') {
							if (current.namespace !== namespace || !current.payload || !Number.isSafeInteger(current.revision) || current.revision < 0) throw new Error('invalid mirror');
							localRevision = current.revision;
						} else if (current && Object.prototype.hasOwnProperty.call(current, '_save_revision')) {
							localRevision = Number.isSafeInteger(current._save_revision) && current._save_revision >= 0 ? current._save_revision : -2;
						} else localRevision = 0;
					}
					const ledger = get.result;
					let revision = localRevision;
					if (ledger) {
						if (!Number.isSafeInteger(ledger.revision) || ledger.revision < 0 || typeof ledger.envelope !== 'string') throw new Error('invalid ledger');
						if (ledger.revision > localRevision || (ledger.revision === localRevision && ledger.envelope !== currentText)) {
							window.localStorage.setItem(key, ledger.envelope);
							failure = 'conflict';
							tx.abort();
							return;
						}
						revision = Math.max(revision, ledger.revision);
					}
					if (revision !== expectedRevision) {
						failure = 'conflict';
						tx.abort();
						return;
					}
					window.localStorage.setItem(key, encoded);
					store.put({revision: nextRevision, envelope: encoded}, key);
				} catch (_) {
					failure = 'unavailable';
					try { tx.abort(); } catch (_) {}
				}
			};
		};
	} catch (_) { result('unavailable', -1); }
})()""" % [web_save_active_request, JSON.stringify(save_mirror_key), JSON.stringify(save_namespace), mirror_revision, next_revision, JSON.stringify(encoded)]
	JavaScriptBridge.eval(script, true)


func _poll_web_save_mirror_result() -> void:
	if not web_save_pending:
		return
	var raw_result = JavaScriptBridge.eval("JSON.stringify(window.__wonderIsleSaveMirrorResult || null)", true)
	if not raw_result is String:
		return
	var parsed: Variant = JSON.parse_string(raw_result)
	if not parsed is Array or parsed.size() < 3 or int(parsed[0]) != web_save_active_request or str(parsed[1]) == "pending":
		return
	var result := str(parsed[1])
	web_save_pending = false
	if result == "saved":
		save_revision = int(parsed[2])
		mirror_revision = save_revision
		if not _write_save_file(web_save_pending_text):
			message = "浏览器镜像已保存，但本地存档暂不可用；刷新时会从镜像恢复。"
			message_color = Color("ffcfb3")
		web_save_pending_text = ""
		if web_save_queued:
			var queued_data := web_save_queued_data
			web_save_queued_data = {}
			web_save_queued = false
			_begin_web_save(queued_data)
		else:
			_refresh_build_controls()
		return
	web_save_pending_text = ""
	web_save_queued_data = {}
	web_save_queued = false
	if result == "conflict":
		message = "另一个页面保存了更新进度，请刷新页面后继续。"
	else:
		message = "浏览器存储不可用，进度未保存。请检查网站存储权限或可用空间。"
	message_color = Color("ffcfb3")
	queue_redraw()


func _load_game() -> void:
	var mirror_text := _read_web_save_mirror()
	var mirror := _decode_save_snapshot(mirror_text)
	var disk := _decode_save_snapshot(_read_save_file())
	var selected: Dictionary = _select_save_snapshot(mirror, disk)
	if selected.get("valid", false):
		if game_state.load_save_data(selected.data):
			save_revision = int(selected.revision)
			mirror_revision = int(mirror.get("revision", -1)) if mirror.get("valid", false) else -1
			message = _loaded_progress_message()
			if selected == mirror:
				_write_save_file(JSON.stringify(selected.data))
			return
	if not mirror_text.is_empty() or not _read_save_file().is_empty():
		game_state.reset()
		message = "存档损坏或版本不兼容，已安全开始新游戏；原存档未被自动覆盖。"
		message_color = Color("ffe1b8")


func _read_save_file() -> String:
	if not FileAccess.file_exists(save_path):
		return ""
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return ""
	var value := file.get_as_text()
	file.close()
	return value


func _write_save_file(save_text: String) -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(save_text)
	file.flush()
	file.close()
	return true


func _decode_save_snapshot(snapshot_text: String) -> Dictionary:
	if snapshot_text.is_empty():
		return {"valid": false, "revision": -1}
	var json := JSON.new()
	if json.parse(snapshot_text) != OK:
		return {"valid": false, "revision": -1}
	var parsed = json.data
	if not parsed is Dictionary:
		return {"valid": false, "revision": -1}
	var payload: Dictionary = parsed
	var revision := 0 # Legacy raw saves have no revision and never beat WebFS.
	if str(parsed.get("format", "")) == WEB_SAVE_MIRROR_FORMAT:
		if str(parsed.get("namespace", "")) != save_namespace or not parsed.get("payload") is Dictionary:
			return {"valid": false, "revision": -1}
		var raw_revision = _validated_save_revision(parsed.get("revision", -1))
		if raw_revision < 0:
			return {"valid": false, "revision": -1}
		revision = raw_revision
		payload = parsed.payload
	else:
		var raw_revision = _validated_save_revision(parsed.get("_save_revision", 0))
		if raw_revision >= 0:
			revision = raw_revision
	var validator = GameState.new()
	if not validator.load_save_data(payload):
		return {"valid": false, "revision": -1}
	return {"valid": true, "revision": revision, "data": payload}


func _validated_save_revision(value: Variant) -> int:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return -1
	var number := float(value)
	if number < 0.0 or number > 9007199254740991.0 or not is_equal_approx(number, round(number)):
		return -1
	return int(number)


func _select_save_snapshot(mirror: Dictionary, disk: Dictionary) -> Dictionary:
	# WebFS wins ties; only a strictly newer, valid mirror may rehydrate it.
	if mirror.get("valid", false) and int(mirror.get("revision", -1)) > int(disk.get("revision", -1)):
		return mirror
	return disk


func _read_web_save_mirror() -> String:
	if not OS.has_feature("web"):
		return ""
	var script := "(() => { try { return window.localStorage.getItem('%s') || ''; } catch (_) { return ''; } })()" % save_mirror_key
	var value = JavaScriptBridge.eval(script, true)
	return str(value) if value is String else ""


func _loaded_progress_message() -> String:
	if game_state.can_start_q012():
		return "已恢复进度：花园装饰完成，请回到兔子身边参加庆祝。"
	if game_state.is_q011_complete():
		return ""
	if not game_state.is_complete():
		return "已恢复进度：木板 %d/3。" % game_state.board_count()
	if not game_state.seed_collected:
		return "已恢复进度：小桥已经修好，请过桥寻找种子。"
	if game_state.seed_collected:
		if not game_state.seed_planted:
			return "已恢复进度：种子已经找到，请到花圃种下。"
	if not game_state.is_q004_complete():
		if game_state.wood_count() < GameState.Q004_WOOD_TOTAL:
			return "已恢复进度：正在帮狐狸建小屋，木材 %d/3。" % game_state.wood_count()
		return "已恢复进度：木材已经集齐，请到小屋旁交付。"
	if not game_state.is_pond_complete():
		return "已恢复进度：狐狸已经入住，接下来整理池塘石头。"
	if not game_state.is_q005_complete():
		return "已恢复进度：池塘已经开放，乌龟的花园任务正在进行。"
	if not game_state.is_q006_complete():
		return "已恢复进度：下一步点击“开始布置”，摆好花园装饰。"
	if not game_state.is_q007_complete():
		return "已恢复进度：主线故事已完成；池塘边的贝壳是可选支线。"
	if not game_state.is_q009_complete():
		return "已恢复进度：鸟屋材料 %d/3。" % game_state.q009_material_count()
	if not game_state.is_q010_complete():
		return "已恢复进度：种子收藏 %d/3。" % game_state.q010_seed_count()
	if not game_state.is_q008_complete():
		return "已恢复进度：小路石板 %d/3。" % game_state.q008_path_placed_count()
	if game_state.q011_placed_count() > 0:
		return "已恢复进度：额外地块整理 %d/3。" % game_state.q011_placed_count()
	return "已恢复进度：主线任务已完成，可以继续自由探索。"


func _open_competition_session() -> void:
	if competition_session != null or not game_state.is_complete():
		return
	_clear_competition_transition_input()
	competition_session = CompetitionSessionScene.instantiate() as Control
	competition_session.close_requested.connect(_close_competition_session)
	add_child(competition_session)
	for control in [menu_button, task_card_button, build_button, q011_button, interact_button, zoom_out_button, zoom_in_button, zoom_reset_button]:
		if control != null:
			control.visible = false
	_show_competition_transition()


func _close_competition_session() -> void:
	if competition_session == null:
		return
	_clear_competition_transition_input()
	competition_session.queue_free()
	competition_session = null
	for control in [menu_button, task_card_button, zoom_out_button, zoom_in_button, zoom_reset_button]:
		if control != null:
			control.visible = true
	_refresh_build_controls()
	_update_interact_button()
	_show_competition_transition()
	queue_redraw()


func _clear_competition_transition_input() -> void:
	_end_virtual_joystick()
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		if InputMap.has_action(action):
			Input.action_release(action)


func _show_competition_transition() -> void:
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(1.0, 0.98, 0.91, 0.78)
	add_child(veil)
	var fade := create_tween()
	fade.tween_property(veil, "color:a", 0.0, 0.32)
	fade.tween_callback(veil.queue_free)


func _draw() -> void:
	if competition_session != null:
		return
	var font := UI_FONT
	draw_rect(Rect2(Vector2.ZERO, _camera_viewport_size()), VISUAL_PALETTE["sky"], true)
	_set_world_draw_transform()
	_draw_background()
	_draw_world(font)
	_draw_feedback_effects()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_interact_button_glow()
	_draw_hud(font)
	_draw_touch_hint(font)
	_draw_message_toast(font)
	if _is_world_drag_active():
		_set_world_draw_transform()
	if dragging_board >= 0:
		_draw_board_at(drag_position, Color("fff2ad"), true)
	elif dragging_pond_stone >= 0:
		_draw_pond_stone_at(pond_drag_position, Color("fff2ad"), true)
	elif dragging_q005_plant >= 0:
		_draw_q005_plant_at(q005_plant_drag_position, false)
	elif dragging_q006_decor >= 0:
		_draw_q006_decor_at(q006_decor_drag_position, dragging_q006_decor, true)
	elif dragging_q008_path >= 0:
		_draw_q008_path_paver_at(q008_path_drag_position, dragging_q008_path, true)
	elif dragging_q011_item >= 0:
		_draw_q011_item_at(q011_drag_position, dragging_q011_item, true)
	if _is_world_drag_active():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_feedback_effects() -> void:
	if collect_sparkle_remaining > 0.0:
		var progress := 1.0 - collect_sparkle_remaining / COLLECT_SPARKLE_DURATION
		var fade := 1.0 - progress
		var ring_color := collect_sparkle_color
		ring_color.a = fade * 0.8
		draw_arc(collect_sparkle_position, 9.0 + progress * 27.0, 0.0, TAU, 32, ring_color, 2.5)
		for sparkle_id in range(8):
			var angle := TAU * float(sparkle_id) / 8.0 + animation_time * 1.3
			var direction := Vector2(cos(angle), sin(angle))
			var radius := 10.0 + progress * 25.0
			var sparkle_center := collect_sparkle_position + direction * radius
			draw_line(sparkle_center - direction * 3.5, sparkle_center + direction * 3.5, ring_color, 2.5)
			draw_circle(sparkle_center, 2.0 + fade, ring_color)
	if task_transition_remaining > 0.0 and not task_transition_text.is_empty():
		var progress := 1.0 - task_transition_remaining / TASK_TRANSITION_DURATION
		var fade_in := clampf(progress / 0.16, 0.0, 1.0)
		var fade_out := clampf((1.0 - progress) / 0.24, 0.0, 1.0)
		var alpha := minf(fade_in, fade_out)
		var eased_progress := 1.0 - pow(1.0 - progress, 3.0)
		var ripple_color := Color(0.95, 1.0, 0.79, alpha * 0.66)
		for ring_id in range(2):
			var ring_delay := float(ring_id) * 0.16
			var ring_progress := clampf(eased_progress - ring_delay, 0.0, 1.0)
			var ring_alpha := alpha * (1.0 - ring_progress * 0.72)
			draw_arc(task_transition_position, 21.0 + ring_progress * 50.0, 0.0, TAU, 40, Color(ripple_color, ring_alpha), 2.5 - ring_progress * 0.8)
		var label_width := maxf(118.0, UI_FONT.get_string_size(task_transition_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 16).x + 28.0)
		var label_scale := 0.90 + clampf(progress / 0.18, 0.0, 1.0) * 0.10
		var label_size := Vector2(label_width, 38.0) * label_scale
		var label_rect := Rect2(task_transition_position + Vector2(-label_size.x * 0.5, -67.0 - eased_progress * 13.0), label_size)
		var label_fill := Color("faf2d2")
		var label_border := Color("d6ae62")
		_draw_soft_panel(label_rect, label_fill, label_border, 17, 0.12)
		draw_circle(label_rect.position + Vector2(15, 19), 4.0, Color(0.39, 0.69, 0.43, alpha))
		draw_string(UI_FONT, label_rect.position + Vector2(28, 24), task_transition_text, HORIZONTAL_ALIGNMENT_CENTER, label_width - 36, 16, Color(0.22, 0.35, 0.28, alpha))
	if pond_ripple_remaining > 0.0:
		var progress := 1.0 - pond_ripple_remaining / 1.0
		var ripple_alpha := 1.0 - progress
		for ring_id in range(3):
			var ring_progress := clampf(progress + float(ring_id) * 0.12, 0.0, 1.0)
			var ring_color := Color(0.89, 0.99, 0.95, ripple_alpha * 0.52)
			draw_arc(pond_ripple_position, 8.0 + ring_progress * 32.0, 0.0, TAU, 42, ring_color, 1.8)


func _draw_message_toast(font: Font) -> void:
	if not _should_show_hud_message():
		return
	var viewport_size := _camera_viewport_size()
	var font_size := 16 if viewport_size.x >= 900.0 else 15
	var max_width := maxf(viewport_size.x - 32.0, 200.0)
	var text_width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var toast_width := minf(max_width, maxf(240.0, text_width + 58.0))
	var toast_height := 48.0
	var toast_rect := Rect2(Vector2((viewport_size.x - toast_width) * 0.5, 96.0), Vector2(toast_width, toast_height))
	_draw_soft_panel(toast_rect, Color("fff8e5", 0.97), Color("d5b66e", 0.95), 18, 0.14)
	var accent := message_color
	accent.a = 1.0
	draw_circle(toast_rect.position + Vector2(20, toast_height * 0.5), 5.0, accent)
	draw_string(font, toast_rect.position + Vector2(34, 30), message, HORIZONTAL_ALIGNMENT_LEFT, toast_width - 48.0, font_size, Color("354d3d"))


func _draw_interact_button_glow() -> void:
	if interact_button == null or not interact_button.visible or not interaction_button_ready:
		return
	var button_center := interact_button.position + interact_button.size * 0.5
	var button_pulse := 0.5 + sin(animation_time * 3.2) * 0.5
	var glow_color := Color(0.58, 0.92, 0.61, 0.07 + button_pulse * 0.07)
	_draw_ellipse_custom(button_center, Vector2(interact_button.size.x * 0.54 + button_pulse * 2.0, interact_button.size.y * 0.53 + button_pulse * 2.0), glow_color)
	if celebration_remaining > 0.0:
		var celebration_progress := 1.0 - celebration_remaining / CELEBRATION_DURATION
		var celebration_glow := 0.025 + (0.5 + sin(animation_time * 2.0) * 0.5) * 0.04
		_draw_ellipse_custom(Q012_RABBIT_POSITION + Vector2(0, 8), Vector2(74, 90), Color(1.0, 0.92, 0.62, celebration_glow))
		var confetti_colors := [Color("f2c879"), Color("e96b70"), Color("67a9dc"), Color("a9df88"), Color("fff1a8"), Color("f6e2bb")]
		var confetti_alpha := clampf(celebration_remaining / 0.7, 0.0, 1.0)
		for confetti_id in range(42):
			var column := float((confetti_id * 67) % 1180) + 42.0
			var fall := fposmod(celebration_progress * 0.82 + float(confetti_id) * 0.047, 1.0)
			var sway := sin(animation_time * 2.7 + float(confetti_id) * 1.6) * (7.0 + float(confetti_id % 5) * 1.5)
			var confetti_position := Vector2(column + sway, 118.0 + fall * 520.0)
			var confetti_color: Color = confetti_colors[confetti_id % confetti_colors.size()]
			confetti_color.a = confetti_alpha * (0.76 if confetti_id % 4 == 0 else 0.90)
			var spin := animation_time * (1.4 + float(confetti_id % 4) * 0.2) + float(confetti_id) * 0.9
			var petal_size := Vector2(3.0 + float(confetti_id % 3), 6.0 + float(confetti_id % 4))
			var points := PackedVector2Array()
			for corner in [Vector2(-petal_size.x, -petal_size.y), Vector2(petal_size.x, -petal_size.y), Vector2(petal_size.x, petal_size.y), Vector2(-petal_size.x, petal_size.y)]:
				points.append(confetti_position + corner.rotated(spin))
			draw_colored_polygon(points, confetti_color)


func _draw_background() -> void:
	draw_texture_rect(ISLAND_BACKGROUND, Rect2(Vector2.ZERO, WORLD_SIZE), false)
	# A veil of warm daylight keeps the painted landscape gentle under the journal UI.
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(1.0, 0.98, 0.88, 0.035))
	_draw_floating_petals()


func _draw_floating_petals() -> void:
	var petal_colors := [Color("fff2cf"), Color("f7c5cf"), Color("d9eff1")]
	for petal_id in range(10):
		var phase := animation_time * (0.17 + float(petal_id % 3) * 0.025) + float(petal_id) * 1.73
		var x_base := float((petal_id * 139 + 72) % 1220) + 30.0
		var y := 150.0 + fposmod(animation_time * (11.0 + float(petal_id % 4) * 1.8) + float(petal_id) * 83.0, 500.0)
		var petal_position := Vector2(x_base + sin(phase) * 18.0, y + cos(phase * 0.7) * 5.0)
		var petal_size := Vector2(2.0 + float(petal_id % 2), 4.0 + float(petal_id % 3))
		var petal_color: Color = petal_colors[petal_id % petal_colors.size()]
		petal_color.a = 0.42
		var petal_points := PackedVector2Array([
			petal_position + Vector2(-petal_size.x, 0).rotated(phase),
			petal_position + Vector2(0, -petal_size.y).rotated(phase),
			petal_position + Vector2(petal_size.x, 0).rotated(phase),
			petal_position + Vector2(0, petal_size.y).rotated(phase),
		])
		draw_colored_polygon(petal_points, petal_color)


func _draw_world(font: Font) -> void:
	_draw_environment_glimmers()
	_draw_river()
	_draw_bridge()
	_draw_competition_entrance()
	_draw_rabbit_area(font)
	_draw_region_area(font)
	_draw_seed_area(font)
	_draw_pond_area(font)
	var player_drawn := false
	if _player_is_behind_cottage():
		_draw_player()
		player_drawn = true
	_draw_q004_area(font)
	_draw_q005_area(font)
	_draw_q006_area(font)
	if celebration_remaining <= 0.0:
		_draw_q008_area()
		_draw_q007_area()
	if not player_drawn and _player_is_behind_birdhouse():
		_draw_player()
		player_drawn = true
	if celebration_remaining <= 0.0:
		_draw_q009_area()
		_draw_q010_area()
		_draw_q011_area()
	_draw_boards(font)
	if not player_drawn:
		_draw_player()


func _draw_competition_entrance() -> void:
	var anchor := COMPETITION_GATE_POSITION
	draw_texture_rect(COMPETITION_GATE_ART, Rect2(anchor + Vector2(-90, -112), Vector2(180, 120)), false)
	var gate_label := "竞技岛" if game_state.is_complete() else "修桥开放"
	draw_string(UI_FONT, anchor + Vector2(-29, -61), gate_label, HORIZONTAL_ALIGNMENT_CENTER, 58.0, 11, Color("543a27"))
	if player_position.distance_to(anchor) <= COMPETITION_GATE_RADIUS:
		_draw_ellipse_custom(anchor + Vector2(0, 18), Vector2(61, 18), Color(1.0, 0.91, 0.56, 0.15 + 0.06 * sin(animation_time * 3.0)))
		draw_arc(anchor + Vector2(0, 5), 58.0 + sin(animation_time * 3.0) * 3.0, 0.0, TAU, 36, Color("fff0ac", 0.82), 2.2)


func _player_is_behind_cottage() -> bool:
	if not game_state.seed_planted:
		return false
	var foot := player_position + PLAYER_FOOT_OFFSET
	return foot.y < HOUSE_POSITION.y + 52.0 and foot.x >= HOUSE_POSITION.x - 84.0 and foot.x <= HOUSE_POSITION.x + 84.0


func _player_is_behind_birdhouse() -> bool:
	var birdhouse_visible: bool = game_state.is_q009_complete() or int(game_state.q009_material_count()) == GameState.Q009_MATERIAL_TOTAL
	if not birdhouse_visible:
		return false
	var foot := player_position + PLAYER_FOOT_OFFSET
	return foot.y < Q009_BIRDHOUSE_POSITION.y + 40.0 and foot.x >= Q009_BIRDHOUSE_POSITION.x - 42.0 and foot.x <= Q009_BIRDHOUSE_POSITION.x + 42.0


func _draw_environment_glimmers() -> void:
	for glimmer_id in range(6):
		var phase := animation_time * 0.82 + float(glimmer_id) * 1.91
		var position := Vector2(180.0 + float((glimmer_id * 173) % 900), 204.0 + float((glimmer_id * 97) % 380))
		var alpha := 0.20 + (sin(phase) + 1.0) * 0.12
		var glimmer_color := Color(1.0, 0.96, 0.76, alpha)
		draw_circle(position + Vector2(sin(phase) * 4.0, cos(phase) * 3.0), 1.6 + (sin(phase) + 1.0) * 0.7, glimmer_color)


func _draw_islands() -> void:
	var left_island := PackedVector2Array([
		Vector2(64, 148), Vector2(94, 126), Vector2(170, 118), Vector2(286, 126),
		Vector2(430, 114), Vector2(570, 126), Vector2(680, 154), Vector2(716, 220),
		Vector2(712, 570), Vector2(670, 626), Vector2(528, 642), Vector2(380, 632),
		Vector2(210, 646), Vector2(100, 616), Vector2(62, 548),
	])
	var right_island := PackedVector2Array([
		Vector2(904, 150), Vector2(940, 126), Vector2(1024, 118), Vector2(1138, 126),
		Vector2(1208, 156), Vector2(1222, 220), Vector2(1218, 570), Vector2(1182, 624),
		Vector2(1070, 640), Vector2(958, 632), Vector2(908, 580),
	])
	_draw_island_shape(left_island, VISUAL_PALETTE["island_grass"])
	_draw_island_shape(right_island, VISUAL_PALETTE["island_grass"])
	_draw_grass_details()
	_draw_ground_texture()
	_draw_locked_area_preview()
	_draw_ground_flowers()


func _draw_island_shape(points: PackedVector2Array, fill: Color) -> void:
	var smooth_points := _smooth_closed_polygon(points, 6)
	var island_center := Vector2.ZERO
	for point in points:
		island_center += point
	island_center /= float(points.size())
	var shadow := PackedVector2Array()
	var shore := PackedVector2Array()
	var meadow := PackedVector2Array()
	for point in smooth_points:
		shadow.append(point + Vector2(0, 9))
		shore.append(point.lerp(island_center, 0.018))
		meadow.append(point.lerp(island_center, 0.042))
	draw_colored_polygon(shadow, VISUAL_PALETTE["island_shadow"])
	draw_colored_polygon(smooth_points, Color("d8bd81"))
	draw_colored_polygon(shore, Color("f0d7a1"))
	draw_colored_polygon(meadow, fill)
	var edge := meadow.duplicate()
	edge.append(meadow[0])
	draw_polyline(edge, Color("aed785"), 3.0, true)
	var inner_glint := PackedVector2Array()
	for point in meadow:
		inner_glint.append(point + Vector2(0, 3))
	inner_glint.append(inner_glint[0])
	draw_polyline(inner_glint, Color(0.95, 0.94, 0.70, 0.38), 1.4, true)


func _smooth_closed_polygon(points: PackedVector2Array, steps_per_edge := 5) -> PackedVector2Array:
	var smoothed := PackedVector2Array()
	for index in range(points.size()):
		var p0: Vector2 = points[posmod(index - 1, points.size())]
		var p1: Vector2 = points[index]
		var p2: Vector2 = points[(index + 1) % points.size()]
		var p3: Vector2 = points[(index + 2) % points.size()]
		for step in range(steps_per_edge):
			var t := float(step) / float(steps_per_edge)
			var t2 := t * t
			var t3 := t2 * t
			var sample := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			smoothed.append(sample)
	return smoothed


func _draw_grass_details() -> void:
	var grass_positions := [Vector2(126, 194), Vector2(176, 580), Vector2(652, 196), Vector2(1018, 556), Vector2(1160, 510), Vector2(300, 146), Vector2(1144, 150), Vector2(690, 590)]
	for grass_id in range(grass_positions.size()):
		var position: Vector2 = grass_positions[grass_id]
		var sway := sin(animation_time * 1.7 + float(grass_id) * 1.4) * 2.0
		draw_line(position + Vector2(-2, 2), position + Vector2(5 + sway, -10), Color("c5df91"), 2.3)
		draw_line(position + Vector2(4, 2), position + Vector2(13 + sway, -7), Color("c5df91"), 2.3)
		draw_line(position + Vector2(7, 1), position + Vector2(8 + sway, -5), Color("d3e8a2"), 1.6)


func _draw_ground_texture() -> void:
	var grass_clusters := [
		Vector2(210, 205), Vector2(634, 214), Vector2(174, 558), Vector2(664, 578),
		Vector2(568, 300), Vector2(954, 231), Vector2(1172, 252), Vector2(1150, 575),
	]
	for cluster_id in range(grass_clusters.size()):
		_draw_grass_cluster(grass_clusters[cluster_id], 0.72 + float(cluster_id % 3) * 0.12, cluster_id)
	var footpath := [
		Vector2(318, 526), Vector2(354, 514), Vector2(390, 500), Vector2(428, 484),
		Vector2(466, 470), Vector2(504, 453), Vector2(542, 437), Vector2(580, 420),
		Vector2(618, 404), Vector2(655, 391), Vector2(688, 380),
	]
	for stone_id in range(footpath.size()):
		var stone_position: Vector2 = footpath[stone_id]
		var variation := sin(float(stone_id) * 2.1) * 2.0
		_draw_ellipse_custom(stone_position + Vector2(0, 2), Vector2(10 + float(stone_id % 3), 5), Color(0.39, 0.35, 0.25, 0.12))
		_draw_ellipse_custom(stone_position + Vector2(0, variation), Vector2(8 + float(stone_id % 3), 4), Color(0.83, 0.75, 0.57, 0.48))
		draw_line(stone_position + Vector2(-4, -1), stone_position + Vector2(3, -2), Color(0.98, 0.92, 0.75, 0.40), 1.2, true)


func _draw_grass_cluster(center: Vector2, scale: float, phase: int) -> void:
	var ground := center + Vector2(0, 4)
	_draw_ellipse_custom(ground, Vector2(12.0 * scale, 3.5 * scale), Color(0.20, 0.40, 0.25, 0.12))
	var leaf_colors := [Color("65a768"), Color("79b875"), Color("9ac477"), Color("6ca56a")]
	for leaf_id in range(5):
		var angle := -PI * 0.86 + float(leaf_id) * PI * 0.22 + sin(animation_time * 1.1 + float(phase + leaf_id)) * 0.025
		var direction := Vector2(cos(angle), sin(angle))
		var perpendicular := direction.orthogonal()
		var base := center + Vector2(float(leaf_id - 2) * 1.2, 3.0) * scale
		var tip := base + direction * (11.0 + float((leaf_id + phase) % 3) * 2.0) * scale
		var width := (2.4 + float(leaf_id % 2) * 0.5) * scale
		var blade := PackedVector2Array([
			base - perpendicular * width,
			base + direction * 4.0 * scale,
			tip,
			base + direction * 4.0 * scale + perpendicular * width,
		])
		draw_colored_polygon(blade, leaf_colors[(leaf_id + phase) % leaf_colors.size()])
		draw_line(base, tip, Color(0.83, 0.92, 0.66, 0.40), 0.9, true)


func _draw_locked_area_preview() -> void:
	# The painted island art already previews the far garden naturally. Avoid ghost UI outlines.
	return


func _draw_ground_flowers() -> void:
	var flower_positions := [Vector2(112, 264), Vector2(108, 438), Vector2(670, 264), Vector2(666, 502)]
	if game_state.area_unlocked:
		flower_positions.append(Vector2(1182, 205))
		flower_positions.append(Vector2(1182, 584))
	if game_state.bridge_repaired:
		# Small blossoms appear on the banks after the crossing is restored.
		flower_positions.append(Vector2(704, 326))
		flower_positions.append(Vector2(934, 425))
	var flower_colors := [Color("f2a08e"), Color("fff0bd"), Color("c4e8ee"), Color("f2c879")]
	for cluster_id in range(flower_positions.size()):
		var cluster_position: Vector2 = flower_positions[cluster_id]
		var flower_color: Color = flower_colors[cluster_id % flower_colors.size()]
		_draw_ellipse_custom(cluster_position + Vector2(0, 8), Vector2(18, 5), Color(0.19, 0.29, 0.24, 0.10))
		for flower_id in range(3):
			var flower_offset := Vector2(float(flower_id - 1) * 10.0, -4.0 if flower_id != 1 else -12.0)
			var bob := sin(animation_time * 1.35 + float(cluster_id) * 0.8 + float(flower_id)) * 1.0
			var flower_center := cluster_position + flower_offset + Vector2(0, bob)
			draw_line(cluster_position + Vector2(0, 8), flower_center + Vector2(0, 3), Color("5d9e59"), 2.0)
			draw_circle(flower_center + Vector2(-3, 0), 3.0, flower_color)
			draw_circle(flower_center + Vector2(3, 0), 3.0, flower_color)
			draw_circle(flower_center + Vector2(0, -3), 3.0, flower_color)
			draw_circle(flower_center, 2.0, Color("ffe59a"))
		if cluster_id % 2 == 0:
			draw_circle(cluster_position + Vector2(-6, 3), 3.0, Color("8fcf78"))
			draw_circle(cluster_position + Vector2(6, 2), 3.0, Color("9bdc7f"))


func _draw_river() -> void:
	# The environment illustration contains the water. Animated caustics give it a quiet loop.
	for glint_id in range(5):
		var glint_phase := animation_time * 1.55 + float(glint_id) * 1.31
		var glint_x := 728.0 + fposmod(animation_time * 9.0 + float(glint_id) * 31.0, 164.0)
		var glint_y := 188.0 + float(glint_id) * 82.0 + sin(glint_phase) * 4.0
		var glint_color := Color(0.91, 0.99, 0.93, 0.32 + (sin(glint_phase) + 1.0) * 0.10)
		draw_line(Vector2(glint_x, glint_y), Vector2(glint_x + 9.0, glint_y - 1.0), glint_color, 1.7, true)


func _main_story_progress() -> int:
	if not game_state.is_complete():
		return 0
	if not game_state.seed_collected:
		return 1
	if not game_state.seed_planted:
		return 2
	if not game_state.is_q004_complete():
		return 3
	if not game_state.is_pond_complete():
		return 4
	if not game_state.is_q005_complete():
		return 5
	if not game_state.is_q006_complete():
		return 6
	return 7 if game_state.is_q012_complete() else 6


func _draw_bridge() -> void:
	var bridge_texture: Texture2D = BRIDGE_ART if game_state.bridge_repaired else SceneArt.DAMAGED_WOODLAND_BRIDGE
	draw_set_transform(_world_to_screen(BRIDGE_CENTER), BRIDGE_ROTATION, Vector2.ONE * _camera_zoom_scale())
	draw_texture_rect(bridge_texture, Rect2(-BRIDGE_DRAW_SIZE * 0.5, BRIDGE_DRAW_SIZE), false)
	_restore_world_draw_transform()

	if not game_state.bridge_repaired:
		if game_state.board_count() > game_state.placed_count() and player_position.distance_to(BRIDGE_CENTER) <= 190.0:
			_draw_world_target_glimmer(BRIDGE_CENTER + Vector2(0, -58), 0.72, Color("ffe7a1"))
		for slot_id in range(BRIDGE_SLOTS.size()):
			var slot: Rect2 = BRIDGE_SLOTS[slot_id]
			if slot_id < game_state.placed_count():
				_draw_bridge_repair_plank(slot.get_center())
		if dragging_board >= 0:
			var target_id := _drag_target_slot_at(drag_position)
			if target_id >= 0:
				_draw_ellipse_custom(Vector2(831, 366), Vector2(50, 14), Color(1.0, 0.83, 0.44, 0.18))
				_draw_ellipse_custom(Vector2(831, 366), Vector2(35, 8), Color(1.0, 0.94, 0.70, 0.14))
		# During a drag, the bridge deck itself provides the target feedback.
		# The repaired sections remain visible as real planks, so a text label is
		# not needed to explain progress.
	elif bridge_repair_remaining > 0.0:
		var repair_progress := 1.0 - bridge_repair_remaining / BRIDGE_REPAIR_DURATION
		var shimmer_x := lerpf(770.0, 870.0, repair_progress)
		var shimmer_alpha := 1.0 - repair_progress
		_draw_ellipse_custom(Vector2(shimmer_x, 377), Vector2(18, 34), Color(1.0, 0.91, 0.57, shimmer_alpha * 0.5))
		draw_line(Vector2(shimmer_x, 345), Vector2(shimmer_x, 408), Color(1.0, 0.98, 0.78, shimmer_alpha), 4.0)


func _draw_bridge_repair_plank(position: Vector2) -> void:
	draw_set_transform(_world_to_screen(position), BRIDGE_ROTATION, Vector2.ONE * _camera_zoom_scale())
	draw_texture_rect(SceneArt.BRIDGE_REPAIR_PLANK, Rect2(-SceneArt.BRIDGE_REPAIR_PLANK_SIZE * 0.5, SceneArt.BRIDGE_REPAIR_PLANK_SIZE), false)
	_restore_world_draw_transform()


func _draw_rabbit_area(font: Font) -> void:
	if not _should_show_rabbit_area():
		return
	if _should_show_rabbit_dialog():
		var bubble_fill := Color("fff7dc")
		var dialog_rect := _rabbit_dialog_rect()
		_draw_soft_panel(dialog_rect, bubble_fill, Color("d7a85b"), 16, 0.10)
		var pointer_x := _rabbit_position().x
		if dialog_rect.end.x < pointer_x - 10.0:
			var pointer_y := clampf(_rabbit_position().y, dialog_rect.position.y + 15.0, dialog_rect.end.y - 15.0)
			draw_colored_polygon(PackedVector2Array([Vector2(dialog_rect.end.x, pointer_y - 8), Vector2(dialog_rect.end.x, pointer_y + 8), Vector2(dialog_rect.end.x + 15, pointer_y)]), bubble_fill)
		elif dialog_rect.position.y > _rabbit_position().y:
			draw_colored_polygon(PackedVector2Array([Vector2(pointer_x - 10, dialog_rect.position.y), Vector2(pointer_x + 8, dialog_rect.position.y), Vector2(pointer_x, dialog_rect.position.y - 15)]), bubble_fill)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(pointer_x - 10, dialog_rect.end.y), Vector2(pointer_x + 8, dialog_rect.end.y), Vector2(pointer_x, dialog_rect.end.y + 19)]), bubble_fill)
		draw_circle(dialog_rect.position + Vector2(22, 27), 11.0, Color("e8bd62"))
		draw_string(font, dialog_rect.position + Vector2(42, 34), _rabbit_feedback_text(), HORIZONTAL_ALIGNMENT_LEFT, 300, 15, VISUAL_PALETTE["ink"])
		var guide := _guidance_details()
		_draw_guide_icon(guide["source"], Rect2(dialog_rect.position + Vector2(80, 45), Vector2(52, 32)))
		_draw_guide_icon(guide["destination"], Rect2(dialog_rect.position + Vector2(210, 41), Vector2(60, 38)))
		draw_line(dialog_rect.position + Vector2(156, 62), dialog_rect.position + Vector2(184, 62), Color("b79550"), 2.0, true)
		draw_line(dialog_rect.position + Vector2(178, 56), dialog_rect.position + Vector2(184, 62), Color("b79550"), 2.0, true)
		draw_line(dialog_rect.position + Vector2(178, 68), dialog_rect.position + Vector2(184, 62), Color("b79550"), 2.0, true)
		# The bubble remains open until the child closes it from the lower-right action.
		draw_line(dialog_rect.position + Vector2(338, 14), dialog_rect.position + Vector2(348, 24), Color("947647"), 2.0, true)
		draw_line(dialog_rect.position + Vector2(348, 14), dialog_rect.position + Vector2(338, 24), Color("947647"), 2.0, true)
	_draw_rabbit(_rabbit_position())
	if not _should_show_rabbit_dialog() and (player_position.distance_to(_rabbit_position()) <= COLLECTION_RADIUS or rabbit_intro_remaining > 0.0):
		var bubble := _rabbit_position() + Vector2(34, -56)
		_draw_ellipse_custom(bubble, Vector2(13, 9), Color("fff7df", 0.92))
		for dot in [-5.0, 0.0, 5.0]:
			draw_circle(bubble + Vector2(dot, 0), 1.2, Color("876f50"))


func _should_show_rabbit_dialog() -> bool:
	return rabbit_dialog_open


func _should_show_rabbit_area() -> bool:
	return game_state != null


func _rabbit_position() -> Vector2:
	if not game_state.is_complete() or game_state.can_start_q012() or celebration_remaining > 0.0:
		return Q012_RABBIT_POSITION
	return RABBIT_HOME_POSITION


func _rabbit_dialog_rect() -> Rect2:
	var rect := Rect2(_rabbit_position() + Vector2(-160, -132), Vector2(360, 84))
	var screen_position := _world_to_screen(rect.position)
	var screen_width := rect.size.x * _camera_zoom_scale()
	screen_position.x = clampf(screen_position.x, 12.0, maxf(12.0, _camera_viewport_size().x - screen_width - 12.0))
	screen_position.y = maxf(screen_position.y, 220.0 if task_details_open else 96.0)
	var rabbit_screen := _world_to_screen(_rabbit_position())
	var rabbit_top := rabbit_screen.y - 43.0 * _camera_zoom_scale()
	if screen_position.y + rect.size.y * _camera_zoom_scale() > rabbit_top:
		var left_position := rabbit_screen.x - screen_width - 65.0 * _camera_zoom_scale()
		if left_position >= 12.0:
			screen_position.x = left_position
		else:
			screen_position.y = maxf(screen_position.y, rabbit_screen.y + 56.0 * _camera_zoom_scale())
	rect.position = _screen_to_world(screen_position)
	return rect


func _draw_region_area(font: Font) -> void:
	# The locked island is explained in the expandable task card. Bridge repair
	# already raises a one-shot success message, so no permanent sign is needed.
	return


func _should_show_region_access_card() -> bool:
	return not game_state.area_unlocked


func _draw_seed_area(font: Font) -> void:
	if not game_state.is_complete() or game_state.is_pond_complete():
		return
	_draw_garden_soil(game_state.seed_planted)
	if game_state.seed_planted:
		if not _draw_optional_plant_sway("plant_seedling", FLOWERBED_POSITION + Vector2(0, 18), 0.7, 0.018):
			var seedling_sway := sin(animation_time * 1.45 + 0.7) * 2.2
			var stem_base := FLOWERBED_POSITION + Vector2(0, 18)
			var stem_joint := FLOWERBED_POSITION + Vector2(seedling_sway * 0.35, 2)
			var stem_top := FLOWERBED_POSITION + Vector2(seedling_sway, -14)
			draw_line(stem_base, stem_joint, Color("4f9e55"), 5.0)
			draw_line(stem_joint, stem_top, Color("4f9e55"), 5.0)
			draw_circle(stem_top + Vector2(-10, 0), 9.0, Color("78c977"))
			draw_circle(stem_top + Vector2(10, 0), 9.0, Color("9be087"))
	if not game_state.seed_collected:
		_draw_ellipse_custom(SEED_POSITION + Vector2(0, 14), Vector2(20, 5), Color(0.19, 0.13, 0.10, 0.18))
		SceneArt.draw_grounded(self, SceneArt.SEED_POUCH, SEED_POSITION + Vector2(0, 15), Vector2(46, 30))
		if IslandGuidance.stage(game_state, build_mode, q011_mode) == "q002_seed" or player_position.distance_to(SEED_POSITION) <= COLLECTION_RADIUS:
			_draw_world_target_glimmer(SEED_POSITION + Vector2(0, -18), 0.88, Color("ffe7a1"))


func _can_show_planting_hint() -> bool:
	return game_state != null and game_state.can_plant_seed() and player_position.distance_to(FLOWERBED_POSITION) <= FLOWERBED_INTERACTION_RADIUS


func _draw_pond_area(font: Font) -> void:
	if not _can_show_pond_area():
		return
	SceneArt.draw_centered(self, SceneArt.NATURAL_POND, POND_RECT.get_center(), SceneArt.POND_SIZE)
	_draw_pond_water_motion()
	if dragging_pond_stone >= 0:
		var placement_glow := PackedVector2Array(POND_PLACEMENT_POLYGON)
		placement_glow.append(placement_glow[0])
		draw_colored_polygon(PackedVector2Array(POND_PLACEMENT_POLYGON), Color(0.70, 0.96, 0.93, 0.085))
		draw_polyline(placement_glow, Color(0.71, 0.96, 0.92, 0.44), 1.5, true)
	for line_id in range(2):
		var y: float = POND_RECT.get_center().y + (float(line_id) - 0.5) * 48.0
		var wave_phase := animation_time * 0.9 + float(line_id) * 1.2
		var wave := PackedVector2Array([
			Vector2(POND_RECT.position.x + 48, y + sin(wave_phase) * 1.2),
			Vector2(POND_RECT.get_center().x, y + sin(wave_phase + 1.1) * 2.0),
			Vector2(POND_RECT.end.x - 48, y + sin(wave_phase + 2.2) * 1.2),
		])
		draw_polyline(wave, Color("e2fff5", 0.30), 1.4, true)
	if game_state.is_q012_complete() and game_state.fishing_phase > 0:
		var bobber_position := POND_RECT.get_center() + Vector2(20.0, sin(animation_time * 5.0) * 3.0)
		var bobber_color := Color("f6d16f") if game_state.fishing_phase == 1 else Color("fff1a8")
		_draw_ellipse_custom(bobber_position + Vector2(0, 4), Vector2(10, 4), Color(0.12, 0.28, 0.27, 0.22))
		draw_line(bobber_position + Vector2(0, -7), bobber_position + Vector2(0, -15), Color("fff7df", 0.86), 1.8, true)
		draw_circle(bobber_position, 5.0, bobber_color)
		draw_arc(bobber_position, 8.0, 0.0, TAU, 24, Color(bobber_color, 0.72), 1.5)
	for slot_id in range(GameState.POND_STONE_TOTAL):
		var stone_id: int = game_state.pond_stone_install_order[slot_id]
		if stone_id >= 0:
			_draw_pond_stone_at(POND_INSTALL_POSITIONS[slot_id], Color("8d9a9c"), false)
	for stone_id in range(GameState.POND_STONE_TOTAL):
		if not game_state.pond_stones_placed[stone_id]:
			_draw_pond_stone_at(POND_STONE_POSITIONS[stone_id], Color("8d9a9c"), false)
			if IslandGuidance.stage(game_state, build_mode, q011_mode) == "q003_pond" and stone_id == _guide_first_index(game_state.pond_stones_placed):
				_draw_world_target_glimmer(POND_STONE_POSITIONS[stone_id] + Vector2(0, -17), 0.74, Color("d8fbf5"))
	if dragging_pond_stone >= 0:
		if _pond_drag_target_at(pond_drag_position) >= 0:
			var pulse := 0.5 + sin(animation_time * 5.0) * 0.5
			draw_circle(pond_drag_position, 13.0 + pulse * 4.0, Color(0.70, 0.96, 0.93, 0.17))
			draw_arc(pond_drag_position, 16.0 + pulse * 4.0, 0.0, TAU, 28, Color(0.87, 1.0, 0.96, 0.82), 2.2)


func _draw_pond_water_motion() -> void:
	# Two quiet, offset ripple loops add motion to the existing painted water.
	# They stay inside the pond and do not participate in placement or collision.
	for ripple_id in range(POND_RIPPLE_OFFSETS.size()):
		var phase := fposmod(animation_time * 0.20 + float(ripple_id) * 0.47, 1.0)
		var radius := 5.0 + phase * 12.0
		var alpha := (1.0 - phase) * (0.14 if game_state.is_pond_complete() else 0.10)
		draw_arc(POND_RECT.get_center() + POND_RIPPLE_OFFSETS[ripple_id], radius, 0.0, TAU, 28, Color(0.88, 1.0, 0.94, alpha), 1.15, true)


func _draw_optional_plant_sway(
	key: String, world_ground: Vector2, phase: float, angle_strength: float, scale_factor := 1.0
) -> bool:
	# Rotate the existing sprite around its registered ground anchor. The planted
	# point remains fixed and world collision geometry is untouched.
	var angle := sin(animation_time * 0.82 + phase) * angle_strength
	draw_set_transform(_world_to_screen(world_ground), angle, Vector2.ONE * _camera_zoom_scale())
	var drawn := SceneArt.draw_optional(self, key, Vector2.ZERO, Color.WHITE, scale_factor)
	_restore_world_draw_transform()
	return drawn


func _draw_q004_area(font: Font) -> void:
	if not game_state.seed_planted:
		return
	_draw_fox_cottage()
	if game_state.is_q004_complete():
		if _fox_should_greet_player():
			_draw_fox(HOUSE_POSITION + Vector2(0, 6))
		else:
			_draw_fox_home_lights()
	else:
		for index in range(3):
			var wood_rect := Rect2(HOUSE_POSITION + Vector2(-32 + index * 24, 47), Vector2(20, 13))
			draw_texture_rect(PLANK_ART, wood_rect, false, Color(1.0, 1.0, 1.0, 0.95 if index < game_state.delivered_wood_count() else 0.20))
		if _house_delivery_available():
			_draw_guide_icon(CRATE_ART, Rect2(HOUSE_POSITION + Vector2(28, 12), Vector2(26, 24)))

	if game_state.is_q004_complete():
		return
	for wood_id in range(GameState.Q004_WOOD_TOTAL):
		if game_state.wood_collected[wood_id]:
			continue
		_draw_wood_at(WOOD_POSITIONS[wood_id])
		if IslandGuidance.stage(game_state, build_mode, q011_mode) == "q004_collect" and wood_id == _guide_first_index(game_state.wood_collected):
			_draw_world_target_glimmer(WOOD_POSITIONS[wood_id] + Vector2(0, -30), 0.72, Color("ffe7a1"))
		elif player_position.distance_to(WOOD_POSITIONS[wood_id]) <= COLLECTION_RADIUS:
			_draw_world_target_glimmer(WOOD_POSITIONS[wood_id] + Vector2(0, -30), 0.54, Color("fff0c2"))


func _draw_fox_cottage() -> void:
	var complete: bool = game_state.is_q004_complete()
	var ground_anchor := HOUSE_POSITION + Vector2(0, 52)
	var shadow_alpha := 0.18 + sin(animation_time * 1.1) * 0.015
	_draw_ellipse_custom(ground_anchor + Vector2(2, 5), Vector2(66, 10), Color(0.16, 0.20, 0.12, shadow_alpha))
	var cottage_texture: Texture2D = SceneArt.FOX_COTTAGE_COMPLETE if complete else SceneArt.FOX_COTTAGE_CONSTRUCTION
	SceneArt.draw_grounded(self, cottage_texture, ground_anchor, SceneArt.FOX_COTTAGE_SIZE)


func _fox_should_greet_player() -> bool:
	# The fox greets the player when moving in, when they visit the cottage, and
	# during the ending. Otherwise the warm windows show that the fox is home.
	return game_state.is_q004_complete() and (
		fox_welcome_remaining > 0.0
		or player_position.distance_to(HOUSE_POSITION) <= 142.0
		or (game_state.is_q012_complete() and celebration_remaining > 0.0)
	)


func _draw_fox_home_lights() -> void:
	var glow := 0.055 + (0.5 + sin(animation_time * 0.55) * 0.5) * 0.045
	for window_center in [Vector2(529, 486), Vector2(590, 477)]:
		_draw_ellipse_custom(window_center, Vector2(8.0, 11.0), Color(1.0, 0.75, 0.36, glow))


func _draw_q005_area(font: Font) -> void:
	if not game_state.is_q004_complete() or not game_state.is_pond_complete():
		return
	_draw_garden_soil(game_state.q005_watered)
	if not game_state.q005_watered:
		var dry_pulse := 0.5 + sin(animation_time * 2.0) * 0.5
		_draw_ellipse_custom(Vector2(1006, 480), Vector2(15 + dry_pulse * 2.0, 38), Color(0.96, 0.78, 0.48, 0.09))
	for plant_id in range(GameState.Q005_PLANT_TOTAL):
		var plant_position: Vector2 = Q005_PLANT_POSITIONS[plant_id]
		var plant_scale := 1.0
		if game_state.q005_watered and not game_state.q005_plants_collected[plant_id] and q005_growth_remaining > 0.0:
			var growth_progress := clampf(1.0 - q005_growth_remaining / Q005_GROWTH_DURATION, 0.0, 1.0)
			var eased_growth := growth_progress * growth_progress * (3.0 - 2.0 * growth_progress)
			plant_scale = lerpf(0.35, 1.0, eased_growth)
		var harvested: bool = game_state.q005_plants_collected[plant_id]
		var wilted: bool = not game_state.q005_watered and not harvested
		if game_state.can_use_free_life():
			var free_phase: int = game_state.free_plant_phase[plant_id]
			harvested = free_phase == 0
			wilted = free_phase == 1
			if free_phase == 2:
				plant_scale = lerpf(0.35, 1.0, 1.0 - free_plant_growth_remaining[plant_id] / FREE_PLANT_GROWTH_DURATION)
			else:
				plant_scale = 1.0
		_draw_ellipse_custom(Q005_PLANT_POSITIONS[plant_id] + Vector2(0, 14), Vector2(21, 6), Color(0.20, 0.39, 0.19, 0.18))
		_draw_q005_plant_at(plant_position, harvested, game_state.is_q010_complete(), wilted, plant_scale)
		if game_state.q005_watered and not harvested and IslandGuidance.stage(game_state, build_mode, q011_mode) == "q005_harvest" and plant_id == _guide_first_index(game_state.q005_plants_collected):
			_draw_world_target_glimmer(plant_position + Vector2(0, -20), 0.82, Color("fff0ba"))

	if not game_state.is_q005_complete():
		var watering_anchor := Q005_WATERING_POINT_POSITION + Vector2(-4, 8)
		var watering_progress := 1.0 - watering_animation_remaining / Q005_WATERING_ANIMATION_DURATION
		var watering_tilt := sin(clampf(watering_progress, 0.0, 1.0) * PI) * 0.48 if watering_animation_remaining > 0.0 else 0.0
		_draw_watering_can(watering_anchor, watering_tilt)
		if not game_state.q005_watered and IslandGuidance.stage(game_state, build_mode, q011_mode) == "q005_water":
			_draw_world_target_glimmer(watering_anchor + Vector2(0, -29), 0.96, Color("bdebef"))
		if player_position.distance_to(Q005_WATERING_POINT_POSITION) <= Q005_WATERING_RADIUS and not game_state.q005_watered:
			var pulse := 0.5 + sin(animation_time * 3.6) * 0.5
			draw_arc(Q005_GARDEN_RECT.position + Vector2(9, 39), 19.0 + pulse * 3.0, -1.05, 1.05, 28, Color(0.90, 0.98, 0.72, 0.60), 2.0)
	if watering_animation_remaining > 0.0:
		var water_progress := 1.0 - watering_animation_remaining / Q005_WATERING_ANIMATION_DURATION
		for drop_id in range(4):
			var fall := clampf(water_progress * 1.35 - float(drop_id) * 0.16, 0.0, 1.0)
			if fall <= 0.0 or fall >= 1.0:
				continue
			var drop_position := Q005_WATERING_POINT_POSITION + Vector2(24.0 + float(drop_id) * 6.0, -16.0 + fall * 33.0)
			draw_circle(drop_position, 2.2, Color(0.58, 0.87, 0.91, 0.82))
			draw_circle(drop_position + Vector2(-0.6, -0.8), 0.8, Color(0.93, 1.0, 0.96, 0.90))
	_draw_turtle(turtle_position)
	if game_state.q005_plant_count() == GameState.Q005_PLANT_TOTAL and not game_state.q005_harvest_delivered:
		var bubble_center := turtle_position + Vector2(0, -60)
		var bubble_scale := 0.94 + sin(animation_time * 2.6) * 0.04
		_draw_ellipse_custom(bubble_center, Vector2(22, 15) * bubble_scale, Color(1.0, 0.97, 0.83, 0.84))
		_draw_flower_symbol(bubble_center, Color("e77a84"))


func _draw_garden_soil(watered: bool) -> void:
	var soil_tint := Color("edf2df") if watered else Color.WHITE
	SceneArt.draw_centered(self, SceneArt.GARDEN_SOIL_BED, Q005_GARDEN_RECT.get_center(), SceneArt.GARDEN_SOIL_SIZE, soil_tint)
	if watered:
		_draw_ellipse_custom(Vector2(1074, 479), Vector2(75, 19), Color(0.58, 0.88, 0.85, 0.075))


func _draw_watering_can(ground_anchor: Vector2, tilt: float) -> void:
	var zoom_scale := _camera_zoom_scale() * 0.40
	draw_set_transform(_world_to_screen(ground_anchor), tilt, Vector2.ONE * zoom_scale)
	draw_texture_rect(SceneArt.WATERING_CAN, Rect2(Vector2(-64, -116), Vector2(128, 128)), false)
	_restore_world_draw_transform()


func _draw_flower_symbol(center: Vector2, color: Color) -> void:
	for petal in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 5)]:
		draw_circle(center + petal, 3.0, color)
	draw_circle(center, 2.4, Color("ffe8a4"))
	draw_line(center + Vector2(0, 5), center + Vector2(1, 12), Color("6d9f58"), 1.6, true)


func _draw_q006_area(font: Font) -> void:
	if not _can_use_q006_build_mode():
		return
	var placed_count: int = game_state.q006_placed_count()
	if not build_mode and placed_count == 0:
		return
	if build_mode:
		# Keep the map painterly while hinting that placement is free across
		# both islands, rather than limited to the nearby sample glows.
		for world_x in range(120, 1180, 92):
			for world_y in range(190, 590, 86):
				var hint_position := Vector2(float(world_x), float(world_y))
				if _q006_decor_drop_is_valid(1, hint_position):
					var twinkle := 0.5 + sin(animation_time * 1.6 + float(world_x + world_y) * 0.018) * 0.5
					_draw_ellipse_custom(hint_position, Vector2(15, 5), Color(0.97, 0.84, 0.52, 0.045 + twinkle * 0.04))
		for decor_id in range(GameState.Q006_DECOR_TOTAL):
			var selected := dragging_q006_decor < 0 or dragging_q006_decor == decor_id
			var suggestion_color: Color = [Color("8cad65"), Color("d69a67"), Color("e4bf6e")][decor_id]
			for suggestion_index in range(Q006_DECOR_SUGGESTIONS[decor_id].size()):
				if dragging_q006_decor < 0 and suggestion_index > 0:
					continue
				var suggestion: Vector2 = Q006_DECOR_SUGGESTIONS[decor_id][suggestion_index]
				if not _q006_decor_drop_is_valid(decor_id, suggestion):
					continue
				var alpha := 0.25 if selected and dragging_q006_decor >= 0 else 0.14
				_draw_ellipse_custom(suggestion + Vector2(0, 6), Vector2(36, 12), Color(suggestion_color, alpha * 0.62))
				_draw_ellipse_custom(suggestion + Vector2(0, 3), Vector2(19, 6), Color(suggestion_color, alpha))
	for decor_id in range(GameState.Q006_DECOR_TOTAL):
		if not game_state.q006_decor_placed[decor_id] or dragging_q006_decor == decor_id:
			continue
		_draw_q006_decor_at(game_state.q006_decor_positions[decor_id], decor_id, false)
	if dragging_q006_decor >= 0:
		var valid_drop := _q006_decor_drop_is_valid(dragging_q006_decor, q006_decor_drag_position)
		var target_color := Color("e8c36b") if valid_drop else Color("d99a7d")
		_draw_ellipse_custom(q006_decor_drag_position + Vector2(0, 12), Vector2(34, 12), Color(target_color.r, target_color.g, target_color.b, 0.34 if valid_drop else 0.20))
		draw_arc(q006_decor_drag_position + Vector2(0, 2), 24.0, 0.0, TAU, 32, Color(target_color, 0.88 if valid_drop else 0.56), 2.2)


func _should_show_q006_slots() -> bool:
	return build_mode and _can_use_q006_build_mode()


func _draw_q008_area() -> void:
	if not _can_use_q008_side_task():
		return

	var path_complete: bool = game_state.is_q008_complete()
	if path_complete:
		draw_rect(Rect2(526, 358, 184, 34), Color("d5a468"), true)
		draw_rect(Rect2(526, 358, 184, 34), Color("704d35"), false, 3.0)

	for slot_id in range(GameState.Q008_PATH_SLOT_TOTAL):
		var slot: Rect2 = Q008_PATH_SLOT_RECTS[slot_id]
		var material_id: int = game_state.q008_path_slot_occupants[slot_id]
		if material_id >= 0:
			_draw_q008_path_paver_at(slot.position + slot.size / 2.0, material_id, false)
		else:
			var is_drop_target := _q008_path_slot_is_drop_target(slot_id)
			var is_hovered := _q008_path_slot_is_hovered(slot_id)
			var slot_fill: Color = VISUAL_PALETTE["target_valid_fill"] if is_drop_target else VISUAL_PALETTE["target_idle_fill"]
			var slot_border: Color = VISUAL_PALETTE["target_valid"] if is_drop_target else VISUAL_PALETTE["target_idle"]
			if is_hovered:
				_draw_ellipse_custom(slot.get_center() + Vector2(0, 3), slot.size * Vector2(0.54, 0.22), Color(slot_fill, 0.88))
				_draw_ellipse_custom(slot.get_center(), slot.size * Vector2(0.47, 0.16), Color(slot_border, 0.46))
			elif is_drop_target:
				draw_arc(slot.get_center(), 22.0, 0.0, TAU, 28, Color(slot_border, 0.70), 2.0)


func _q008_prompt_text() -> String:
	if game_state.is_q008_complete():
		return "小路连起来完成！"
	return "小路任务：已铺设 %d/3 块路面石板。" % game_state.q008_path_placed_count()


func _draw_q007_area() -> void:
	if not _can_use_q007_side_task():
		return
	if game_state.q007_shell_collected:
		if game_state.q007_reward_unlocked:
			_draw_q007_shell_at(Q007_REWARD_POSITION, true)
		return
	_draw_q007_shell_at(Q007_SHELL_POSITION, false)
	if IslandGuidance.stage(game_state, build_mode, q011_mode) == "q007_shell" or player_position.distance_to(Q007_SHELL_POSITION) <= 150.0:
		_draw_world_target_glimmer(Q007_SHELL_POSITION + Vector2(0, -18), 0.92, Color("ffe7a1"))


func _draw_q009_area() -> void:
	if not _should_show_q009_task_card():
		return
	if not game_state.is_q009_complete():
		for material_id in range(GameState.Q009_MATERIAL_TOTAL):
			if game_state.q009_materials_collected[material_id]:
				continue
			var material_position: Vector2 = Q009_MATERIAL_POSITIONS[material_id]
			_draw_q009_material_at(material_position, material_id)
			if IslandGuidance.stage(game_state, build_mode, q011_mode) == "q009_collect" and material_id == _guide_first_index(game_state.q009_materials_collected):
				_draw_world_target_glimmer(material_position + Vector2(0, -20), 1.07, Color("fff0ba"))
		if game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL:
			_draw_q009_birdhouse_frame(Q009_BIRDHOUSE_POSITION, game_state.q009_material_delivery_count())
			if game_state.q009_material_delivery_count() < GameState.Q009_MATERIAL_TOTAL:
				_draw_world_target_glimmer(Q009_BIRDHOUSE_POSITION + Vector2(0, -26), 0.78, Color("ffe2a0"))
	else:
		_draw_q009_birdhouse(Q009_BIRDHOUSE_POSITION)
		_draw_q009_bird(Q009_BIRD_POSITION)
		if player_position.distance_to(Q009_BIRD_POSITION) <= COLLECTION_RADIUS:
			_draw_speech_dots(Q009_BIRD_POSITION + Vector2(26, -48))


func _q009_prompt_text() -> String:
	if game_state.is_q009_complete():
		return "鸟屋计划完成！小鸟互动已开放。"
	if game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL:
		return "材料已收集 3/3，鸟屋交付 %d/3。" % game_state.q009_material_delivery_count()
	return "鸟屋计划：已收集 %d/3 份材料。" % game_state.q009_material_count()


func _q009_action_hint_text() -> String:
	if game_state.is_q009_complete():
		return "可选：靠近小鸟按互动键打招呼。"
	if game_state.q009_material_count() == GameState.Q009_MATERIAL_TOTAL:
		return "到鸟屋旁点互动，逐份交材料并看着它搭起来。"
	return "找到树枝、羽毛和草绳，靠近后按互动键收集。"


func _draw_q009_birdhouse_frame(position: Vector2, delivered_count: int) -> void:
	var ground_anchor := position + Vector2(0, 40)
	_draw_ellipse_custom(ground_anchor + Vector2(2, 4), Vector2(25, 6), Color(0.16, 0.20, 0.12, 0.20))
	SceneArt.draw_grounded(self, SceneArt.BIRDHOUSE_CONSTRUCTION, ground_anchor, SceneArt.BIRDHOUSE_SIZE)
	for material_id in range(GameState.Q009_MATERIAL_TOTAL):
		var dot_color := Color("90ca75") if material_id < delivered_count else Color("e4d2ad")
		draw_circle(ground_anchor + Vector2(-12 + material_id * 12, 5), 2.7, dot_color)


func _draw_q010_area() -> void:
	if not _should_show_q010_task_card():
		return
	if game_state.is_q010_complete():
		return
	for seed_id in range(GameState.Q010_SEED_TOTAL):
		if game_state.q010_seeds_collected[seed_id]:
			continue
		var seed_position: Vector2 = Q010_SEED_POSITIONS[seed_id]
		_draw_q010_seed_at(seed_position, seed_id)
		if IslandGuidance.stage(game_state, build_mode, q011_mode) == "q010_collect":
			_draw_world_target_glimmer(seed_position + Vector2(0, -17), 0.72 + float(seed_id) * 0.08, [Color("ffb5b6"), Color("bce7f6"), Color("ffe8a4")][seed_id])


func _draw_q011_area() -> void:
	if not _should_show_q011_area_contents():
		return
	var complete: bool = game_state.is_q011_complete()
	var fill := Color("bfe4a0") if complete else Color("c7ad79")
	var border := Color("478b5b") if complete else Color("8a6846")
	_draw_panel(Q011_AREA_RECT, fill, border, 12)
	if complete:
		for stone_position in [Vector2(207, 608), Vector2(238, 608), Vector2(269, 608), Vector2(300, 608), Vector2(331, 608), Vector2(363, 608)]:
			_draw_ellipse_custom(stone_position, Vector2(9, 4), Color("d8c49a"))
			_draw_ellipse_custom(stone_position + Vector2(0, -1), Vector2(6, 2), Color("f0dfba"))
		for flower_position in [Vector2(202, 574), Vector2(377, 574)]:
			draw_circle(flower_position, 4.0, Color("e96b70"))
			draw_circle(flower_position + Vector2(-4, -2), 3.0, Color("fff1a8"))
			draw_circle(flower_position + Vector2(4, -2), 3.0, Color("fff1a8"))
	else:
		draw_line(Vector2(201, 569), Vector2(206, 562), Color("668949"), 3.0)
		draw_line(Vector2(378, 569), Vector2(383, 562), Color("668949"), 3.0)
	for slot_id in range(GameState.Q011_ITEM_TOTAL):
		var slot: Rect2 = Q011_SLOT_RECTS[slot_id]
		var item_id: int = game_state.q011_slot_occupants[slot_id]
		if complete:
			draw_rect(slot, Color("e3efc7"), true)
			draw_rect(slot, Color("559164"), false, 2.0)
		else:
			draw_rect(slot, Color("eed8a3"), true)
			draw_rect(slot, Color("896c47"), false, 2.0)
		if item_id >= 0:
			_draw_q011_item_at(slot.position + slot.size / 2.0, item_id, false)
		elif dragging_q011_item < 0:
			_draw_ellipse_custom(slot.get_center() + Vector2(0, 6), Vector2(20, 4), Color("fff4d4", 0.40))
		if dragging_q011_item >= 0 and _q011_slot_at(q011_drag_position) == slot_id:
			draw_rect(slot.grow(5), VISUAL_PALETTE["target_valid_fill"], true)
			draw_rect(slot.grow(5), VISUAL_PALETTE["target_valid"], false, 3.0)


func _draw_q011_item_at(position: Vector2, item_id: int, lifted: bool) -> void:
	if SceneArt.draw_optional(self, ["tidy_crate", "tidy_bundle", "tidy_basket"][item_id], position + Vector2(0, 12 if not lifted else 4)):
		return
	var item_position := position - Vector2(0, 7) if lifted else position
	_draw_ellipse_custom(item_position + Vector2(0, 13), Vector2(19, 5), Color(0.19, 0.13, 0.10, 0.16))
	if lifted:
		draw_arc(item_position, 25.0, 0.0, TAU, 24, VISUAL_PALETTE["target_idle"], 3.0)
	if item_id == 0:
		var crate := Rect2(item_position + Vector2(-16, -10), Vector2(32, 20))
		draw_rect(crate, Color("bd814e"), true)
		draw_rect(crate, Color("704d35"), false, 2.0)
		draw_line(item_position + Vector2(-11, -8), item_position + Vector2(11, 8), Color("e3b575"), 2.0)
		draw_line(item_position + Vector2(11, -8), item_position + Vector2(-11, 8), Color("e3b575"), 2.0)
		draw_line(item_position + Vector2(0, -8), item_position + Vector2(0, 8), Color("8a5a39"), 2.0)
	elif item_id == 1:
		var bag := PackedVector2Array([
			item_position + Vector2(-14, -5), item_position + Vector2(-10, -11), item_position + Vector2(-4, -8),
			item_position + Vector2(1, -12), item_position + Vector2(7, -8), item_position + Vector2(13, -4),
			item_position + Vector2(11, 9), item_position + Vector2(5, 12), item_position + Vector2(-8, 11),
			item_position + Vector2(-14, 6),
		])
		draw_colored_polygon(bag, Color("d67e69"))
		draw_polyline(PackedVector2Array([bag[0], bag[1], bag[2], bag[3], bag[4], bag[5]]), Color("8a5148"), 2.0)
		draw_line(item_position + Vector2(-8, 1), item_position + Vector2(7, 3), Color("f3b89a"), 2.0)
		draw_line(item_position + Vector2(0, -10), item_position + Vector2(2, -15), Color("8a5148"), 2.0)
	else:
		var basket := PackedVector2Array([
			item_position + Vector2(-15, -3), item_position + Vector2(15, -3),
			item_position + Vector2(11, 10), item_position + Vector2(-11, 10),
		])
		draw_arc(item_position + Vector2(0, -5), 11.0, PI, TAU, 16, Color("815b36"), 2.0)
		draw_colored_polygon(basket, Color("d6aa62"))
		draw_polyline(PackedVector2Array([basket[0], basket[1], basket[2], basket[3], basket[0]]), Color("815b36"), 2.0)
		for weave_x in [-7.0, 0.0, 7.0]:
			draw_line(item_position + Vector2(weave_x - 3, -1), item_position + Vector2(weave_x - 1, 8), Color("f0d18b"), 2.0)
		draw_line(item_position + Vector2(-15, -3), item_position + Vector2(15, -3), Color("f1cf86"), 3.0)


func _q010_prompt_text() -> String:
	if game_state.is_q010_complete():
		return "种子收藏完成！植物外观已解锁。"
	return "种子收藏：已收集 %d/3 个指定种子。" % game_state.q010_seed_count()


func _q010_action_hint_text() -> String:
	if game_state.is_q010_complete():
		return "可选：回乌龟花园看看新花。"
	return "找到红花种子、蓝花种子和金色种子，靠近后按互动键收集。"


func _draw_q010_seed_at(position: Vector2, seed_id: int) -> void:
	if SceneArt.draw_optional(self, ["seed_red", "seed_blue", "seed_gold"][seed_id], position + Vector2(0, 12)):
		return
	var colors := [Color("e96b70"), Color("67a9dc"), Color("f0c85e")]
	var accent_colors := [Color("ffd0a8"), Color("d5f2ff"), Color("fff3ad")]
	_draw_ellipse_custom(position + Vector2(0, 12), Vector2(18, 6), Color(0.19, 0.13, 0.10, 0.16))
	draw_circle(position, 12.0, colors[seed_id])
	draw_arc(position, 12.0, 0.0, TAU, 20, Color("704d35"), 3.0)
	draw_circle(position + Vector2(-4, -4), 3.0, accent_colors[seed_id])
	if seed_id == 0:
		draw_circle(position + Vector2(5, 4), 3.0, Color("c6475c"))
	elif seed_id == 1:
		draw_line(position + Vector2(-6, 6), position + Vector2(6, -6), accent_colors[seed_id], 2.0)
	else:
		draw_line(position + Vector2(0, -8), position + Vector2(0, 8), accent_colors[seed_id], 2.0)
		draw_line(position + Vector2(-8, 0), position + Vector2(8, 0), accent_colors[seed_id], 2.0)


func _draw_q009_material_at(position: Vector2, material_id: int) -> void:
	if SceneArt.draw_optional(self, ["branch", "feather", "rope"][material_id], position + Vector2(0, 15)):
		return
	_draw_ellipse_custom(position + Vector2(0, 15), Vector2(25, 6), Color(0.19, 0.13, 0.10, 0.16))
	if material_id == 0:
		draw_line(position + Vector2(-22, 8), position + Vector2(22, -8), Color("8e5d3c"), 8.0)
		draw_line(position + Vector2(-18, 3), position + Vector2(18, -11), Color("d5a468"), 3.0)
		draw_circle(position + Vector2(-8, 1), 5.0, Color("78c977"))
		draw_circle(position + Vector2(10, -9), 5.0, Color("9be087"))
	elif material_id == 1:
		var feather := PackedVector2Array([
			position + Vector2(0, 16), position + Vector2(-16, -12), position + Vector2(-4, -24),
			position + Vector2(13, -10),
		])
		draw_colored_polygon(feather, Color("fff4df"))
		draw_polyline(PackedVector2Array([position + Vector2(0, 16), position + Vector2(1, -20)]), Color("d7a85b"), 3.0)
	else:
		draw_arc(position + Vector2(0, -2), 17.0, -0.6, TAU - 0.6, 20, Color("d7865d"), 7.0)
		draw_arc(position + Vector2(0, -2), 10.0, 0.1, TAU + 0.1, 20, Color("f0bd78"), 4.0)


func _draw_q009_birdhouse(position: Vector2) -> void:
	var ground_anchor := position + Vector2(0, 40)
	_draw_ellipse_custom(ground_anchor + Vector2(2, 4), Vector2(25, 6), Color(0.16, 0.20, 0.12, 0.20))
	SceneArt.draw_grounded(self, SceneArt.BIRDHOUSE_COMPLETE, ground_anchor, SceneArt.BIRDHOUSE_SIZE)


func _draw_q009_bird(position: Vector2) -> void:
	_draw_character_sprite(BIRD_ART, position, 58.0, 0.38, 1.4, 1.1)

func _draw_q006_decor_at(position: Vector2, decor_id: int, lifted: bool) -> void:
	var ground_anchor := position + Vector2(0, 12)
	var texture: Texture2D
	var display_size: Vector2
	match decor_id:
		0:
			texture = SceneArt.GARDEN_FENCE
			display_size = SceneArt.GARDEN_FENCE_SIZE
		1:
			texture = SceneArt.TERRACOTTA_PLANTER
			display_size = SceneArt.TERRACOTTA_PLANTER_SIZE
		_:
			texture = SceneArt.GARDEN_LANTERN
			display_size = SceneArt.GARDEN_LANTERN_SIZE
	_draw_ellipse_custom(ground_anchor + Vector2(0, 3), Vector2(display_size.x * 0.36, 5.0), Color(0.16, 0.22, 0.13, 0.20))
	SceneArt.draw_grounded(self, texture, ground_anchor - Vector2(0, 7) if lifted else ground_anchor, display_size)
	if lifted:
		draw_arc(position, 31.0, 0.0, TAU, 24, VISUAL_PALETTE["target_idle"], 3.0)


func _draw_q007_shell_at(position: Vector2, reward: bool) -> void:
	if SceneArt.draw_optional(self, "shell_reward" if reward else "shell", position + Vector2(0, 15)):
		return
	_draw_ellipse_custom(position + Vector2(0, 12), Vector2(24, 7), Color(0.19, 0.13, 0.10, 0.16))
	var shell_color := Color("f0b7a4") if reward else Color("d89a87")
	_draw_ellipse_custom(position, Vector2(23, 15), shell_color)
	draw_arc(position, 22.0, PI, TAU, 18, Color("704d5a"), 3.0)
	for ridge_x in [-10.0, 0.0, 10.0]:
		draw_line(position + Vector2(ridge_x, -8), position + Vector2(ridge_x * 0.55, 9), Color("f6d0b5"), 2.0)
	if reward:
		draw_circle(position + Vector2(0, -3), 8.0, Color("fff4df"))
		draw_circle(position + Vector2(-2, -5), 3.0, Color("ffffff"))


func _draw_world_target_glimmer(position: Vector2, phase_offset: float, tint: Color) -> void:
	var phase := animation_time * 2.4 + phase_offset
	var pulse := 0.68 + (sin(phase) + 1.0) * 0.16
	var color := tint
	color.a *= 0.82 + pulse * 0.18
	var drift := Vector2(sin(phase * 0.63) * 2.5, cos(phase * 0.74) * 2.5)
	var center := position + drift
	var halo_radius := 10.0 + pulse * 2.0
	draw_circle(center, halo_radius, Color(tint, 0.11))
	draw_arc(center, halo_radius, 0.0, TAU, 32, Color(tint, 0.44 * pulse), 1.6, true)
	draw_circle(center, 2.0 + pulse, color)
	var ray_length := 8.0 + pulse * 2.0
	draw_line(center + Vector2(0, -ray_length), center + Vector2(0, ray_length), color, 2.0, true)
	draw_line(center + Vector2(-ray_length, 0), center + Vector2(ray_length, 0), color, 2.0, true)
	draw_circle(center + Vector2(12, -7), 2.2, Color(tint, pulse * 0.78))
	draw_circle(center + Vector2(-12, 6), 1.7, Color(tint, pulse * 0.62))


func _draw_speech_dots(position: Vector2) -> void:
	var pulse := 0.92 + sin(animation_time * 2.4) * 0.08
	_draw_ellipse_custom(position, Vector2(14, 9) * pulse, Color("fff7df", 0.90))
	for dot in [-5.0, 0.0, 5.0]:
		draw_circle(position + Vector2(dot, 0), 1.25, Color("876f50", 0.82))


func _draw_q008_path_paver_at(position: Vector2, material_id: int, lifted: bool) -> void:
	if SceneArt.draw_optional(self, "path_stone", position + Vector2(0, 3 if lifted else 11)):
		return
	var ground_anchor := position + Vector2(0, 11)
	var paver_anchor := ground_anchor - Vector2(0, 8) if lifted else ground_anchor
	var tint_options := [Color("fff8e9"), Color("f4e6cf"), Color("fff1dc")]
	var plank_tint: Color = tint_options[clampi(material_id, 0, tint_options.size() - 1)]
	_draw_ellipse_custom(ground_anchor + Vector2(0, 2), Vector2(25, 5), Color(0.19, 0.13, 0.10, 0.16))
	if lifted:
		draw_rect(Rect2(paver_anchor - Vector2(30, 19), Vector2(60, 40)).grow(4), VISUAL_PALETTE["target_idle"], false, 3.0)
	SceneArt.draw_grounded(self, PLANK_ART, paver_anchor, Vector2(60, 40), plank_tint)


func _draw_q005_plant_at(position: Vector2, grown: bool, appearance_unlocked := false, wilted := false, growth_scale := 1.0) -> void:
	var state := "seedling" if wilted else ("harvested" if grown else ("growing" if growth_scale < 0.99 else "flowering"))
	var key := "plant_" + state + ("_unlocked" if appearance_unlocked and state in ["harvested", "flowering"] else "")
	var flower_sways := not wilted and state in ["growing", "flowering"]
	var drawn := false
	if flower_sways:
		drawn = _draw_optional_plant_sway(key, position + Vector2(0, 12), position.x * 0.017, 0.014, growth_scale)
	else:
		drawn = SceneArt.draw_optional(self, key, position + Vector2(0, 12), Color.WHITE, growth_scale)
	if drawn:
		return
	var stem_color := Color("8a9866") if wilted else Color("4f9e55")
	if wilted:
		draw_line(position + Vector2(0, 12) * growth_scale, position, stem_color, 4.0 * growth_scale)
		draw_line(position + Vector2(0, 3) * growth_scale, position + Vector2(-9, 7) * growth_scale, Color("a2ae70"), 4.0 * growth_scale)
		draw_line(position + Vector2(0, 1) * growth_scale, position + Vector2(8, 6) * growth_scale, Color("b0b879"), 4.0 * growth_scale)
		return
	var plant_sway := sin(animation_time * 1.45 + position.x * 0.017) * 2.4 * growth_scale
	var stem_base := position + Vector2(0, 12) * growth_scale
	var stem_joint := position + Vector2(plant_sway * 0.35, 2) * growth_scale
	var stem_top := position + Vector2(plant_sway, -10) * growth_scale
	draw_line(stem_base, stem_joint, stem_color, 4.0 * growth_scale)
	draw_line(stem_joint, stem_top, stem_color, 4.0 * growth_scale)
	if grown:
		if appearance_unlocked:
			draw_circle(stem_top + Vector2(-10, 0) * growth_scale, 8.0 * growth_scale, Color("e96b70"))
			draw_circle(stem_top + Vector2(10, 0) * growth_scale, 8.0 * growth_scale, Color("67a9dc"))
			draw_circle(stem_top + Vector2(0, -10) * growth_scale, 7.0 * growth_scale, Color("f0c85e"))
			draw_circle(stem_top, 5.0 * growth_scale, Color("fff3ad"))
			draw_line(stem_top + Vector2(-3, 0) * growth_scale, stem_top + Vector2(3, 0) * growth_scale, Color("fff8df"), 2.0 * growth_scale)
		else:
			draw_circle(stem_top + Vector2(-9, 0) * growth_scale, 8.0 * growth_scale, Color("78c977"))
			draw_circle(stem_top + Vector2(9, 0) * growth_scale, 8.0 * growth_scale, Color("9be087"))
			draw_circle(stem_top + Vector2(0, -8) * growth_scale, 6.0 * growth_scale, Color("ffe38a"))
	else:
		draw_circle(stem_top + Vector2(-7, 5) * growth_scale, 7.0 * growth_scale, Color("75b85e"))
		draw_circle(stem_top + Vector2(7, 5) * growth_scale, 7.0 * growth_scale, Color("a0cf6b"))


func _draw_turtle(position: Vector2) -> void:
	_draw_character_sprite(TURTLE_ART, position, 87.0, 0.39, 2.1, 1.0)

func _draw_wood_at(position: Vector2) -> void:
	_draw_grass_cluster(position + Vector2(-34, 15), 0.42, 2)
	_draw_grass_cluster(position + Vector2(34, 15), 0.36, 4)
	_draw_ellipse_custom(position + Vector2(2, 18), Vector2(32, 8), Color(0.16, 0.22, 0.13, 0.16))
	_draw_ellipse_custom(position + Vector2(0, 15), Vector2(25, 4), Color(0.28, 0.20, 0.13, 0.18))
	draw_texture_rect(CRATE_ART, Rect2(position - Vector2(36, 27), Vector2(72, 54)), false)


func _draw_fox(position: Vector2) -> void:
	_draw_character_sprite(FOX_ART, position, 78.0, 0.40, 0.8, 1.5)

func _draw_boards(font: Font) -> void:
	var target_board := -1
	if not game_state.is_complete() and IslandGuidance.stage(game_state, build_mode, q011_mode) == "q001_collect":
		target_board = _guide_first_index(game_state.collected)
	for board_id in range(GameState.BOARD_TOTAL):
		if not game_state.collected[board_id]:
			_draw_board_at(BOARD_POSITIONS[board_id], VISUAL_PALETTE["board"], false)
			var is_current_target := board_id == target_board
			if is_current_target:
				# A warm, low-to-ground beacon makes the next board easier to spot
				# across the island while keeping the hint inside the storybook art.
				var board_anchor: Vector2 = BOARD_POSITIONS[board_id]
				var pulse := 0.5 + (sin(animation_time * 2.3 + float(board_id)) + 1.0) * 0.25
				_draw_ellipse_custom(board_anchor + Vector2(0, 18), Vector2(36 + pulse * 7.0, 8 + pulse * 2.0), Color(1.0, 0.84, 0.43, 0.10 + pulse * 0.06))
				_draw_world_target_glimmer(board_anchor + Vector2(0, -27), 0.66 + float(board_id) * 0.09, Color("ffe7a1"))
			elif player_position.distance_to(BOARD_POSITIONS[board_id]) <= COLLECTION_RADIUS:
				_draw_world_target_glimmer(BOARD_POSITIONS[board_id] + Vector2(0, -27), 0.66 + float(board_id) * 0.09, Color("ffe7a1"))


func _draw_player() -> void:
	var foot_anchor := player_position + PLAYER_FOOT_OFFSET
	_draw_ellipse_custom(foot_anchor + Vector2(2, 3), Vector2(21, 5.8), Color(0.19, 0.15, 0.11, 0.28))
	var texture: Texture2D = player_animation.current_texture()
	if texture != null:
		# Approved idle views can establish facing while moving; absent walk cycles
		# fall back to the matching view without inventing step motion.
		draw_texture_rect(texture, Rect2(foot_anchor - Vector2(128, 232) * 0.30, Vector2(256, 256) * 0.30), false)
	else:
		# Safe legacy fallback if even the approved idle set is unavailable.
		var height := 68.0
		SceneArt.draw_grounded(self, MOUSE_ART, foot_anchor, Vector2(height * MOUSE_ART.get_width() / MOUSE_ART.get_height(), height))


func _draw_character_sprite(texture: Texture2D, anchor: Vector2, height: float, face_ratio: float, phase: float, bob_amount: float) -> void:
	var breath := 1.0 + sin(animation_time * 2.2 + phase) * 0.004
	var walk_sway := sin(player_walk_phase) * 0.018 if phase == 0.0 and player_is_moving else 0.0
	var sway := sin(animation_time * 1.15 + phase) * 0.004 + walk_sway
	var sprite_height := height * breath
	var sprite_width := sprite_height * texture.get_width() / texture.get_height()
	var bob := _character_bob(phase, bob_amount * 0.35)
	var foot_y := anchor.y + height * (1.0 - face_ratio) - 2.0
	_draw_ellipse_custom(Vector2(anchor.x + 2.0, foot_y + 2.5), Vector2(height * 0.31, maxf(4.0, height * 0.055)), Color(0.16, 0.20, 0.13, 0.20))
	_draw_ellipse_custom(Vector2(anchor.x, foot_y + 1.5), Vector2(height * 0.23, maxf(2.5, height * 0.032)), Color(0.28, 0.34, 0.19, 0.12))
	draw_set_transform(_world_to_screen(anchor + Vector2(0, bob)), sway, Vector2(breath * _camera_zoom_scale(), breath * _camera_zoom_scale()))
	draw_texture_rect(texture, Rect2(Vector2(-sprite_width * 0.5, -sprite_height * face_ratio), Vector2(sprite_width, sprite_height)), false)
	_restore_world_draw_transform()

func _draw_panel(rect: Rect2, fill: Color, border: Color, radius: int) -> void:
	var cache_key := "%s|%s|%d" % [str(fill), str(border), radius]
	var style := panel_style_cache.get(cache_key) as StyleBoxFlat
	if style == null:
		style = StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = border
		style.set_border_width_all(2)
		style.set_corner_radius_all(radius)
		style.anti_aliasing = true
		panel_style_cache[cache_key] = style
	draw_style_box(style, rect)


func _draw_soft_panel(rect: Rect2, fill: Color, border: Color, radius: int, shadow_alpha := 0.18) -> void:
	var cache_key := "%s|%s|%d|%s" % [str(fill), str(border), radius, str(shadow_alpha)]
	var styles: Array = soft_panel_style_cache.get(cache_key, [])
	if styles.is_empty():
		var shadow := StyleBoxFlat.new()
		shadow.bg_color = fill
		shadow.set_corner_radius_all(radius)
		shadow.shadow_color = Color(0.08, 0.18, 0.16, shadow_alpha)
		shadow.shadow_size = 9
		shadow.shadow_offset = Vector2(0, 4)
		shadow.anti_aliasing = true
		var face := StyleBoxFlat.new()
		face.bg_color = fill
		face.border_color = border
		face.set_border_width_all(1)
		face.set_corner_radius_all(radius)
		face.anti_aliasing = true
		styles = [shadow, face]
		soft_panel_style_cache[cache_key] = styles
	draw_style_box(styles[0], rect)
	draw_style_box(styles[1], rect)
	var highlight := Color(1.0, 1.0, 0.91, 0.16)
	draw_line(rect.position + Vector2(radius, 2), rect.position + Vector2(rect.size.x - radius, 2), highlight, 1.0, true)


func _draw_rabbit(position: Vector2) -> void:
	_draw_character_sprite(RABBIT_ART, position, 92.0, 0.46, 2.1, 1.4)


func _bridge_status_text() -> String:
	return "小桥已修好" if game_state.bridge_repaired else "损坏的小桥"


func _rabbit_feedback_text() -> String:
	if not _should_show_rabbit_dialog():
		return ""
	if not game_state.is_complete() and game_state.board_count() == 0:
		return "兔子：帮我修好小桥，好吗？"
	return _guidance_details()["text"]


func _draw_ellipse_custom(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _draw_board_at(position: Vector2, color: Color, lifted: bool) -> void:
	var raised_position := position - Vector2(0, 10) if lifted else position
	if not lifted and color == VISUAL_PALETTE["board"]:
		_draw_grass_cluster(position + Vector2(-35, 18), 0.30, 1)
		_draw_grass_cluster(position + Vector2(35, 18), 0.30, 3)
		_draw_ellipse_custom(position + Vector2(2, 19), Vector2(31, 6.5), Color(0.16, 0.22, 0.13, 0.17))
		_draw_ellipse_custom(position + Vector2(1, 15), Vector2(24, 3.2), Color(0.25, 0.18, 0.12, 0.18))
	elif lifted:
		_draw_ellipse_custom(position + Vector2(2, 17), Vector2(24, 5), Color(0.12, 0.18, 0.12, 0.20))
	var texture_size := Vector2(72, 64) if not lifted and color == VISUAL_PALETTE["board"] else Vector2(52, 46)
	var modulate := Color.WHITE if color == VISUAL_PALETTE["board"] else Color(1.0, 0.98, 0.88)
	draw_texture_rect(PLANK_ART, Rect2(raised_position - texture_size * 0.5, texture_size), false, modulate)


func _draw_pond_stone_at(position: Vector2, color: Color, lifted: bool) -> void:
	var stone_position := position - Vector2(0, 8) if lifted else position
	SceneArt.draw_centered(self, SceneArt.RIVER_STONE, stone_position, SceneArt.RIVER_STONE_SIZE, color if lifted else Color.WHITE)
	if lifted:
		draw_arc(stone_position, 25.0, 0.0, TAU, 24, VISUAL_PALETTE["target_idle"], 3.0)




func _draw_task_card(font: Font) -> void:
	var mobile_scale := _mobile_ui_scale()
	var is_mobile := mobile_scale > 1.0
	var card_rect := Rect2(18, 14, 420 if is_mobile else 360, 84 if is_mobile else 68)
	_draw_soft_panel(card_rect, Color("fff9ed", 0.95), Color("d5bd83", 0.94), 19, 0.12)
	var guidance := _guidance_details()
	_draw_guide_icon(guidance["source"], Rect2(25, 27, 54, 40) if not is_mobile else Rect2(26, 31, 60, 46))
	var title := "修好小桥" if not game_state.is_complete() else _hud_title_text().replace("奇趣小岛 · ", "")
	var title_size := 20 if not is_mobile else roundi(20 * mobile_scale)
	var progress_size := 14 if not is_mobile else roundi(14 * mobile_scale)
	var title_width := 188 if not is_mobile else 190
	var progress_width := 238 if not is_mobile else 214
	draw_string(font, Vector2(86, 43 if not is_mobile else 48), title, HORIZONTAL_ALIGNMENT_LEFT, title_width, title_size, VISUAL_PALETTE["ink"])
	draw_string(font, Vector2(86, 65 if not is_mobile else 74), _task_card_progress_text(), HORIZONTAL_ALIGNMENT_LEFT, progress_width, progress_size, Color("566d58"))
	var badge := Rect2(286, 25, 78, 25) if not is_mobile else Rect2(304, 25, 120, 30)
	_draw_panel(badge, Color("e8efd5"), Color("a8bd85"), 12)
	var badge_font_size := 12 if not is_mobile else roundi(11 * mobile_scale)
	draw_string(font, badge.position + Vector2(4, 19 if not is_mobile else 21), _task_stage_label(), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x - 8, badge_font_size, Color("425d48"))
	var chevron_x := 350.0 if not is_mobile else 405.0
	draw_line(Vector2(chevron_x, 59), Vector2(chevron_x + 5, 64), Color("78966b"), 1.8, true)
	draw_line(Vector2(chevron_x + 5, 64), Vector2(chevron_x + 10, 59), Color("78966b"), 1.8, true)
	if not task_details_open:
		return
	var details_rect := Rect2(18, 88, 440 if is_mobile else 400, 210 if is_mobile else 124)
	_draw_soft_panel(details_rect, Color("fff9ed", 0.96), Color("d5bd83", 0.94), 18, 0.12)
	draw_string(font, details_rect.position + Vector2(16, 28), "任务说明", HORIZONTAL_ALIGNMENT_LEFT, 140, 14 if not is_mobile else roundi(14 * mobile_scale), Color("8a7049"))
	var detail_text := _task_prompt_text() + "\n" + _task_action_hint_text()
	draw_multiline_string(font, details_rect.position + Vector2(16, 58), detail_text, HORIZONTAL_ALIGNMENT_LEFT, details_rect.size.x - 32, 13 if not is_mobile else roundi(13 * mobile_scale), 4, VISUAL_PALETTE["ink"])


func _task_card_progress_text() -> String:
	if not game_state.is_complete():
		if game_state.board_count() < GameState.BOARD_TOTAL:
			return "收集木板 %d/3" % game_state.board_count()
		return "桥面修复 %d/3" % game_state.placed_count()
	return _hud_summary_text()


func _draw_hud(font: Font) -> void:
	_draw_task_card(font)
	var show_inventory: bool = q011_mode or build_mode or (game_state.can_start_q004() and game_state.wood_count() > 0) or (not game_state.is_complete() and game_state.board_count() > 0) or (_can_use_q008_side_task() and not game_state.is_q008_complete())
	if not show_inventory:
		return
	var tray_rect := Rect2(INVENTORY_PANEL_RECT.position + Vector2(0, 10), INVENTORY_PANEL_RECT.size - Vector2(0, 14))
	if build_mode:
		tray_rect = Rect2(906, 580, 222, 86)
	_draw_soft_panel(tray_rect, Color("f7edd8", 0.94), Color("ad8a5f"), 18, 0.12)
	if q011_mode:
		_draw_q011_inventory(font)
	elif build_mode:
		_draw_q006_inventory(font)
	elif game_state.can_start_q004():
		_draw_q004_inventory(font)
	elif _can_use_q008_side_task() and not game_state.is_q008_complete():
		_draw_q008_inventory(font)
	else:
		var board_count_label := "%d/3" % maxi(0, game_state.board_count() - game_state.placed_count())
		draw_string(font, Vector2(1080, 600), board_count_label, HORIZONTAL_ALIGNMENT_RIGHT, 52, 13, Color("8a714c"))
		for board_id in range(GameState.BOARD_TOTAL):
			var rect := _inventory_rect(board_id)
			if game_state.collected[board_id] and not game_state.placed[board_id] and dragging_board != board_id:
				_draw_board_at(rect.position + rect.size / 2.0, VISUAL_PALETTE["board_collected"], false)
			elif not game_state.placed[board_id]:
				_draw_ellipse_custom(rect.get_center(), Vector2(8, 3), Color(0.64, 0.51, 0.32, 0.18))
			if game_state.placed[board_id]:
				_draw_check_badge(rect.get_center())


func _draw_q004_inventory(font: Font) -> void:
	draw_string(font, Vector2(1100, 602), "%d/3" % maxi(0, game_state.wood_count() - game_state.delivered_wood_count()), HORIZONTAL_ALIGNMENT_RIGHT, 52, 16, Color("425d48"))
	for wood_id in range(GameState.Q004_WOOD_TOTAL):
		var rect := _inventory_rect(wood_id)
		if game_state.wood_collected[wood_id] and not game_state.wood_delivered[wood_id]:
			_draw_wood_at(rect.position + rect.size / 2.0)
		elif not game_state.wood_delivered[wood_id]:
			_draw_ellipse_custom(rect.get_center(), Vector2(8, 3), Color(0.64, 0.51, 0.32, 0.18))
		if game_state.wood_delivered[wood_id]:
			_draw_check_badge(rect.get_center())


func _draw_q008_inventory(font: Font) -> void:
	draw_string(font, Vector2(1100, 602), "%d/3" % game_state.q008_path_placed_count(), HORIZONTAL_ALIGNMENT_RIGHT, 52, 16, Color("425d48"))
	for material_id in range(GameState.Q008_PATH_SLOT_TOTAL):
		var rect := _q008_path_material_rect(material_id)
		if game_state.q008_path_material_is_available(material_id) and dragging_q008_path != material_id:
			_draw_q008_path_paver_at(rect.position + rect.size / 2.0, material_id, false)
		else:
			_draw_slot_card(rect)
		if not game_state.q008_path_material_is_available(material_id):
			_draw_check_badge(rect.get_center())


func _draw_q011_inventory(font: Font) -> void:
	draw_string(font, Vector2(1100, 602), "%d/3" % game_state.q011_placed_count(), HORIZONTAL_ALIGNMENT_RIGHT, 52, 16, Color("425d48"))
	for item_id in range(GameState.Q011_ITEM_TOTAL):
		var rect := _q011_item_inventory_rect(item_id)
		if game_state.q011_item_is_available(item_id) and dragging_q011_item != item_id:
			_draw_q011_item_at(rect.position + rect.size / 2.0, item_id, false)
		else:
			_draw_slot_card(rect)
		if not game_state.q011_item_is_available(item_id):
			_draw_check_badge(rect.get_center())


func _draw_q006_inventory(font: Font) -> void:
	draw_string(font, Vector2(930, 602), "花园装饰", HORIZONTAL_ALIGNMENT_LEFT, 110, 14, Color("6b805d"))
	draw_string(font, Vector2(1112, 602), "%d/3" % game_state.q006_placed_count(), HORIZONTAL_ALIGNMENT_RIGHT, 40, 13, Color("7d765f"))
	for decor_id in range(GameState.Q006_DECOR_TOTAL):
		var rect := _q006_decor_inventory_rect(decor_id)
		if game_state.q006_decor_is_available(decor_id) and dragging_q006_decor != decor_id:
			_draw_q006_decor_at(rect.position + rect.size / 2.0, decor_id, false)
		else:
			_draw_slot_card(rect)
		if not game_state.q006_decor_is_available(decor_id):
			_draw_check_badge(rect.get_center())


func _draw_slot_card(rect: Rect2) -> void:
	if slot_card_style == null:
		slot_card_style = StyleBoxFlat.new()
		slot_card_style.bg_color = Color("f6f1df")
		slot_card_style.border_color = Color("b8c69d")
		slot_card_style.set_border_width_all(1)
		slot_card_style.set_corner_radius_all(10)
		slot_card_style.shadow_color = Color(0.23, 0.27, 0.18, 0.12)
		slot_card_style.shadow_size = 2
		slot_card_style.shadow_offset = Vector2(0, 1)
		slot_card_style.anti_aliasing = true
	draw_style_box(slot_card_style, rect)
	draw_line(rect.position + Vector2(9, 2), rect.position + Vector2(rect.size.x - 9, 2), Color(1.0, 1.0, 0.91, 0.70), 1.0, true)


func _draw_check_badge(center: Vector2) -> void:
	# An inset check keeps the completion mark inside each tray slot without
	# adding a badge that spills past the item silhouette.
	draw_line(center + Vector2(-5, 1), center + Vector2(-1, 5), Color("3f8153"), 2.7, true)
	draw_line(center + Vector2(-1, 5), center + Vector2(6, -5), Color("3f8153"), 2.7, true)


func _draw_touch_hint(font: Font) -> void:
	var mobile_scale := _mobile_ui_scale()
	var visible_height := size.y
	var hint_y := minf(664.0, maxf(8.0, visible_height - 52.0))
	var joystick_center := _virtual_joystick_center()
	var hint_rect := Rect2(170, hint_y, 640, 42)
	_draw_soft_panel(hint_rect, Color("fff8e8", 0.96), Color("bfca99"), 15, 0.11)
	var guidance := _guidance_details()
	_draw_guide_icon(guidance["source"], Rect2(180, hint_y + 6, 30, 30))
	draw_line(Vector2(212, hint_y + 21), Vector2(224, hint_y + 21), Color("b79655"), 1.8, true)
	draw_line(Vector2(221, hint_y + 17), Vector2(225, hint_y + 21), Color("b79655"), 1.8, true)
	draw_line(Vector2(221, hint_y + 25), Vector2(225, hint_y + 21), Color("b79655"), 1.8, true)
	_draw_guide_icon(guidance["destination"], Rect2(228, hint_y + 6, 30, 30))
	draw_string(font, Vector2(266, hint_y + 27.0), _compact_action_hint_text(), HORIZONTAL_ALIGNMENT_LEFT, 535, 14 if mobile_scale == 1.0 else roundi(14 * mobile_scale), Color("334c3d"))
	var move_hint := Rect2(24, joystick_center.y - 82.0, 142, 26)
	_draw_panel(move_hint, Color("fff8e8", 0.92), Color("c4c998"), 12)
	draw_string(font, move_hint.position + Vector2(9, 18), "拖动圆盘移动", HORIZONTAL_ALIGNMENT_LEFT, 126, 13 if mobile_scale == 1.0 else roundi(13 * mobile_scale), Color("4e6953"))
	_draw_virtual_joystick()


func _compact_action_hint_text() -> String:
	if not game_state.is_complete():
		if game_state.board_count() < GameState.BOARD_TOTAL:
			var target_board := _guide_first_index(game_state.collected)
			if target_board >= 0 and player_position.distance_to(BOARD_POSITIONS[target_board]) > COLLECTION_RADIUS:
				return "沿着金色微光找下一块木板"
			return "靠近木板，按 E 或右下角「收木板」"
		return "拖动托盘里的木板到桥面缺口"
	return _task_action_hint_text()


func _draw_virtual_joystick() -> void:
	var joystick_center := _virtual_joystick_center()
	var base_color := Color(0.73, 0.83, 0.65, 0.88)
	var outline_color := Color("fff9e9")
	draw_circle(joystick_center + Vector2(0, 5), JOYSTICK_RADIUS + 8.0, Color(0.10, 0.23, 0.17, 0.18))
	draw_circle(joystick_center, JOYSTICK_RADIUS, base_color)
	draw_arc(joystick_center, JOYSTICK_RADIUS, 0.0, TAU, 40, outline_color, 3.0)
	draw_arc(joystick_center, JOYSTICK_RADIUS - 5.0, 0.0, TAU, 40, Color(0.38, 0.55, 0.36, 0.46), 1.5)
	draw_circle(joystick_center, 6.0, Color("e7efcf"))
	var knob_center := joystick_center + virtual_joystick_offset
	var knob_color := Color("79b974") if virtual_joystick_active else Color("fff9e9")
	draw_circle(knob_center + Vector2(0, 2), 23.0, Color(0.10, 0.23, 0.17, 0.15))
	draw_circle(knob_center, 23.0, knob_color)
	draw_arc(knob_center, 23.0, 0.0, TAU, 32, Color("789c69"), 2.5)
	draw_circle(knob_center, 6.0, Color("d8e9c1"))


func _virtual_joystick_center() -> Vector2:
	var visible_height := size.y
	return Vector2(JOYSTICK_CENTER.x, maxf(JOYSTICK_RADIUS + 12.0, minf(JOYSTICK_CENTER.y, visible_height - JOYSTICK_RADIUS - 24.0)))


func _hud_summary_text() -> String:
	if q011_mode:
		return "额外地块 · 摆放物品 %d/3" % game_state.q011_placed_count()
	if _can_use_q011_mode() and not build_mode:
		return "新地块已开放 · 点击整理开始布置"
	if game_state.can_start_q012():
		return "主线最后一步 · 找到兔子参加庆祝"
	if game_state.is_q012_complete() and celebration_remaining > 0.0:
		return "主线完成 · 和兔子一起庆祝"
	if build_mode and _can_use_q006_build_mode():
		return "花园装饰 · 已摆放 %d/3" % game_state.q006_placed_count()
	if game_state.is_q011_complete():
		return "任务全部完成 · 可以自由探索"
	if not game_state.is_complete():
		if game_state.board_count() < GameState.BOARD_TOTAL:
			return "修桥任务 · 收集木板 %d/3" % game_state.board_count()
		return "修桥任务 · 安装木板 %d/3" % game_state.placed_count()
	if not game_state.seed_collected:
		return "继续探索 · 过桥寻找发光种子"
	if not game_state.seed_planted:
		return "种下种子 · 前往右侧花圃"
	if not game_state.is_q004_complete():
		return "狐狸小屋 · 交付木材 %d/3" % game_state.delivered_wood_count()
	if not game_state.is_pond_complete():
		return "恢复池塘 · 已放置石头 %d/3" % game_state.pond_stones_placed.count(true)
	if not game_state.is_q005_complete():
		if not game_state.q005_watered:
			return "乌龟花园 · 先给花苗浇水"
		return "乌龟花园 · 收集花朵 %d/3" % game_state.q005_plant_count()
	if not game_state.is_q006_complete():
		return "花园装饰 · 已摆放 %d/3" % game_state.q006_placed_count()
	if not game_state.is_q007_complete():
		return "可选探索 · 池塘边藏着一枚贝壳"
	if not game_state.is_q009_complete():
		return "可选计划 · 帮小鸟收集建屋材料"
	if not game_state.is_q010_complete():
		return "可选收藏 · 寻找三种花朵种子"
	if not game_state.is_q008_complete():
		return "可选修整 · 把石板铺成一条小路"
	if not game_state.is_q011_complete():
		return "可选整理 · 布置额外地块"
	return "小岛任务完成 · 继续自由探索"


func _task_prompt_text() -> String:
	if q011_mode:
		return "额外地块整理：已放置 %d/3 件物品。" % game_state.q011_placed_count()
	if _can_use_q011_mode() and not build_mode:
		return "额外地块整理：先点右上角“开始整理”，再放置 3 件物品（%d/3）。" % game_state.q011_placed_count()
	if game_state.can_start_q012():
		return "最后一步：走到兔子身边，点右下角“庆祝”。"
	if game_state.is_q012_complete() and celebration_remaining > 0.0:
		return "主线故事完成！和兔子一起庆祝吧。"
	if build_mode and _can_use_q006_build_mode():
		if game_state.is_q006_complete():
			return "花园装饰已完成，可拖动已摆放的装饰调整位置。"
		return "任务：布置花园装饰。已完成 %d/3。" % game_state.q006_placed_count()
	if game_state.is_q011_complete():
		return "额外地块整理完成！可以自由探索，或点击“建造”调整花园。"
	if not game_state.is_complete():
		var collected_count: int = game_state.board_count()
		var placed_count: int = game_state.placed_count()
		if collected_count == 0:
			return "任务：帮助兔子修好小桥。先收集 3 块木板。"
		if collected_count < GameState.BOARD_TOTAL:
			if placed_count > 0:
				return "已收集 %d/3 块，还要 %d 块；已放置 %d/3 块。" % [collected_count, GameState.BOARD_TOTAL - collected_count, placed_count]
			return "已收集 %d/3 块木板，还要 %d 块。" % [collected_count, GameState.BOARD_TOTAL - collected_count]
		return "木板已集齐，已放置 %d/3 块；把剩余木板拖到桥面缺口。" % placed_count
	if not game_state.seed_collected:
		return "下一步：过桥到右侧寻找发光的种子。"
	if not game_state.seed_planted:
		return "下一步：到右侧花圃种下种子。"
	if not game_state.is_q004_complete():
		var wood_count: int = game_state.wood_count()
		var delivered_count: int = game_state.delivered_wood_count()
		if wood_count == 0:
			return "任务：帮狐狸建小屋。先收集 3 份木材。"
		if delivered_count < GameState.Q004_WOOD_TOTAL:
			if wood_count < GameState.Q004_WOOD_TOTAL:
				return "木材已收集 %d/3，已交付 %d/3；继续寻找木材。" % [wood_count, delivered_count]
			return "木材已集齐，交付进度：%d/3。" % delivered_count
	if not game_state.is_pond_complete():
		return "狐狸入住了！池塘石头已摆放 %d/3。" % game_state.pond_stones_placed.count(true)
	if not game_state.is_q005_complete():
		var collected_count: int = game_state.q005_plant_count()
		if game_state.q005_harvest_delivered:
			return "乌龟收到花束了！"
		if collected_count == GameState.Q005_PLANT_TOTAL:
			return "花束已采齐，回到乌龟身边交给它。"
		if not game_state.q005_watered:
			return "乌龟花园：先浇水，再采收 3 朵花（%d/3）。" % collected_count
		return "花苗长好了：采收 3 朵花（%d/3）。" % collected_count
	if not game_state.is_q006_complete():
		return "下一步：布置花园装饰（%d/3）。" % game_state.q006_placed_count()
	if not game_state.is_q007_complete():
		return "主线故事完成！可选支线：到池塘边寻找隐藏贝壳。"
	if not game_state.is_q009_complete():
		return "可选支线：" + _q009_prompt_text()
	if not game_state.is_q010_complete():
		return "可选支线：" + _q010_prompt_text()
	if not game_state.is_q008_complete():
		return "可选支线：" + _q008_prompt_text()
	if not game_state.is_q011_complete():
		return "可选整理：额外地块已放置 %d/3 件物品。" % game_state.q011_placed_count()
	return "小岛主线和支线都完成了！继续自由探索吧。"


func _should_show_hud_message() -> bool:
	return not message.is_empty() and message != _task_prompt_text()


func _task_stage_label() -> String:
	if q011_mode:
		return "可选 5/5"
	if game_state.can_start_q012():
		return "主线 7/7"
	if game_state.is_q012_complete() and celebration_remaining > 0.0:
		return "庆祝中"
	if build_mode and _can_use_q006_build_mode():
		return "主线 6/7" if not game_state.is_q006_complete() else "建造"
	if game_state.is_q011_complete():
		return "全部完成"
	if not game_state.is_complete():
		return "主线 1/7"
	if not game_state.seed_collected or not game_state.seed_planted:
		return "主线 2/7"
	if not game_state.is_q004_complete():
		return "主线 3/7"
	if not game_state.is_pond_complete():
		return "主线 4/7"
	if not game_state.is_q005_complete():
		return "主线 5/7"
	if not game_state.is_q006_complete():
		return "主线 6/7"
	if not game_state.is_q007_complete():
		return "可选 1/5"
	if not game_state.is_q009_complete():
		return "可选 2/5"
	if not game_state.is_q010_complete():
		return "可选 3/5"
	if not game_state.is_q008_complete():
		return "可选 4/5"
	if not game_state.is_q011_complete():
		return "可选 5/5"
	return "全部完成"


func _task_action_hint_text() -> String:
	if q011_mode:
		return "把右下角托盘的物品拖到左侧空槽，放满 3 件即可完成。"
	if _can_use_q011_mode() and not build_mode:
		return "先点右上角绿色“开始整理”；点下后物品托盘才会出现。"
	if game_state.can_start_q012():
		return "找到头顶有庆祝标记的兔子，靠近后点右下角“庆祝”；这是主线最后一步。"
	if game_state.is_q012_complete() and celebration_remaining > 0.0:
		return "小岛庆典开始了！稍后可以选择池塘边的可选任务。"
	if build_mode and _can_use_q006_build_mode():
		if game_state.is_q006_complete():
			return "两座岛的安全草地都可自由装饰；点一下已摆放的物品收回，拖动可调整位置。"
		if dragging_q006_decor >= 0:
			match dragging_q006_decor:
				0: return "栅栏可以围住小屋或花圃；两座岛的空草地都能摆。"
				1: return "花盆适合放在小屋入口或花圃旁；两座岛的空草地都能摆。"
				2: return "路灯放在石板路边或池塘入口更合适；两座岛的空草地都能摆。"
		return "把装饰拖到两座岛的空草地；点一下已摆放的物品即可收回。"
	if game_state.is_q011_complete():
		return "没有必做任务：自由探索，或点右上角“建造”调整花园。"
	if not game_state.is_complete():
		if game_state.board_count() < GameState.BOARD_TOTAL:
			return "靠近木板，按 E、点右下角按钮，或直接点击木板。"
		return "拖动右下角木板到桥面缺口，松手放下。"
	if not game_state.seed_collected:
		return "过桥到右侧靠近发光种子，按 E 或点右下角按钮。"
	if not game_state.seed_planted:
		return "走到右侧花圃旁，按 E 或点右下角按钮种下种子。"
	if not game_state.is_q004_complete():
		if game_state.wood_count() < GameState.Q004_WOOD_TOTAL:
			return "靠近木材，按 E 或点右下角按钮拾取。"
		return "带着木材走到小屋旁，按 E 或点右下角按钮交付。"
	if not game_state.is_pond_complete():
		return "下一步：把剩余的石头拖进池塘，水波亮起时松手。"
	if not game_state.is_q005_complete():
		if not game_state.q005_watered:
			return "先到花圃旁的浇水点，按 E 或点右下角“浇水”。"
		if game_state.q005_plant_count() < GameState.Q005_PLANT_TOTAL:
			return "逐株走近花苗，按 E 或点右下角“采花”采收 3 朵花（%d/3）；花圃会保留植株。" % game_state.q005_plant_count()
		return "三朵花已采齐：回到乌龟身边，按 E 或点“送花”交给它。"
	if not game_state.is_q006_complete():
		var remaining_decorations: int = GameState.Q006_DECOR_TOTAL - game_state.q006_placed_count()
		return "点“开始布置”，把剩余 %d 件装饰放到小屋、花圃或小路旁的空地。" % remaining_decorations
	if not game_state.is_q007_complete():
		return "支线可以跳过：到池塘边找隐藏贝壳，靠近后按互动键。"
	if not game_state.is_q009_complete():
		return "支线可以跳过：" + _q009_action_hint_text()
	if not game_state.is_q010_complete():
		return "支线可以跳过：" + _q010_action_hint_text()
	if not game_state.is_q008_complete():
		return "支线可以跳过：把三块路面石板拖到小路空槽里。"
	if not game_state.is_q011_complete():
		return "支线可以跳过：先点右上角“开始整理”，再把 3 件物品放进空槽。"
	return "花园和小岛都已恢复，可以自由探索。"


func _hud_title_text() -> String:
	if game_state.can_start_q012():
		return "奇趣小岛 · 小岛庆祝日"
	if game_state.is_q012_complete() and celebration_remaining > 0.0:
		return "奇趣小岛 · 主线完成庆祝中"
	if q011_mode:
		return "奇趣小岛 · 帮忙整理"
	if build_mode and _can_use_q006_build_mode():
		return "奇趣小岛 · 花园装饰"
	if not game_state.is_complete():
		return "奇趣小岛 · 修桥任务"
	if not game_state.seed_collected:
		return "奇趣小岛 · 寻找种子"
	if not game_state.seed_planted:
		return "奇趣小岛 · 种下种子"
	if not game_state.is_q004_complete():
		return "奇趣小岛 · 狐狸小屋任务"
	if not game_state.is_pond_complete():
		return "奇趣小岛 · 池塘整理任务"
	if not game_state.is_q005_complete():
		return "奇趣小岛 · 乌龟花园任务"
	if not game_state.is_q006_complete():
		return "奇趣小岛 · 花园装饰任务"
	if not game_state.is_q007_complete():
		return "奇趣小岛 · 寻找隐藏贝壳"
	if not game_state.is_q009_complete():
		return "奇趣小岛 · 鸟屋计划"
	if not game_state.is_q010_complete():
		return "奇趣小岛 · 种子收藏"
	if not game_state.is_q008_complete():
		return "奇趣小岛 · 铺设小路"
	if _can_use_q011_mode():
		return "奇趣小岛 · 额外地块整理"
	if game_state.is_q011_complete():
		return "奇趣小岛 · 全部任务完成"
	if game_state.is_q012_complete():
		return "奇趣小岛 · 主线完成"
	return "奇趣小岛 · 自由探索"


func _guidance_details() -> Dictionary:
	var stage: String = IslandGuidance.stage(game_state, build_mode, q011_mode)
	var choices := {
		"q001_collect": ["兔子：找找草地上的木板吧。", PLANK_ART, BRIDGE_ART, _guide_first_position(BOARD_POSITIONS, game_state.collected)],
		"q001_deliver": ["兔子：把木板放到桥面缺口吧。", PLANK_ART, BRIDGE_ART, BRIDGE_CENTER],
		"q002_seed": ["兔子：谢谢你！过桥找发光种子吧！", SceneArt.SEED_POUCH, SceneArt.GARDEN_SOIL_BED, SEED_POSITION],
		"q002_plant": ["兔子：种子找到了！去花圃种下吧！", SceneArt.SEED_POUCH, SceneArt.GARDEN_SOIL_BED, FLOWERBED_POSITION],
		"q004_collect": ["兔子：找找木材箱，帮狐狸安家吧。", CRATE_ART, SceneArt.FOX_COTTAGE_CONSTRUCTION, _guide_first_position(WOOD_POSITIONS, game_state.wood_collected)],
		"q004_deliver": ["兔子：把木材送到小屋吧。", CRATE_ART, SceneArt.FOX_COTTAGE_CONSTRUCTION, HOUSE_POSITION + Vector2(0, 40)],
		"q003_pond": ["兔子：把石头摆到池塘边吧。", SceneArt.RIVER_STONE, SceneArt.NATURAL_POND, POND_RECT.get_center()],
		"q005_water": ["兔子：给花圃浇浇水吧。", SceneArt.NATURAL_POND, SceneArt.GARDEN_SOIL_BED, Q005_WATERING_POINT_POSITION],
		"q005_harvest": ["兔子：花开了，去采花吧。", SceneArt.GARDEN_SOIL_BED, TURTLE_ART, _guide_first_position(Q005_PLANT_POSITIONS, game_state.q005_plants_collected)],
		"q005_deliver": ["兔子：把花束送给乌龟吧。", SceneArt.GARDEN_SOIL_BED, TURTLE_ART, turtle_position],
		"q006_decor": ["兔子：打开布置，装点花园吧。", SceneArt.GARDEN_FENCE, SceneArt.FOX_COTTAGE_COMPLETE, Q006_DECOR_SUGGESTIONS[0][0]],
		"q012_celebrate": ["兔子：来和大家一起庆祝吧！", FOX_ART, RABBIT_ART, Q012_RABBIT_POSITION],
		"q007_shell": ["兔子：池塘边藏着一份小惊喜。", SceneArt.NATURAL_POND, TURTLE_ART, Q007_SHELL_POSITION],
		"q009_collect": ["兔子：帮小鸟找齐筑巢材料吧。", BIRD_ART, SceneArt.BIRDHOUSE_CONSTRUCTION, _guide_first_position(Q009_MATERIAL_POSITIONS, game_state.q009_materials_collected)],
		"q009_deliver": ["兔子：到鸟屋旁交材料吧。", SceneArt.BIRDHOUSE_CONSTRUCTION, SceneArt.BIRDHOUSE_COMPLETE, Q009_BIRDHOUSE_POSITION],
		"q010_collect": ["兔子：还有三种种子等你发现。", SceneArt.SEED_POUCH, SceneArt.TERRACOTTA_PLANTER, _guide_first_position(Q010_SEED_POSITIONS, game_state.q010_seeds_collected)],
		"q008_path": ["兔子：把石板连成一条小路吧。", SceneArt.RIVER_STONE, PLANK_ART, Q008_PATH_SLOT_RECTS[1].get_center()],
		"q011_start": ["兔子：打开整理，收拾新地块吧。", CRATE_ART, SceneArt.GARDEN_SOIL_BED, Q011_AREA_RECT.get_center()],
		"q011_tidy": ["兔子：把物品放进地块空位吧。", CRATE_ART, SceneArt.GARDEN_SOIL_BED, Q011_AREA_RECT.get_center()],
		"free": ["兔子：你好！祝你今天玩得开心！", RABBIT_ART, FOX_ART, RABBIT_HOME_POSITION],
	}
	var entry: Array = choices[stage]
	return {"stage": stage, "text": entry[0], "source": entry[1], "destination": entry[2], "target": entry[3]}


func _guide_first_position(positions: Array, flags: Array) -> Vector2:
	for index in range(positions.size()):
		if not flags[index]:
			return positions[index]
	return positions[0]


func _guide_first_index(flags: Array) -> int:
	for index in range(flags.size()):
		if not flags[index]:
			return index
	return 0


func _draw_guide_icon(texture: Texture2D, rect: Rect2) -> void:
	var factor := minf(rect.size.x / texture.get_width(), rect.size.y / texture.get_height())
	var icon_size := Vector2(texture.get_size()) * factor
	draw_texture_rect(texture, Rect2(rect.get_center() - icon_size * 0.5, icon_size), false)


func _house_delivery_available() -> bool:
	return game_state.can_start_q004() and game_state.wood_count() > game_state.delivered_wood_count()


func _planting_focus_target() -> float:
	if game_state.can_plant_seed():
		var distance := player_position.distance_to(FLOWERBED_POSITION)
		if distance > 120.0:
			return 0.0
		return 0.95 if distance <= FLOWERBED_INTERACTION_RADIUS else 0.45
	if game_state.is_q004_complete() and game_state.is_pond_complete() and not game_state.is_q005_complete():
		var garden_distance := player_position.distance_to(Q005_GARDEN_RECT.get_center())
		if garden_distance > 210.0:
			return 0.12 if not game_state.q005_watered else 0.0
		if garden_distance <= Q005_WATERING_RADIUS:
			return 0.92 if not game_state.q005_watered else 0.58
		return 0.34
	return 0.0


func _create_environment_focus() -> void:
	garden_focus = GroundFocus.new()
	house_focus = GroundFocus.new()
	help_focus = GroundFocus.new()
	for focus in [garden_focus, house_focus, help_focus]:
		add_child(focus)


func _update_environment_focus(delta: float) -> void:
	if garden_focus == null:
		return
	garden_focus_level = move_toward(garden_focus_level, _planting_focus_target(), delta * 3.0)
	var house_target := 0.0
	if _house_delivery_available():
		house_target = 0.95 if player_position.distance_to(HOUSE_POSITION) <= HOUSE_INTERACTION_RADIUS else 0.45
	house_focus_level = move_toward(house_focus_level, house_target, delta * 3.0)
	var breath := 0.92 + sin(animation_time * 1.7) * 0.08
	var garden_rect := Rect2(FLOWERBED_POSITION - SceneArt.GARDEN_SOIL_SIZE * 0.5, SceneArt.GARDEN_SOIL_SIZE)
	if game_state.is_q004_complete() and game_state.is_pond_complete() and not game_state.is_q005_complete():
		garden_rect = Q005_GARDEN_RECT
	garden_focus.show_focus(SceneArt.GARDEN_SOIL_BED, _world_to_screen(garden_rect.position), garden_rect.size, _camera_zoom_scale(), garden_focus_level * breath)
	var door_rect := Rect2(HOUSE_POSITION + Vector2(-45, 28), Vector2(90, 30))
	house_focus.show_focus(SceneArt.GARDEN_SOIL_BED, _world_to_screen(door_rect.position), door_rect.size, _camera_zoom_scale(), house_focus_level * breath)
	help_focus.visible = false
	if rabbit_target_remaining > 0.0:
		var guide := _guidance_details()
		var target: Vector2 = guide["target"]
		var mask: Texture2D = guide["source"]
		var size := Vector2(72, 48)
		if guide["stage"] in ["q002_plant", "q004_deliver"]:
			mask = SceneArt.GARDEN_SOIL_BED
			size = SceneArt.GARDEN_SOIL_SIZE if guide["stage"] == "q002_plant" else Vector2(90, 30)
		help_focus.show_focus(mask, _world_to_screen(target - size * 0.5), size, _camera_zoom_scale(), minf(rabbit_target_remaining, 1.0) * breath * 0.8)
