extends Node2D

const PlayerActor = preload("res://scripts/player.gd")
const EnemyScene = preload("res://scenes/enemy.tscn")
const EnemyActorScript = preload("res://scripts/enemy.gd")
const ProjectileActor = preload("res://scripts/projectile.gd")
const DnaPickup = preload("res://scripts/dna_pickup.gd")
const RoomLayouts = preload("res://scripts/room_layouts.gd")
const MENU_MUSIC_PATH := "res://assets/audio/Menu-1 BB.mp3"
const MENU_BACKGROUND := preload("res://assets/Home_Menu/background/backgroundpng.png")
const HOME_PREVIEW_SHEET := preload("res://assets/Home_Menu/animation/homecharacterpng.png")
const HOME_PREVIEW_FRAME_SIZE := Vector2(672.0, 756.0)
const HOME_PREVIEW_FRAME_COLUMNS := 4
const HOME_PREVIEW_FRAME_COUNT := 8
const HOME_PREVIEW_DISPLAY_SIZE := Vector2(336.0, 378.0)
const HOME_PREVIEW_FPS := 8.0
const MENU_PREVIEW_TINT := Color("#ffb08a")
const MENU_PLAY_HOTSPOT := Rect2(78.0, 372.0, 226.0, 56.0)
const MENU_CHARACTERS_HOTSPOT := Rect2(78.0, 448.0, 226.0, 54.0)

const ARENA := Rect2(64.0, 100.0, 1152.0, 560.0)
const DOOR_POSITION := Vector2(640.0, 128.0)
const GRADUAL_ROOM_COUNTS := {2: 15, 3: 20}
const GRADUAL_SPAWN_MODELS := ["fly", "slime", "skeleton", "worm", "bomb_squad"]
const GRADUAL_SPAWN_BATCH_MIN := 1
const GRADUAL_SPAWN_BATCH_MAX := 3
const GRADUAL_SPAWN_INTERVAL_MIN := 2.0
const GRADUAL_SPAWN_INTERVAL_MAX := 4.0
const GRADUAL_SPAWN_WARNING_TIME := 0.8
const GRADUAL_SPAWN_CAP := 6
const GRADUAL_SPAWN_PLAYER_CLEARANCE := 160.0
const GRADUAL_SPAWN_OBSTACLE_MARGIN := 30.0
const GRADUAL_SPAWN_CORNERS := [
	Vector2(110.0, 146.0),
	Vector2(1170.0, 146.0),
	Vector2(110.0, 614.0),
	Vector2(1170.0, 614.0)
]
const GRADUAL_SPAWN_SEED_SALT := 15485863
const MUTATION_SLOT_LIMIT := 2
const REWARD_OFFER_COUNT := 3
const BLOOD_SIP_COST := 2
const MUTATION_POOL := {
	"splinter": {
		"name": "SPLINTERED BLOOD",
		"cost": 5,
		"effect": "Shots split into three with reduced damage.",
		"characters": ["The Fused"],
		"kind": "spread"
	},
	"leech": {
		"name": "FLESH KNIT",
		"cost": 5,
		"effect": "Heal 1 heart whenever you slay an enemy.",
		"characters": ["The Fused", "The Ripper"],
		"kind": "leech"
	},
	"bone_plating": {
		"name": "BONE PLATING",
		"cost": 6,
		"effect": "Gain 1 max heart and restore 1 heart.",
		"characters": ["The Fused", "The Ripper"],
		"kind": "bone_plating"
	},
	"quick_nerves": {
		"name": "QUICK NERVES",
		"cost": 4,
		"effect": "Move 15% faster.",
		"characters": ["The Fused", "The Ripper"],
		"kind": "quick_nerves"
	},
	"frenzy": {
		"name": "FRENZY",
		"cost": 5,
		"effect": "Attack 20% faster.",
		"characters": ["The Fused", "The Ripper"],
		"kind": "frenzy"
	}
}
const LOADING_DURATION := 0.75
const LOADING_TIPS := [
	"Devour enemies to collect their DNA",
	"Spend DNA on items, or mutate with it",
	"The same seed always builds the same map"
]
const BOMB_SQUAD_EXPLOSION_TEXTURE := preload("res://assets/models/enemies/bomb_squad/runner/explosion/bombexplodePNG.png")
const BOMB_SQUAD_EXPLOSION_FRAMES := [
	Rect2(103, 77, 198, 207), Rect2(409, 74, 233, 223), Rect2(746, 125, 250, 195), Rect2(1094, 124, 218, 218),
	Rect2(1397, 75, 239, 262), Rect2(1738, 44, 225, 294), Rect2(2075, 56, 230, 297), Rect2(2374, 44, 291, 319),
	Rect2(33, 457, 262, 258), Rect2(351, 438, 303, 297), Rect2(684, 414, 312, 337), Rect2(1013, 412, 308, 352),
	Rect2(1361, 463, 283, 247), Rect2(1702, 428, 290, 289), Rect2(2037, 426, 286, 293), Rect2(2379, 444, 286, 296)
]
const BOMB_SQUAD_EXPLOSION_FPS := 18.0

var game_state := "menu"
var player: PlayerActor
var enemies: Array[EnemyActorScript] = []
var projectiles: Array[ProjectileActor] = []
var pickups: Array[DnaPickup] = []
var rooms: Array[Dictionary] = []
var active_room: Dictionary = {}
var room_index := 0
var run_seed := 12013
var dna := 0
var mutations_purchased := 0
var hazard_cooldown := 0.0
var door_open := false
var title_panel: Control
var menu_preview_sprite: TextureRect
var menu_preview_frames: Array[AtlasTexture] = []
var menu_preview_index := 0
var menu_preview_time := 0.0
var menu_character_label: Label
var menu_character_stats: Label
var hud_panel: PanelContainer
var reward_panel: Control
var loading_overlay: Control
var loading_progress := 0.0
var loading_segments: Array[ColorRect] = []
var loading_status: Label
var loading_logo: TextureRect
var loading_tip_label: Label
var loading_timer: Timer
var loading_started_at := 0
var loading_tip_index := 0
var pause_panel: Control
var end_panel: Control
var character_select: OptionButton
var seed_edit: LineEdit
var menu_error_label: Label
var hud_status: Label
var hud_room: Label
var hud_hint: Label
var reward_status: Label
var offered_mutations: Array[String] = []
var blood_sip_used := false
var mutation_buttons: Array[Button] = []
var blood_sip_button: Button
var continue_button: Button
var end_title: Label
var end_body: Label
var menu_music: AudioStreamPlayer
var boss_enemy: EnemyActorScript
var gradual_total := 0
var gradual_spawned := 0
var gradual_plan: Array[Dictionary] = []
var gradual_wave_index := 0
var gradual_wave_pending: Array[Dictionary] = []
var spawn_warnings: Array[Dictionary] = []
var gradual_spawn_timer := 0.0
var explosion_effects: Array[Dictionary] = []
var decor_marks: Array[Vector2] = []
var room_floor_texture: Texture2D
var room_collision_root: Node2D
var door_blocker: StaticBody2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_interface()
	menu_music = AudioStreamPlayer.new()
	menu_music.process_mode = Node.PROCESS_MODE_PAUSABLE
	if DisplayServer.get_name() != "headless":
		var menu_stream := load(MENU_MUSIC_PATH) as AudioStreamMP3
		if menu_stream == null:
			push_error("Could not load the menu soundtrack at %s." % MENU_MUSIC_PATH)
		else:
			menu_stream.loop = true
			menu_music.stream = menu_stream
	menu_music.volume_db = -12.0
	add_child(menu_music)
	if menu_music.stream != null:
		menu_music.play()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	if game_state != "paused":
		_update_explosion_effects(delta)
	if loading_overlay.visible:
		var elapsed := float(Time.get_ticks_msec() - loading_started_at) / 1000.0
		loading_progress = minf(elapsed / LOADING_DURATION * 100.0, 98.0)
		_update_loading_screen()
		return
	if game_state == "menu":
		_update_menu_preview(delta)
		return
	if game_state == "clear":
		_collect_dna()
		_check_door_entry()
		_update_hud()
		return
	if game_state == "reward":
		_collect_dna()
		_refresh_reward_buttons()
		_update_hud()
		return
	if game_state != "playing":
		return

	hazard_cooldown = maxf(hazard_cooldown - delta, 0.0)
	_update_gradual_spawning(delta)
	_collect_dna()
	_update_projectile_hits()
	_check_enemy_contact()
	_apply_environmental_damage()
	_update_hud()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if game_state == "paused":
			_resume_game()
		elif game_state == "playing":
			_show_pause()
	elif event.is_action_pressed("interact") and game_state == "reward":
		if player.global_position.distance_to(DOOR_POSITION) <= 48.0:
			_next_room()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)), Color("#100b10"))

	if game_state == "menu":
		return

	if room_floor_texture != null:
		draw_texture_rect(room_floor_texture, ARENA, false)
	draw_rect(Rect2(64.0, 100.0, 1152.0, 560.0), Color("#09080a"), false, 12.0)
	draw_rect(Rect2(76.0, 112.0, 1128.0, 536.0), Color("#63424a"), false, 2.0)
	for x in range(80, 1200, 72):
		draw_rect(Rect2(float(x), 102.0, 64.0, 8.0), Color("#302127"))
		draw_rect(Rect2(float(x + 4), 103.0, 56.0, 2.0), Color("#74505a"))
		draw_rect(Rect2(float(x), 650.0, 64.0, 8.0), Color("#302127"))
	for y in range(112, 650, 54):
		var offset := 0.0 if int(y / 54) % 2 == 0 else 27.0
		draw_rect(Rect2(66.0, float(y), 10.0, 46.0), Color("#302127"))
		draw_rect(Rect2(1204.0, float(y), 10.0, 46.0), Color("#302127"))
		draw_rect(Rect2(68.0, float(y + 2), 3.0, 42.0), Color("#74505a"))
		draw_rect(Rect2(1206.0, float(y + 2), 3.0, 42.0), Color("#74505a"))
	for mark in decor_marks:
		draw_rect(Rect2(mark.snapped(Vector2.ONE * 3.0), Vector2(3.0, 3.0)), Color("#873b42"))

	var obstacles: Array = active_room.get("obstacles", [])
	for obstacle_value in obstacles:
		var obstacle: Rect2 = obstacle_value
		draw_rect(obstacle.grow(6.0), Color("#09080a"))
		draw_rect(obstacle, Color("#241b20"))
		draw_rect(Rect2(obstacle.position, Vector2(obstacle.size.x, 8.0)), Color("#62414a"))
		for block_x in range(int(obstacle.position.x) + 4, int(obstacle.end.x) - 8, 24):
			draw_rect(Rect2(float(block_x), obstacle.position.y + 13.0, 20.0, 3.0), Color("#3d2c32"))
		for block_y in range(int(obstacle.position.y) + 20, int(obstacle.end.y) - 8, 24):
			draw_rect(Rect2(obstacle.position.x + 5.0, float(block_y), 18.0, 3.0), Color("#3d2c32"))

	var hazard: Vector2 = active_room.get("hazard", Vector2(-100.0, -100.0))
	var hazard_radius: float = active_room.get("hazard_radius", 0.0)
	if hazard_radius > 0.0:
		draw_circle(hazard, hazard_radius + 12.0, Color(0.61, 0.06, 0.12, 0.12))
		draw_circle(hazard, hazard_radius, Color(0.65, 0.06, 0.13, 0.28))
		draw_arc(hazard, hazard_radius, 0.0, TAU, 56, Color("#c43b4b"), 3.0, true)
		draw_arc(hazard, hazard_radius - 11.0, 0.0, TAU, 48, Color(0.88, 0.19, 0.28, 0.65), 1.5, true)
		for index in range(5):
			var angle := float(index) * TAU / 5.0
			draw_circle(hazard + Vector2.RIGHT.rotated(angle) * hazard_radius * 0.48, 4.0, Color(0.94, 0.2, 0.26, 0.7))

	for warning: Dictionary in spawn_warnings:
		var marker: Vector2 = warning["position"]
		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.012)
		draw_circle(marker, 30.0, Color(0.9, 0.1, 0.2, 0.12 + pulse * 0.12))
		draw_arc(marker, 28.0 + pulse * 6.0, 0.0, TAU, 28, Color("#ff5762"), 3.0, true)
		draw_line(marker - Vector2(10.0, 0.0), marker + Vector2(10.0, 0.0), Color("#ffd16b"), 2.0)
		draw_line(marker - Vector2(0.0, 10.0), marker + Vector2(0.0, 10.0), Color("#ffd16b"), 2.0)

	draw_rect(Rect2(598.0, 96.0, 84.0, 20.0), Color("#35151e"))
	draw_rect(Rect2(610.0, 96.0, 60.0, 22.0), Color("#100b10") if door_open else Color("#c44350"))
	var door_frame_color := Color("#ff6973") if door_open else Color("#a64a55")
	draw_line(Vector2(610.0, 96.0), Vector2(610.0, 116.0), door_frame_color, 3.0)
	draw_line(Vector2(670.0, 96.0), Vector2(670.0, 116.0), door_frame_color, 3.0)
	if door_open:
		draw_line(Vector2(614.0, 113.0), Vector2(666.0, 113.0), Color("#c44350"), 2.0)


func _make_room_floor_texture(seed_value: int) -> Texture2D:
	var image := Image.create(576, 280, false, Image.FORMAT_RGBA8)
	image.fill(Color("#21191b"))
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for y in range(0, 280, 18):
		var offset := 0 if int(y / 18) % 2 == 0 else 12
		for x in range(-12, 576, 24):
			var shade := random.randi_range(-5, 6)
			var tile := Rect2i(x + offset + 1, y + 1, 22, 16)
			image.fill_rect(tile, Color8(55 + shade, 38 + shade, 36 + shade))
			image.fill_rect(Rect2i(tile.position.x, tile.position.y, tile.size.x, 2), Color("#443035"))
			image.fill_rect(Rect2i(tile.position.x, tile.end.y - 2, tile.size.x, 2), Color("#2c2024"))
			for speck in range(3):
				var speck_x := x + offset + random.randi_range(3, 20)
				var speck_y := y + random.randi_range(4, 14)
				if speck_x >= 0 and speck_x < image.get_width() and speck_y >= 0 and speck_y < image.get_height():
					image.set_pixel(speck_x, speck_y, Color("#6a4b48"))

	for stain_index in range(17):
		var center_x := random.randi_range(12, 564)
		var center_y := random.randi_range(12, 268)
		var radius_x := random.randi_range(5, 22)
		var radius_y := random.randi_range(4, 15)
		for y in range(maxi(0, center_y - radius_y), mini(280, center_y + radius_y + 1)):
			for x in range(maxi(0, center_x - radius_x), mini(576, center_x + radius_x + 1)):
				var normalized := Vector2(float(x - center_x) / radius_x, float(y - center_y) / radius_y)
				if normalized.length_squared() <= random.randf_range(0.78, 1.12):
					image.set_pixel(x, y, Color("#4d2028"))
		for drop_index in range(4):
			var drop := Vector2i(center_x + random.randi_range(-30, 30), center_y + random.randi_range(-22, 22))
			if Rect2i(0, 0, 576, 280).has_point(drop):
				image.fill_rect(Rect2i(drop.x, drop.y, 2, 2), Color("#60252d"))

	return ImageTexture.create_from_image(image)


func _build_interface() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	_build_title_screen(root)

	hud_panel = PanelContainer.new()
	hud_panel.position = Vector2(18.0, 16.0)
	hud_panel.custom_minimum_size = Vector2(470.0, 100.0)
	hud_panel.size = Vector2(470.0, 100.0)
	hud_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.035, 0.025, 0.03, 0.9), Color("#63444a"), 2, 2))
	root.add_child(hud_panel)
	hud_panel.visible = false
	var hud_box := HBoxContainer.new()
	hud_box.add_theme_constant_override("separation", 10)
	hud_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_panel.add_child(hud_box)
	var portrait := TextureRect.new()
	portrait.name = "HudPortrait"
	var idle_start: Vector2i = PlayerActor.CHARACTER_ANIMATION_STARTS["idle"]
	portrait.texture = PlayerActor.atlas_frame(PlayerActor.CHARACTER_SHEET, PlayerActor.character_frame_region(idle_start, 0))
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(64.0, 76.0)
	hud_box.add_child(portrait)
	var hud_text := VBoxContainer.new()
	hud_text.add_theme_constant_override("separation", 1)
	hud_text.custom_minimum_size = Vector2(360.0, 68.0)
	hud_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_box.add_child(hud_text)
	hud_status = _make_label("♥ ♥ ♥", 22, Color("#e84b55"))
	hud_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_status.custom_minimum_size = Vector2(360.0, 34.0)
	hud_text.add_child(hud_status)
	hud_room = _make_label("DNA 00   |   ROOM 1 / 4", 13, Color("#eadbd2"))
	hud_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud_room.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_room.custom_minimum_size = Vector2(360.0, 24.0)
	hud_text.add_child(hud_room)

	var room_title := _make_label("", 20, Color("#f0d7cb"))
	room_title.name = "RoomTitle"
	room_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	room_title.position = Vector2(-250.0, 28.0)
	room_title.custom_minimum_size = Vector2(500.0, 30.0)
	root.add_child(room_title)
	room_title.visible = false

	hud_hint = _make_label("CLEAR THE ROOM", 14, Color("#d8b7b1"))
	hud_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hud_hint.position = Vector2(24.0, -38.0)
	hud_hint.custom_minimum_size = Vector2(900.0, 22.0)
	hud_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	root.add_child(hud_hint)
	hud_hint.visible = false

	reward_panel = _make_center_panel(root, Vector2(680.0, 600.0))
	var reward_box := reward_panel.get_child(1).get_child(0).get_child(0) as VBoxContainer
	reward_box.add_child(_make_label("ROOM CLEARED", 28, Color("#f4d8d0")))
	reward_box.add_child(_make_label("The infection offers 3 mutations. DNA carries between rooms.", 15, Color("#c9a9a8")))
	reward_status = _make_label("DNA: 00  |  MUTATION SLOTS: 0 / 2", 15, Color("#e8bf9a"))
	reward_box.add_child(reward_status)
	mutation_buttons.clear()
	for index in range(REWARD_OFFER_COUNT):
		var mutation_button := _make_button("", 15)
		mutation_button.custom_minimum_size = Vector2(0.0, 78.0)
		mutation_button.pressed.connect(_on_mutation_button_pressed.bind(index))
		reward_box.add_child(mutation_button)
		mutation_buttons.append(mutation_button)
	blood_sip_button = _make_button("", 15)
	blood_sip_button.custom_minimum_size = Vector2(0.0, 78.0)
	blood_sip_button.pressed.connect(_purchase_blood_sip)
	reward_box.add_child(blood_sip_button)
	reward_box.add_child(_make_label("Mutation slots: 2 per run. Blood Sip: once per room.", 13, Color("#b5989b")))
	continue_button = _make_button("CONTINUE  (E)", 18)
	continue_button.pressed.connect(_next_room)
	reward_box.add_child(continue_button)
	reward_panel.visible = false

	pause_panel = _make_center_panel(root, Vector2(460.0, 260.0))
	var pause_box := pause_panel.get_child(1).get_child(0).get_child(0) as VBoxContainer
	pause_box.add_child(_make_label("PAUSED", 30, Color("#f4d8d0")))
	var resume_button := _make_button("RESUME", 18)
	resume_button.pressed.connect(_resume_game)
	pause_box.add_child(resume_button)
	var pause_menu_button := _make_button("RETURN TO TITLE", 16)
	pause_menu_button.pressed.connect(_return_to_menu)
	pause_box.add_child(pause_menu_button)
	pause_panel.visible = false
	pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS

	end_panel = _make_center_panel(root, Vector2(550.0, 340.0))
	var end_box := end_panel.get_child(1).get_child(0).get_child(0) as VBoxContainer
	end_title = _make_label("RUN ENDED", 32, Color("#f4d8d0"))
	end_box.add_child(end_title)
	end_body = _make_label("", 16, Color("#c9a9a8"))
	end_box.add_child(end_body)
	var retry_button := _make_button("TRY AGAIN", 18)
	retry_button.pressed.connect(_start_run)
	end_box.add_child(retry_button)
	var title_button := _make_button("RETURN TO TITLE", 16)
	title_button.pressed.connect(_return_to_menu)
	end_box.add_child(title_button)
	end_panel.visible = false

	loading_overlay = Control.new()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(loading_overlay)
	var loading_background := TextureRect.new()
	loading_background.texture = _make_loading_backdrop()
	loading_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_background.stretch_mode = TextureRect.STRETCH_SCALE
	loading_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(loading_background)
	var loading_tint := ColorRect.new()
	loading_tint.color = Color(0.025, 0.004, 0.009, 0.36)
	loading_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(loading_tint)
	var loading_center := CenterContainer.new()
	loading_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(loading_center)
	var loading_panel := PanelContainer.new()
	loading_panel.custom_minimum_size = Vector2(880.0, 590.0)
	loading_panel.add_theme_stylebox_override("panel", _stylebox(Color("#0d0708"), Color("#5a3a38"), 1, 0))
	loading_center.add_child(loading_panel)
	var loading_box := VBoxContainer.new()
	loading_box.add_theme_constant_override("separation", 6)
	loading_panel.add_child(loading_box)
	loading_logo = TextureRect.new()
	loading_logo.name = "BloodBoundLogo"
	loading_logo.texture = preload("res://assets/loading/blood_bound_logo.png")
	loading_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	loading_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	loading_logo.custom_minimum_size = Vector2(600.0, 360.0)
	loading_box.add_child(loading_logo)
	loading_tip_index = posmod(run_seed, LOADING_TIPS.size())
	loading_box.add_child(_make_label("- TIP -", 18, Color("#ff5660")))
	loading_tip_label = _make_label(LOADING_TIPS[loading_tip_index], 22, Color("#f4e8de"))
	loading_tip_label.name = "LoadingTip"
	loading_box.add_child(loading_tip_label)
	var loading_frame := PanelContainer.new()
	loading_frame.custom_minimum_size = Vector2(820.0, 72.0)
	loading_frame.add_theme_stylebox_override("panel", _stylebox(Color("#e3d2c4"), Color("#000000"), 8, 2))
	loading_box.add_child(loading_frame)
	var loading_track := PanelContainer.new()
	loading_track.add_theme_stylebox_override("panel", _stylebox(Color("#14070a"), Color("#5a3a38"), 2, 2))
	loading_frame.add_child(loading_track)
	var loading_segment_row := HBoxContainer.new()
	loading_segment_row.add_theme_constant_override("separation", 5)
	loading_track.add_child(loading_segment_row)
	for index in range(32):
		var segment := ColorRect.new()
		segment.custom_minimum_size = Vector2(17.0, 38.0)
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		loading_segment_row.add_child(segment)
		loading_segments.append(segment)
	loading_status = _make_label("INFECTING... 0%", 22, Color("#f4e8de"))
	loading_box.add_child(loading_status)
	loading_overlay.visible = false
	loading_timer = Timer.new()
	loading_timer.one_shot = true
	loading_timer.wait_time = LOADING_DURATION
	loading_timer.timeout.connect(_finish_loading_screen)
	add_child(loading_timer)


func _build_title_screen(parent: Control) -> void:
	title_panel = Control.new()
	title_panel.name = "TitlePanel"
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(title_panel)

	var background := TextureRect.new()
	background.name = "HomeBackground"
	background.texture = MENU_BACKGROUND
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_panel.add_child(background)

	var hotspots := Control.new()
	hotspots.name = "MenuHotspots"
	hotspots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hotspots.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_panel.add_child(hotspots)
	var play_hotspot := _make_menu_hotspot("PlayHotspot", MENU_PLAY_HOTSPOT)
	play_hotspot.pressed.connect(_start_run)
	hotspots.add_child(play_hotspot)
	var characters_hotspot := _make_menu_hotspot("CharactersHotspot", MENU_CHARACTERS_HOTSPOT)
	characters_hotspot.pressed.connect(_cycle_character)
	hotspots.add_child(characters_hotspot)

	var side_margin := MarginContainer.new()
	side_margin.name = "MenuSidePanel"
	side_margin.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	side_margin.offset_left = -370.0
	side_margin.offset_right = -16.0
	side_margin.offset_top = 18.0
	side_margin.offset_bottom = 706.0
	title_panel.add_child(side_margin)

	var side_box := VBoxContainer.new()
	side_box.name = "MenuSideBox"
	side_box.add_theme_constant_override("separation", 10)
	side_margin.add_child(side_box)

	var seed_card := PanelContainer.new()
	seed_card.name = "SeedCard"
	seed_card.custom_minimum_size = Vector2(288.0, 154.0)
	seed_card.size_flags_horizontal = Control.SIZE_SHRINK_END
	seed_card.add_theme_stylebox_override("panel", _stylebox(Color(0.03, 0.008, 0.012, 0.9), Color("#7b3b47"), 2, 10))
	side_box.add_child(seed_card)
	var seed_box := VBoxContainer.new()
	seed_box.add_theme_constant_override("separation", 5)
	seed_card.add_child(seed_box)
	seed_box.add_child(_make_label("RUN SEED", 18, Color("#f4d8d0")))
	seed_box.add_child(_make_label("Same seed = same room order", 12, Color("#c39395")))
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 8)
	seed_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_box.add_child(seed_row)
	seed_edit = LineEdit.new()
	seed_edit.name = "SeedEdit"
	seed_edit.text = str(run_seed)
	seed_edit.placeholder_text = "Whole number"
	seed_edit.custom_minimum_size.y = 42.0
	seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_edit.add_theme_color_override("font_color", Color("#f5e4d7"))
	seed_edit.add_theme_color_override("font_placeholder_color", Color("#876c71"))
	seed_edit.add_theme_stylebox_override("normal", _stylebox(Color("#170f15"), Color("#57303b"), 2, 5))
	seed_edit.add_theme_stylebox_override("focus", _stylebox(Color("#1b1118"), Color("#c84a57"), 2, 5))
	seed_edit.text_submitted.connect(_on_seed_submitted)
	seed_row.add_child(seed_edit)
	var randomize_button := _make_button("RANDOM", 12)
	randomize_button.name = "SeedRandomizeButton"
	randomize_button.custom_minimum_size = Vector2(84.0, 42.0)
	randomize_button.pressed.connect(_randomize_seed)
	seed_row.add_child(randomize_button)
	menu_error_label = _make_label("", 12, Color("#ff8c91"))
	menu_error_label.name = "MenuErrorLabel"
	menu_error_label.custom_minimum_size = Vector2(0.0, 18.0)
	seed_box.add_child(menu_error_label)

	var preview_box := VBoxContainer.new()
	preview_box.name = "PreviewCard"
	preview_box.add_theme_constant_override("separation", 2)
	preview_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	side_box.add_child(preview_box)
	menu_character_label = _make_label("THE FUSED", 23, Color("#f4d8d0"))
	menu_character_label.name = "PreviewCharacterName"
	preview_box.add_child(menu_character_label)
	menu_character_stats = _make_label("3 HEARTS  |  TEARS OF BLOOD", 12, Color("#d3b5b2"))
	menu_character_stats.name = "PreviewCharacterStats"
	preview_box.add_child(menu_character_stats)

	var stage := Control.new()
	stage.name = "PreviewStage"
	stage.custom_minimum_size = Vector2(354.0, 412.0)
	preview_box.add_child(stage)

	var shadow := Panel.new()
	shadow.name = "PreviewShadow"
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.position = Vector2(27.0, 356.0)
	shadow.size = Vector2(300.0, 42.0)
	shadow.add_theme_stylebox_override("panel", _stylebox(Color(0.0, 0.0, 0.0, 0.38), Color(0.0, 0.0, 0.0, 0.0), 0, 999))
	stage.add_child(shadow)

	var pedestal := Panel.new()
	pedestal.name = "PreviewPedestal"
	pedestal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pedestal.position = Vector2(77.0, 366.0)
	pedestal.size = Vector2(200.0, 28.0)
	pedestal.add_theme_stylebox_override("panel", _stylebox(Color(0.035, 0.008, 0.012, 0.9), Color(0.65, 0.2, 0.23, 0.65), 1, 999))
	stage.add_child(pedestal)

	var preview_center := CenterContainer.new()
	preview_center.name = "PreviewCenter"
	preview_center.position = Vector2(9.0, 0.0)
	preview_center.size = Vector2(336.0, 378.0)
	preview_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(preview_center)
	menu_preview_sprite = TextureRect.new()
	menu_preview_sprite.name = "PreviewCharacter"
	menu_preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	menu_preview_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	menu_preview_sprite.custom_minimum_size = HOME_PREVIEW_DISPLAY_SIZE
	menu_preview_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_center.add_child(menu_preview_sprite)

	preview_box.add_child(_make_label("CLICK PLAY TO DESCEND  |  CHARACTERS TO SWITCH", 11, Color("#b5989b")))

	menu_preview_frames.clear()
	for frame_index in range(HOME_PREVIEW_FRAME_COUNT):
		var column := frame_index % HOME_PREVIEW_FRAME_COLUMNS
		var row := frame_index / HOME_PREVIEW_FRAME_COLUMNS
		var frame_position := Vector2(float(column), float(row)) * HOME_PREVIEW_FRAME_SIZE
		menu_preview_frames.append(PlayerActor.atlas_frame(HOME_PREVIEW_SHEET, Rect2(frame_position, HOME_PREVIEW_FRAME_SIZE)))
	menu_preview_index = 0
	menu_preview_time = 0.0
	if not menu_preview_frames.is_empty():
		menu_preview_sprite.texture = menu_preview_frames[0]

	character_select = OptionButton.new()
	character_select.name = "CharacterSelect"
	character_select.add_item("THE FUSED  |  3 hearts  |  Tears of Blood", 0)
	character_select.add_item("THE RIPPER  |  2 hearts  |  Spine Sword Chainsaw", 1)
	character_select.custom_minimum_size.y = 46.0
	_style_option(character_select)
	character_select.visible = false
	character_select.item_selected.connect(_on_character_selected)
	title_panel.add_child(character_select)
	_sync_menu_selection()


func _make_menu_hotspot(node_name: String, bounds: Rect2) -> Button:
	var hotspot := Button.new()
	hotspot.name = node_name
	hotspot.position = bounds.position
	hotspot.size = bounds.size
	hotspot.focus_mode = Control.FOCUS_NONE
	hotspot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hotspot.add_theme_stylebox_override("normal", _stylebox(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 8))
	hotspot.add_theme_stylebox_override("hover", _stylebox(Color(0.35, 0.03, 0.05, 0.16), Color("#e15a62"), 2, 8))
	hotspot.add_theme_stylebox_override("pressed", _stylebox(Color(0.2, 0.02, 0.03, 0.28), Color("#ff7a80"), 2, 8))
	hotspot.add_theme_stylebox_override("focus", _stylebox(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 8))
	return hotspot


func _on_seed_submitted(_new_text: String) -> void:
	_start_run()


func _randomize_seed() -> void:
	seed_edit.text = str(randi_range(1, 999999))
	menu_error_label.text = ""


func _cycle_character() -> void:
	character_select.select((character_select.get_selected_id() + 1) % character_select.item_count)
	_sync_menu_selection()


func _on_character_selected(_index: int) -> void:
	_sync_menu_selection()


func _sync_menu_selection() -> void:
	if character_select == null:
		return
	var is_ripper := character_select.get_selected_id() == 1
	if menu_character_label != null:
		menu_character_label.text = "THE RIPPER" if is_ripper else "THE FUSED"
	if menu_character_stats != null:
		menu_character_stats.text = "2 HEARTS  |  SPINE SWORD CHAINSAW" if is_ripper else "3 HEARTS  |  TEARS OF BLOOD"
	if menu_preview_sprite != null:
		menu_preview_sprite.modulate = MENU_PREVIEW_TINT if is_ripper else Color.WHITE


func _update_menu_preview(delta: float) -> void:
	if game_state != "menu" or menu_preview_frames.is_empty() or menu_preview_sprite == null:
		return
	menu_preview_time += delta
	var frame_index := int(menu_preview_time * HOME_PREVIEW_FPS) % menu_preview_frames.size()
	if frame_index != menu_preview_index:
		menu_preview_index = frame_index
		menu_preview_sprite.texture = menu_preview_frames[menu_preview_index]


func _make_loading_backdrop() -> Texture2D:
	var image := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	image.fill(Color("#0d0708"))
	var random := RandomNumberGenerator.new()
	random.seed = 73421
	for row in range(15):
		var offset := 40 if row % 2 == 1 else 0
		for column in range(-1, 17):
			var tile_x := column * 80 + offset
			var tile_y := row * 48
			var shade := random.randi_range(0, 12)
			var tile_color := Color8(20 + shade, 8 + int(shade * 0.4), 9 + int(shade * 0.4))
			image.fill_rect(Rect2i(tile_x + 2, tile_y + 2, 76, 44), tile_color)
			image.fill_rect(Rect2i(tile_x + 2, tile_y + 2, 76, 3), Color("#302023"))
			image.fill_rect(Rect2i(tile_x + 2, tile_y + 42, 76, 4), Color("#090607"))
			for speck in range(5):
				var speckle := Vector2i(
					tile_x + random.randi_range(4, 73),
					tile_y + random.randi_range(5, 39)
				)
				if speckle.x >= 0 and speckle.x < 1280:
					image.set_pixel(speckle.x, speckle.y, Color("#301116"))
	return ImageTexture.create_from_image(image)


func _make_center_panel(parent: Control, size: Vector2) -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(overlay)

	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.015, 0.03, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = size
	panel.add_theme_stylebox_override("panel", _stylebox(Color("#1a1017"), Color("#7b3b47"), 2, 8))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.add_theme_constant_override("margin_left", 28)
	box.add_theme_constant_override("margin_right", 28)
	box.add_theme_constant_override("margin_top", 22)
	box.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(box)

	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	return overlay


func _make_label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("#080609"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _make_spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer


func _make_button(text: String, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 46.0)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color("#f5e4d7"))
	button.add_theme_color_override("font_hover_color", Color("#fff6e8"))
	button.add_theme_color_override("font_disabled_color", Color("#806f73"))
	button.add_theme_stylebox_override("normal", _stylebox(Color("#5d202c"), Color("#b94a57"), 1, 5))
	button.add_theme_stylebox_override("hover", _stylebox(Color("#852d3b"), Color("#f07079"), 2, 5))
	button.add_theme_stylebox_override("pressed", _stylebox(Color("#37141e"), Color("#d85a66"), 2, 5))
	button.add_theme_stylebox_override("disabled", _stylebox(Color("#26161d"), Color("#49313a"), 1, 5))
	return button


func _style_option(option: OptionButton) -> void:
	option.add_theme_font_size_override("font_size", 15)
	option.add_theme_color_override("font_color", Color("#f5e4d7"))
	option.add_theme_stylebox_override("normal", _stylebox(Color("#25151d"), Color("#70414b"), 1, 5))
	option.add_theme_stylebox_override("hover", _stylebox(Color("#331b24"), Color("#b94a57"), 1, 5))


func _stylebox(background: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _start_run() -> void:
	if not seed_edit.text.strip_edges().is_valid_int():
		menu_error_label.text = "Seed must be a whole number."
		return

	get_tree().paused = false
	run_seed = seed_edit.text.strip_edges().to_int()
	dna = 0
	mutations_purchased = 0
	offered_mutations.clear()
	blood_sip_used = false
	rooms = RoomLayouts.for_seed(run_seed)
	room_index = 0
	game_state = "playing"
	menu_error_label.text = ""
	title_panel.visible = false
	reward_panel.visible = false
	pause_panel.visible = false
	end_panel.visible = false
	hud_panel.visible = true
	menu_music.stop()
	_reset_gradual_spawning()
	_clear_entities()

	if player == null or not is_instance_valid(player):
		player = PlayerActor.new()
		player.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(player)
		player.shot_requested.connect(_on_player_shot)
		player.melee_requested.connect(_on_player_melee)
		player.health_changed.connect(_on_player_health_changed)
		player.died.connect(_on_player_died)
	else:
		player.configure("The Fused")
		player.spread_mutation = false
		player.leech_mutation = false

	var selected := character_select.get_selected_id()
	player.configure("The Ripper" if selected == 1 else "The Fused")
	player.spread_mutation = false
	player.leech_mutation = false
	player.health_changed.emit(player.health, player.maximum_health)
	_load_room(0)
	_show_loading_screen()


func _return_to_menu() -> void:
	get_tree().paused = false
	game_state = "menu"
	_reset_gradual_spawning()
	_clear_entities()
	if is_instance_valid(player):
		player.queue_free()
	player = null
	if is_instance_valid(room_collision_root):
		room_collision_root.queue_free()
	room_collision_root = null
	door_blocker = null
	door_open = false
	hud_panel.visible = false
	reward_panel.visible = false
	pause_panel.visible = false
	end_panel.visible = false
	title_panel.visible = true
	menu_error_label.text = ""
	menu_preview_index = 0
	menu_preview_time = 0.0
	if menu_preview_sprite != null and not menu_preview_frames.is_empty():
		menu_preview_sprite.texture = menu_preview_frames[0]
	_sync_menu_selection()
	var room_title := get_node_or_null("CanvasLayer/Control/RoomTitle") as Label
	if room_title != null:
		room_title.visible = false
	hud_hint.visible = false
	if menu_music.stream != null:
		menu_music.play()
	queue_redraw()


func _load_room(index: int) -> void:
	if index > 0:
		for pickup in pickups.duplicate():
			if is_instance_valid(pickup):
				dna += pickup.value
				pickup.queue_free()
		pickups.clear()
		for projectile in projectiles:
			if is_instance_valid(projectile):
				projectile.queue_free()
		projectiles.clear()
	room_index = index
	active_room = rooms[room_index]
	_reset_gradual_spawning()
	room_floor_texture = _make_room_floor_texture(run_seed ^ ((room_index + 1) * 7919))
	door_open = false
	_build_room_collision()
	hazard_cooldown = 0.0
	boss_enemy = null
	decor_marks.clear()
	var visual_rng := RandomNumberGenerator.new()
	visual_rng.seed = run_seed ^ ((room_index + 1) * 7919)
	for unused_index in range(42):
		decor_marks.append(Vector2(visual_rng.randf_range(92.0, 1188.0), visual_rng.randf_range(120.0, 645.0)))

	player.global_position = Vector2(640.0, 580.0)
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	for spawn: Dictionary in active_room.get("enemies", []):
		var spawn_kind := str(spawn.get("kind", "stalker"))
		if _is_gradual_room() and spawn_kind != "guardian":
			continue
		_spawn_enemy(spawn_kind, str(spawn.get("model", "")), spawn.get("position", Vector2(640.0, 240.0)))
	_start_gradual_spawning()

	var room_title := get_node_or_null("CanvasLayer/Control/RoomTitle") as Label
	if room_title != null:
		room_title.text = str(active_room.get("name", "UNKNOWN ROOM"))
		room_title.visible = true
	hud_hint.visible = true
	_update_hud()
	queue_redraw()


func _spawn_enemy(kind: String, model: String, spawn_position: Vector2, as_minion: bool = false) -> EnemyActorScript:
	var enemy := EnemyScene.instantiate() as EnemyActorScript
	enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
	enemy.configure(kind, player, model)
	enemy.set_room_obstacles(active_room.get("obstacles", []))
	enemy.is_minion = as_minion
	enemy.global_position = spawn_position
	enemy.fire_requested.connect(_on_enemy_fire)
	enemy.minions_requested.connect(_on_boss_minions_requested)
	enemy.explosion_requested.connect(_on_enemy_explosion)
	enemy.defeated.connect(_on_enemy_defeated)
	enemy.health_changed.connect(_on_enemy_health_changed)
	add_child(enemy)
	enemies.append(enemy)
	if enemy.is_boss:
		boss_enemy = enemy
	return enemy


func _is_gradual_room() -> bool:
	return GRADUAL_ROOM_COUNTS.has(room_index)


func _reset_gradual_spawning() -> void:
	gradual_total = 0
	gradual_spawned = 0
	gradual_plan.clear()
	gradual_wave_index = 0
	gradual_wave_pending.clear()
	spawn_warnings.clear()
	gradual_spawn_timer = 0.0


func _start_gradual_spawning() -> void:
	if not _is_gradual_room():
		return
	gradual_total = int(GRADUAL_ROOM_COUNTS[room_index])
	gradual_plan = _build_gradual_plan(room_index)
	gradual_spawn_timer = float(gradual_plan[0]["delay"]) if not gradual_plan.is_empty() else 0.0


func _build_gradual_plan(index: int) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	var remaining: int = int(GRADUAL_ROOM_COUNTS.get(index, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed ^ ((index + 1) * GRADUAL_SPAWN_SEED_SALT)
	while remaining > 0:
		var batch := mini(rng.randi_range(GRADUAL_SPAWN_BATCH_MIN, GRADUAL_SPAWN_BATCH_MAX), remaining)
		var wave: Array[Dictionary] = []
		for unused_index in range(batch):
			wave.append({
				"model": GRADUAL_SPAWN_MODELS[rng.randi_range(0, GRADUAL_SPAWN_MODELS.size() - 1)],
				"corner_index": rng.randi_range(0, GRADUAL_SPAWN_CORNERS.size() - 1)
			})
		plan.append({
			"delay": rng.randf_range(GRADUAL_SPAWN_INTERVAL_MIN, GRADUAL_SPAWN_INTERVAL_MAX),
			"enemies": wave
		})
		remaining -= batch
	return plan


func _update_gradual_spawning(delta: float) -> void:
	if not _is_gradual_room() or game_state != "playing" or loading_overlay.visible:
		return
	for index in range(spawn_warnings.size() - 1, -1, -1):
		var warning: Dictionary = spawn_warnings[index]
		warning["time_left"] = float(warning["time_left"]) - delta
		if float(warning["time_left"]) > 0.0:
			continue
		var marker: Vector2 = warning["position"]
		if not _is_spawn_position_safe(marker):
			var retry_index := _resolve_spawn_corner_index(int(warning["corner_index"]))
			if retry_index < 0:
				warning["time_left"] = GRADUAL_SPAWN_WARNING_TIME
				continue
			marker = GRADUAL_SPAWN_CORNERS[retry_index]
			warning["corner_index"] = retry_index
			warning["position"] = marker
		_spawn_enemy("stalker", str(warning["model"]), marker)
		gradual_spawned += 1
		spawn_warnings.remove_at(index)
	var available := GRADUAL_SPAWN_CAP - _living_regular_count() - spawn_warnings.size()
	if gradual_wave_pending.is_empty() and gradual_wave_index < gradual_plan.size() and available > 0:
		gradual_spawn_timer = maxf(gradual_spawn_timer - delta, 0.0)
		if gradual_spawn_timer <= 0.0:
			var wave: Dictionary = gradual_plan[gradual_wave_index]
			for enemy_data: Dictionary in wave["enemies"]:
				gradual_wave_pending.append(enemy_data.duplicate())
			gradual_wave_index += 1
			gradual_spawn_timer = float(gradual_plan[gradual_wave_index]["delay"]) if gradual_wave_index < gradual_plan.size() else 0.0
	while not gradual_wave_pending.is_empty() and available > 0:
		var next_enemy: Dictionary = gradual_wave_pending[0]
		var resolved_index := _resolve_spawn_corner_index(int(next_enemy["corner_index"]))
		if resolved_index < 0:
			break
		gradual_wave_pending.remove_at(0)
		var marker: Vector2 = GRADUAL_SPAWN_CORNERS[resolved_index]
		spawn_warnings.append({
			"position": marker,
			"model": next_enemy["model"],
			"corner_index": resolved_index,
			"time_left": GRADUAL_SPAWN_WARNING_TIME
		})
		available -= 1
	if not spawn_warnings.is_empty() or not gradual_wave_pending.is_empty():
		queue_redraw()


func _living_regular_count() -> int:
	var count := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.defeated_once and not enemy.is_boss and not enemy.is_minion:
			count += 1
	return count


func _resolve_spawn_corner_index(corner_index: int) -> int:
	for offset in range(GRADUAL_SPAWN_CORNERS.size()):
		var candidate_index := posmod(corner_index + offset, GRADUAL_SPAWN_CORNERS.size())
		var candidate: Vector2 = GRADUAL_SPAWN_CORNERS[candidate_index]
		if _is_spawn_position_safe(candidate):
			return candidate_index
	return -1


func _is_spawn_position_safe(spawn_position: Vector2) -> bool:
	if spawn_position.x < 80.0 + GRADUAL_SPAWN_OBSTACLE_MARGIN or spawn_position.x > 1200.0 - GRADUAL_SPAWN_OBSTACLE_MARGIN:
		return false
	if spawn_position.y < 116.0 + GRADUAL_SPAWN_OBSTACLE_MARGIN or spawn_position.y > 644.0 - GRADUAL_SPAWN_OBSTACLE_MARGIN:
		return false
	for obstacle_value in active_room.get("obstacles", []):
		var obstacle: Rect2 = obstacle_value
		if obstacle.grow(GRADUAL_SPAWN_OBSTACLE_MARGIN).has_point(spawn_position):
			return false
	if is_instance_valid(player) and spawn_position.distance_to(player.global_position) < GRADUAL_SPAWN_PLAYER_CLEARANCE:
		return false
	return true


func _gradual_spawns_complete() -> bool:
	return gradual_spawned >= gradual_total and spawn_warnings.is_empty() and gradual_wave_pending.is_empty() and gradual_wave_index >= gradual_plan.size()


func _enemies_left() -> int:
	var count := 0
	if _is_gradual_room():
		count += maxi(gradual_total - gradual_spawned, 0)
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.defeated_once and not enemy.is_minion:
				count += 1
	else:
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.defeated_once:
				count += 1
	return count


func _room_clear_condition_met() -> bool:
	if _is_gradual_room():
		if not _gradual_spawns_complete():
			return false
		if _living_regular_count() > 0:
			return false
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.defeated_once and enemy.is_boss:
				return false
		return true
	return enemies.is_empty()


func _check_room_clear() -> void:
	if game_state != "playing" or not _room_clear_condition_met():
		return
	if room_index + 1 >= rooms.size():
		_finish_boss_room()
	else:
		_unlock_door()


func _finish_boss_room() -> void:
	game_state = "victory"
	if is_instance_valid(player):
		player.set_physics_process(false)
	for projectile in projectiles:
		if is_instance_valid(projectile):
			projectile.queue_free()
	projectiles.clear()
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	reward_panel.visible = false
	_show_end_screen(true)


func _remove_flix_minions() -> void:
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and enemy.is_minion:
			enemies.erase(enemy)
			enemy.queue_free()


func _clear_entities() -> void:
	for entity in enemies:
		if is_instance_valid(entity):
			entity.queue_free()
	enemies.clear()
	for projectile in projectiles:
		if is_instance_valid(projectile):
			projectile.queue_free()
	projectiles.clear()
	for pickup in pickups:
		if is_instance_valid(pickup):
			pickup.queue_free()
	pickups.clear()
	for effect: Dictionary in explosion_effects:
		var sprite := effect.get("sprite") as Sprite2D
		if is_instance_valid(sprite):
			sprite.queue_free()
	explosion_effects.clear()


func _build_room_collision() -> void:
	if is_instance_valid(room_collision_root):
		room_collision_root.queue_free()
	room_collision_root = Node2D.new()
	room_collision_root.name = "RoomCollision"
	add_child(room_collision_root)
	_add_solid_rect(Rect2(64.0, 100.0, 534.0, 16.0))
	_add_solid_rect(Rect2(682.0, 100.0, 534.0, 16.0))
	_add_solid_rect(Rect2(64.0, 100.0, 16.0, 560.0))
	_add_solid_rect(Rect2(1200.0, 100.0, 16.0, 560.0))
	_add_solid_rect(Rect2(64.0, 644.0, 1152.0, 16.0))
	for obstacle_value in active_room.get("obstacles", []):
		_add_solid_rect(obstacle_value)
	door_blocker = _create_solid_rect(Rect2(598.0, 100.0, 84.0, 16.0))


func _add_solid_rect(rectangle: Rect2) -> void:
	_create_solid_rect(rectangle)


func _create_solid_rect(rectangle: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	body.position = rectangle.get_center()
	var collision_shape := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rectangle.size
	collision_shape.shape = shape
	body.add_child(collision_shape)
	room_collision_root.add_child(body)
	return body


func _show_loading_screen() -> void:
	loading_progress = 0.0
	loading_tip_index = posmod(run_seed + room_index, LOADING_TIPS.size())
	loading_tip_label.text = LOADING_TIPS[loading_tip_index]
	_update_loading_screen()
	loading_started_at = Time.get_ticks_msec()
	loading_overlay.visible = true
	loading_logo.pivot_offset = loading_logo.custom_minimum_size * 0.5
	loading_timer.start()
	if is_instance_valid(player):
		player.set_physics_process(false)
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)


func _finish_loading_screen() -> void:
	loading_progress = 100.0
	_update_loading_screen()
	loading_overlay.visible = false
	if game_state == "playing":
		if is_instance_valid(player):
			player.set_physics_process(true)
		for enemy in enemies:
			if is_instance_valid(enemy):
				enemy.set_physics_process(true)


func _update_loading_screen() -> void:
	var complete_segments := int(loading_progress / 100.0 * loading_segments.size())
	for index in range(loading_segments.size()):
		var segment := loading_segments[index]
		if index < complete_segments:
			segment.color = Color("#c8101f")
		elif index == complete_segments and loading_progress < 100.0:
			var pulse := 0.45 + 0.35 * sin(float(Time.get_ticks_msec()) * 0.013)
			segment.color = Color(1.0, 0.35, 0.39, pulse)
		else:
			segment.color = Color("#2a1216")
	var percent := clampi(roundi(loading_progress), 0, 100)
	loading_status.text = "THE INFECTION IS READY" if percent >= 100 else "INFECTING%s  %d%%" % [".".repeat(1 + int(percent / 12.0) % 3), percent]
	loading_logo.scale = Vector2.ONE * (1.0 + 0.018 * pow(maxf(0.0, sin(float(Time.get_ticks_msec()) * 0.0042)), 8.0))


func _on_player_shot(origin: Vector2, directions: Array[Vector2], damage: float, color: Color, piercing: bool) -> void:
	var shot_damage := damage
	for direction in directions:
		_spawn_projectile(origin, direction, 320.0, shot_damage, "player", color, piercing)


func _on_enemy_fire(origin: Vector2, directions: Array[Vector2], damage: float, speed: float) -> void:
	for direction in directions:
		_spawn_projectile(origin, direction, speed, damage, "enemy", Color("#b9c9b3"), false)


func _on_boss_minions_requested(positions: Array[Vector2]) -> void:
	var living_minions := 0
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.is_minion and not enemy.defeated_once:
			living_minions += 1
	for position in positions:
		if living_minions >= 4:
			return
		_spawn_enemy("stalker", "slime", position, true)
		living_minions += 1


func _on_enemy_explosion(center: Vector2, radius: float, damage: int, source: Node2D) -> void:
	_spawn_explosion_effect(center, radius)
	if is_instance_valid(player) and center.distance_to(player.global_position) <= radius + 13.0:
		player.take_damage(damage)
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and enemy != source and not enemy.defeated_once and enemy.can_take_damage and center.distance_to(enemy.global_position) <= radius + enemy.hit_radius:
			enemy.take_damage(float(damage))


func _spawn_explosion_effect(center: Vector2, radius: float) -> void:
	var sprite := Sprite2D.new()
	sprite.name = "BombExplosion"
	sprite.texture = BOMB_SQUAD_EXPLOSION_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = BOMB_SQUAD_EXPLOSION_FRAMES[0]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var peak_size := 1.0
	for frame: Rect2 in BOMB_SQUAD_EXPLOSION_FRAMES:
		peak_size = maxf(peak_size, maxf(frame.size.x, frame.size.y))
	sprite.scale = Vector2.ONE * (radius * 2.0 / peak_size)
	add_child(sprite)
	sprite.global_position = center
	explosion_effects.append({"sprite": sprite, "elapsed": 0.0})


func _update_explosion_effects(delta: float) -> void:
	for index in range(explosion_effects.size() - 1, -1, -1):
		var effect: Dictionary = explosion_effects[index]
		var sprite := effect["sprite"] as Sprite2D
		if not is_instance_valid(sprite):
			explosion_effects.remove_at(index)
			continue
		effect["elapsed"] = float(effect["elapsed"]) + delta
		var frame_index := int(float(effect["elapsed"]) * BOMB_SQUAD_EXPLOSION_FPS)
		if frame_index >= BOMB_SQUAD_EXPLOSION_FRAMES.size():
			sprite.queue_free()
			explosion_effects.remove_at(index)
		else:
			sprite.region_rect = BOMB_SQUAD_EXPLOSION_FRAMES[frame_index]


func _spawn_projectile(origin: Vector2, direction: Vector2, speed: float, damage: float, faction: String, color: Color, piercing: bool) -> void:
	var projectile := ProjectileActor.new()
	projectile.process_mode = Node.PROCESS_MODE_PAUSABLE
	projectile.configure(direction, speed, damage, faction, color, piercing)
	projectile.global_position = origin
	add_child(projectile)
	projectiles.append(projectile)


func _on_player_melee(center: Vector2, direction: Vector2, damage: float, reach: float) -> void:
	for enemy: EnemyActorScript in enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.defeated_once or not enemy.can_take_damage:
			continue
		var to_enemy := enemy.global_position - center
		var facing := to_enemy.normalized() if to_enemy.length_squared() > 0.001 else direction
		if to_enemy.length() <= reach + enemy.hit_radius and facing.dot(direction) > -0.15:
			enemy.take_damage(damage)


func _on_enemy_defeated(enemy: Node2D, dna_value: int) -> void:
	var was_boss := enemy == boss_enemy
	var death_position := enemy.global_position
	if enemy is EnemyActorScript:
		enemies.erase(enemy)
	if is_instance_valid(enemy):
		enemy.queue_free()
	if was_boss:
		boss_enemy = null
		dna += dna_value
		_remove_flix_minions()
	else:
		_add_pickup(death_position, dna_value)
	if game_state == "playing" and is_instance_valid(player) and player.health > 0 and player.leech_mutation:
		player.heal(1)
	_check_room_clear()
	queue_redraw()


func _on_enemy_health_changed(current: float, maximum: float) -> void:
	if boss_enemy != null and is_instance_valid(boss_enemy):
		hud_hint.text = "FLIX: %d / %d" % [roundi(current), roundi(maximum)]


func _on_player_health_changed(current: int, maximum: int) -> void:
	_update_hud()


func _on_player_died() -> void:
	game_state = "game_over"
	_reset_gradual_spawning()
	player.set_physics_process(false)
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.set_physics_process(false)
	for projectile in projectiles:
		if is_instance_valid(projectile):
			projectile.queue_free()
	projectiles.clear()
	_show_end_screen(false)


func _add_pickup(world_position: Vector2, amount: int) -> void:
	var pickup := DnaPickup.new()
	pickup.process_mode = Node.PROCESS_MODE_PAUSABLE
	pickup.value = amount
	pickup.global_position = world_position
	add_child(pickup)
	pickups.append(pickup)


func _collect_dna() -> void:
	for pickup: DnaPickup in pickups.duplicate():
		if not is_instance_valid(pickup):
			pickups.erase(pickup)
			continue
		if pickup.global_position.distance_to(player.global_position) <= 28.0:
			dna += pickup.value
			pickups.erase(pickup)
			pickup.queue_free()
			_update_hud()


func _update_projectile_hits() -> void:
	for projectile_value in projectiles.duplicate():
		if not is_instance_valid(projectile_value) or not projectiles.has(projectile_value):
			continue
		var projectile := projectile_value as ProjectileActor
		if projectile.spent:
			projectiles.erase(projectile)
			continue
		if projectile.faction == "player":
			for enemy in enemies.duplicate():
				if not is_instance_valid(enemy) or enemy.defeated_once or not enemy.can_take_damage or projectile.has_hit(enemy.get_instance_id()):
					continue
				if projectile.global_position.distance_to(enemy.global_position) <= projectile.hit_radius + enemy.hit_radius:
					enemy.take_damage(projectile.damage)
					projectile.register_hit(enemy.get_instance_id())
					if projectile.spent:
						break
		elif player != null and projectile.global_position.distance_to(player.global_position) <= projectile.hit_radius + 13.0:
			player.take_damage(1)
			projectile.register_hit(player.get_instance_id())
		if projectile.spent:
			projectiles.erase(projectile)


func _check_enemy_contact() -> void:
	if player == null or not is_instance_valid(player):
		return
	for enemy: EnemyActorScript in enemies:
		if is_instance_valid(enemy) and not enemy.defeated_once and enemy.can_damage_contact and player.global_position.distance_to(enemy.global_position) <= enemy.hit_radius + 14.0:
			player.take_damage(1)


func _apply_environmental_damage() -> void:
	if hazard_cooldown > 0.0:
		return
	hazard_cooldown = 1.0
	var hazard: Vector2 = active_room.get("hazard", Vector2(-1000.0, -1000.0))
	var radius: float = active_room.get("hazard_radius", 0.0)
	if radius <= 0.0:
		return
	if player.global_position.distance_to(hazard) < radius:
		player.take_damage(1)
	for enemy: EnemyActorScript in enemies.duplicate():
		if is_instance_valid(enemy) and enemy.can_take_damage and enemy.global_position.distance_to(hazard) < radius:
			enemy.take_damage(1.0)


func _unlock_door() -> void:
	game_state = "clear"
	door_open = true
	if is_instance_valid(door_blocker):
		var shape := door_blocker.get_child(0) as CollisionShape2D
		shape.set_deferred("disabled", true)
	hud_hint.text = "ROOM CLEAR - WALK TO THE OPEN DOOR"
	reward_panel.visible = false
	queue_redraw()


func _check_door_entry() -> void:
	if game_state == "clear" and player.global_position.distance_to(DOOR_POSITION) <= 36.0:
		_show_reward()


func _show_reward() -> void:
	game_state = "reward"
	blood_sip_used = false
	player.set_physics_process(false)
	reward_panel.visible = true
	hud_hint.text = "CHOOSE A MUTATION, SIP BLOOD, OR CONTINUE"
	_roll_reward_offers()
	_refresh_reward_buttons()
	queue_redraw()


func _eligible_mutation_ids() -> Array[String]:
	var eligible: Array[String] = []
	for mutation_id: String in MUTATION_POOL:
		if mutation_id in player.owned_mutations:
			continue
		var characters: Array = MUTATION_POOL[mutation_id]["characters"]
		if not (player.character_name in characters):
			continue
		eligible.append(mutation_id)
	return eligible


func _roll_reward_offers() -> void:
	offered_mutations.clear()
	var candidates := _eligible_mutation_ids()
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed ^ ((room_index + 1) * 104729)
	for index in range(candidates.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var held := candidates[index]
		candidates[index] = candidates[swap_index]
		candidates[swap_index] = held
	for index in range(mini(REWARD_OFFER_COUNT, candidates.size())):
		offered_mutations.append(candidates[index])


func _apply_mutation(mutation_id: String) -> void:
	if mutation_id not in player.owned_mutations:
		player.owned_mutations.append(mutation_id)
	var mutation: Dictionary = MUTATION_POOL[mutation_id]
	match mutation["kind"]:
		"spread":
			player.spread_mutation = true
		"leech":
			player.leech_mutation = true
		"bone_plating":
			player.maximum_health += 1
			player.heal(1)
		"quick_nerves":
			player.move_speed *= 1.15
		"frenzy":
			player.attack_speed_multiplier *= 1.2


func _refresh_reward_buttons() -> void:
	reward_status.text = "DNA: %02d  |  MUTATION SLOTS: %d / %d" % [dna, mutations_purchased, MUTATION_SLOT_LIMIT]
	var slots_full := mutations_purchased >= MUTATION_SLOT_LIMIT
	for index in range(mutation_buttons.size()):
		var button := mutation_buttons[index]
		if index >= offered_mutations.size():
			button.visible = false
			button.disabled = true
			continue
		var mutation_id := offered_mutations[index]
		var mutation: Dictionary = MUTATION_POOL[mutation_id]
		var cost: int = mutation["cost"]
		button.visible = true
		button.disabled = slots_full or dna < cost or mutation_id in player.owned_mutations
		var reason := ""
		if slots_full:
			reason = "MUTATION SLOTS FULL"
		elif mutation_id in player.owned_mutations:
			reason = "ALREADY OWNED"
		elif dna < cost:
			reason = "NOT ENOUGH DNA"
		var reason_line := reason if not reason.is_empty() else " "
		button.text = "%s  |  %d DNA\n%s\n%s" % [mutation["name"], cost, mutation["effect"], reason_line]
	blood_sip_button.disabled = blood_sip_used or player.health >= player.maximum_health or dna < BLOOD_SIP_COST
	var sip_reason := ""
	if blood_sip_used:
		sip_reason = "USED THIS ROOM"
	elif player.health >= player.maximum_health:
		sip_reason = "FULL HEALTH"
	elif dna < BLOOD_SIP_COST:
		sip_reason = "NOT ENOUGH DNA"
	var sip_reason_line := sip_reason if not sip_reason.is_empty() else " "
	blood_sip_button.text = "BLOOD SIP  |  %d DNA\nRestore 1 heart. Uses no mutation slot.\n%s" % [BLOOD_SIP_COST, sip_reason_line]
	continue_button.disabled = false


func _purchase_mutation(mutation_id: String) -> void:
	if game_state != "reward" or player.global_position.distance_to(DOOR_POSITION) > 48.0:
		return
	if mutation_id not in offered_mutations or mutation_id in player.owned_mutations:
		return
	if mutations_purchased >= MUTATION_SLOT_LIMIT:
		return
	var mutation: Dictionary = MUTATION_POOL[mutation_id]
	var characters: Array = mutation["characters"]
	if not (player.character_name in characters):
		return
	var cost: int = mutation["cost"]
	if dna < cost:
		return
	dna -= cost
	mutations_purchased += 1
	_apply_mutation(mutation_id)
	offered_mutations.erase(mutation_id)
	_refresh_reward_buttons()
	_update_hud()


func _purchase_blood_sip() -> void:
	if game_state != "reward" or player.global_position.distance_to(DOOR_POSITION) > 48.0:
		return
	if blood_sip_used or player.health >= player.maximum_health or dna < BLOOD_SIP_COST:
		return
	dna -= BLOOD_SIP_COST
	blood_sip_used = true
	player.heal(1)
	_refresh_reward_buttons()
	_update_hud()


func _on_mutation_button_pressed(index: int) -> void:
	if index < 0 or index >= offered_mutations.size():
		return
	_purchase_mutation(offered_mutations[index])


func _next_room() -> void:
	if game_state != "reward" or player.global_position.distance_to(DOOR_POSITION) > 48.0:
		return
	reward_panel.visible = false
	if room_index + 1 >= rooms.size():
		game_state = "victory"
		_show_end_screen(true)
		return
	game_state = "playing"
	player.set_physics_process(true)
	_load_room(room_index + 1)
	_show_loading_screen()


func _show_pause() -> void:
	if game_state != "playing":
		return
	game_state = "paused"
	pause_panel.visible = true
	get_tree().paused = true


func _resume_game() -> void:
	get_tree().paused = false
	pause_panel.visible = false
	if game_state == "paused":
		game_state = "playing"


func _show_end_screen(victory: bool) -> void:
	end_panel.visible = true
	end_title.text = "FLIX IS DEFEATED" if victory else "THE INFECTION CLAIMS YOU"
	end_body.text = "You survived the first descent. Seed %d. DNA gathered: %d." % [run_seed, dna] if victory else "The first descent is not over. Seed %d. DNA gathered: %d." % [run_seed, dna]
	hud_panel.visible = false
	reward_panel.visible = false


func _update_hud() -> void:
	if player == null or not is_instance_valid(player):
		return
	var hearts := PackedStringArray()
	for index in range(player.maximum_health):
		hearts.append("♥" if index < player.health else "♡")
	hud_status.text = " ".join(hearts)
	hud_room.text = "DNA %02d  |  ROOM %d / %d" % [dna, room_index + 1, rooms.size()]
	if boss_enemy != null and is_instance_valid(boss_enemy):
		hud_hint.text = "THE GUARDIAN READIES ITS NEXT ATTACK"
	elif game_state == "playing":
		hud_hint.text = "CLEAR ALL INFECTED  |  %s" % str(active_room.get("subtitle", ""))
	elif game_state == "clear":
		hud_hint.text = "ROOM CLEAR - WALK TO THE OPEN DOOR"
