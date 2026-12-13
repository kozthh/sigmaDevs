extends Node2D

const PlayerActor = preload("res://scripts/player.gd")
const EnemyActor = preload("res://scripts/enemy.gd")
const ProjectileActor = preload("res://scripts/projectile.gd")
const DnaPickup = preload("res://scripts/dna_pickup.gd")
const RoomLayouts = preload("res://scripts/room_layouts.gd")
const MENU_MUSIC_PATH := "res://assets/audio/Menu-1 BB.mp3"

const ARENA := Rect2(64.0, 100.0, 1152.0, 560.0)
const DNA_COST := 5
const DOOR_POSITION := Vector2(640.0, 128.0)
const LOADING_DURATION := 0.75
const LOADING_TIPS := [
	"Devour enemies to collect their DNA",
	"Spend DNA on items, or mutate with it",
	"The same seed always builds the same map"
]

var game_state := "menu"
var player: PlayerActor
var enemies: Array[EnemyActor] = []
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
var mutation_one_button: Button
var mutation_two_button: Button
var end_title: Label
var end_body: Label
var menu_music: AudioStreamPlayer
var boss_enemy: EnemyActor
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
	if loading_overlay.visible:
		var elapsed := float(Time.get_ticks_msec() - loading_started_at) / 1000.0
		loading_progress = minf(elapsed / LOADING_DURATION * 100.0, 98.0)
		_update_loading_screen()
		return
	if game_state == "menu":
		return
	if game_state == "clear":
		_collect_dna()
		_check_door_entry()
		_update_hud()
		return
	if game_state == "reward":
		_collect_dna()
		_update_hud()
		return
	if game_state != "playing":
		return

	hazard_cooldown = maxf(hazard_cooldown - delta, 0.0)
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
		for index in range(12):
			var red := Color(0.35, 0.025, 0.065, 0.08)
			draw_circle(Vector2(640.0, 265.0), 85.0 + float(index) * 22.0, red)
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

	title_panel = _make_center_panel(root, Vector2(560.0, 570.0))
	var title_box := title_panel.get_child(1).get_child(0).get_child(0) as VBoxContainer
	title_box.add_child(_make_label("BLOOD BOUND", 48, Color("#f4d8d0")))
	title_box.add_child(_make_label("THE FIRST DESCENT", 15, Color("#df4b59")))
	title_box.add_child(_make_spacer(18.0))
	title_box.add_child(_make_label("Choose your surviving personality", 17, Color("#d3b5b2")))

	character_select = OptionButton.new()
	character_select.add_item("THE FUSED  |  3 hearts  |  Tears of Blood", 0)
	character_select.add_item("THE RIPPER  |  2 hearts  |  Spine Sword Chainsaw", 1)
	character_select.custom_minimum_size.y = 46.0
	_style_option(character_select)
	title_box.add_child(character_select)

	var seed_label := _make_label("RUN SEED  (same seed = same room order)", 14, Color("#c39395"))
	title_box.add_child(seed_label)
	seed_edit = LineEdit.new()
	seed_edit.text = str(run_seed)
	seed_edit.placeholder_text = "Enter a whole number"
	seed_edit.custom_minimum_size.y = 42.0
	seed_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	seed_edit.add_theme_color_override("font_color", Color("#f5e4d7"))
	seed_edit.add_theme_color_override("font_placeholder_color", Color("#876c71"))
	seed_edit.add_theme_stylebox_override("normal", _stylebox(Color("#170f15"), Color("#57303b"), 2, 5))
	seed_edit.add_theme_stylebox_override("focus", _stylebox(Color("#1b1118"), Color("#c84a57"), 2, 5))
	title_box.add_child(seed_edit)

	menu_error_label = _make_label("", 13, Color("#ff8c91"))
	title_box.add_child(menu_error_label)
	var start_button := _make_button("DESCEND", 20)
	start_button.pressed.connect(_start_run)
	title_box.add_child(start_button)
	title_box.add_child(_make_label("WASD / ARROWS MOVE   |   MOUSE AIM + FIRE", 13, Color("#b5989b")))
	title_box.add_child(_make_label("SPACE MELEE   |   WALK TO OPEN DOOR   |   E DESCEND", 13, Color("#b5989b")))
	title_box.add_child(_make_label("DNA from the fallen can be spent on mutations.", 13, Color("#8f777c")))

	hud_panel = PanelContainer.new()
	hud_panel.position = Vector2(18.0, 16.0)
	hud_panel.custom_minimum_size = Vector2(300.0, 100.0)
	hud_panel.size = Vector2(300.0, 100.0)
	hud_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.035, 0.025, 0.03, 0.9), Color("#63444a"), 2, 2))
	root.add_child(hud_panel)
	hud_panel.visible = false
	var hud_box := HBoxContainer.new()
	hud_box.add_theme_constant_override("separation", 10)
	hud_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_panel.add_child(hud_box)
	var portrait := TextureRect.new()
	portrait.name = "HudPortrait"
	var portrait_texture := AtlasTexture.new()
	portrait_texture.atlas = preload("res://assets/models/characters/the_fused.png")
	portrait_texture.region = Rect2(1.0, 20.0, 158.0, 139.0)
	portrait.texture = portrait_texture
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(64.0, 76.0)
	hud_box.add_child(portrait)
	var hud_text := VBoxContainer.new()
	hud_text.add_theme_constant_override("separation", 1)
	hud_text.custom_minimum_size = Vector2(190.0, 68.0)
	hud_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_box.add_child(hud_text)
	hud_status = _make_label("♥ ♥ ♥", 22, Color("#e84b55"))
	hud_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_status.custom_minimum_size = Vector2(190.0, 34.0)
	hud_text.add_child(hud_status)
	hud_room = _make_label("DNA 00   |   ROOM 1 / 4", 13, Color("#eadbd2"))
	hud_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud_room.autowrap_mode = TextServer.AUTOWRAP_OFF
	hud_room.custom_minimum_size = Vector2(190.0, 24.0)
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

	reward_panel = _make_center_panel(root, Vector2(600.0, 400.0))
	var reward_box := reward_panel.get_child(1).get_child(0).get_child(0) as VBoxContainer
	reward_box.add_child(_make_label("ROOM CLEARED", 28, Color("#f4d8d0")))
	reward_box.add_child(_make_label("The infection offers a mutation. Spend 5 DNA.", 15, Color("#c9a9a8")))
	reward_status = _make_label("DNA: 00  |  MUTATION SLOTS: 0 / 2", 15, Color("#e8bf9a"))
	reward_box.add_child(reward_status)
	mutation_one_button = _make_button("SPLINTERED BLOOD  |  5 DNA", 15)
	mutation_one_button.pressed.connect(_purchase_mutation.bind("splinter"))
	reward_box.add_child(mutation_one_button)
	mutation_two_button = _make_button("FLESH KNIT  |  5 DNA", 15)
	mutation_two_button.pressed.connect(_purchase_mutation.bind("leech"))
	reward_box.add_child(mutation_two_button)
	reward_box.add_child(_make_label("One choice per room. Choices change how you fight.", 13, Color("#b5989b")))
	var descend_button := _make_button("DESCEND  (E)", 18)
	descend_button.pressed.connect(_next_room)
	reward_box.add_child(descend_button)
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
		var enemy := EnemyActor.new()
		enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
		enemy.configure(str(spawn.get("kind", "stalker")), player, str(spawn.get("model", "")))
		enemy.global_position = spawn.get("position", Vector2(640.0, 240.0))
		enemy.fire_requested.connect(_on_enemy_fire)
		enemy.minions_requested.connect(_on_boss_minions_requested)
		enemy.explosion_requested.connect(_on_enemy_explosion)
		enemy.defeated.connect(_on_enemy_defeated)
		enemy.health_changed.connect(_on_enemy_health_changed)
		add_child(enemy)
		enemies.append(enemy)
		if enemy.is_boss:
			boss_enemy = enemy

	var room_title := get_node_or_null("CanvasLayer/Control/RoomTitle") as Label
	if room_title != null:
		room_title.text = str(active_room.get("name", "UNKNOWN ROOM"))
		room_title.visible = true
	hud_hint.visible = true
	_update_hud()
	queue_redraw()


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
		var minion := EnemyActor.new()
		minion.process_mode = Node.PROCESS_MODE_PAUSABLE
		minion.configure("stalker", player, "slime")
		minion.is_minion = true
		minion.global_position = position
		minion.fire_requested.connect(_on_enemy_fire)
		minion.minions_requested.connect(_on_boss_minions_requested)
		minion.explosion_requested.connect(_on_enemy_explosion)
		minion.defeated.connect(_on_enemy_defeated)
		minion.health_changed.connect(_on_enemy_health_changed)
		add_child(minion)
		enemies.append(minion)
		living_minions += 1


func _on_enemy_explosion(center: Vector2, radius: float, damage: int, source: Node2D) -> void:
	if is_instance_valid(player) and center.distance_to(player.global_position) <= radius + 13.0:
		player.take_damage(damage)
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and enemy != source and not enemy.defeated_once and center.distance_to(enemy.global_position) <= radius + enemy.hit_radius:
			enemy.take_damage(float(damage))


func _spawn_projectile(origin: Vector2, direction: Vector2, speed: float, damage: float, faction: String, color: Color, piercing: bool) -> void:
	var projectile := ProjectileActor.new()
	projectile.process_mode = Node.PROCESS_MODE_PAUSABLE
	projectile.configure(direction, speed, damage, faction, color, piercing)
	projectile.global_position = origin
	add_child(projectile)
	projectiles.append(projectile)


func _on_player_melee(center: Vector2, direction: Vector2, damage: float, reach: float) -> void:
	for enemy: EnemyActor in enemies.duplicate():
		if not is_instance_valid(enemy) or enemy.defeated_once:
			continue
		var to_enemy := enemy.global_position - center
		var facing := to_enemy.normalized() if to_enemy.length_squared() > 0.001 else direction
		if to_enemy.length() <= reach + enemy.hit_radius and facing.dot(direction) > -0.15:
			enemy.take_damage(damage)


func _on_enemy_defeated(enemy: Node2D, dna_value: int) -> void:
	var was_boss := enemy == boss_enemy
	var death_position := enemy.global_position
	if enemy is EnemyActor:
		enemies.erase(enemy)
	if is_instance_valid(enemy):
		enemy.queue_free()
	if was_boss:
		dna += dna_value
	else:
		_add_pickup(death_position, dna_value)
	if game_state == "playing" and is_instance_valid(player) and player.health > 0 and player.leech_mutation:
		player.heal(1)
	if was_boss:
		for remaining_enemy in enemies.duplicate():
			if is_instance_valid(remaining_enemy):
				remaining_enemy.queue_free()
		enemies.clear()
		for projectile in projectiles:
			if is_instance_valid(projectile):
				projectile.queue_free()
		projectiles.clear()
		game_state = "victory"
		player.set_physics_process(false)
		reward_panel.visible = false
		_show_end_screen(true)
	elif enemies.is_empty() and game_state == "playing":
		_unlock_door()
	queue_redraw()


func _on_enemy_health_changed(current: float, maximum: float) -> void:
	if boss_enemy != null and is_instance_valid(boss_enemy):
		hud_hint.text = "FLIX: %d / %d" % [roundi(current), roundi(maximum)]


func _on_player_health_changed(current: int, maximum: int) -> void:
	_update_hud()


func _on_player_died() -> void:
	game_state = "game_over"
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
				if not is_instance_valid(enemy) or enemy.defeated_once or projectile.has_hit(enemy.get_instance_id()):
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
	for enemy: EnemyActor in enemies:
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
	for enemy: EnemyActor in enemies.duplicate():
		if is_instance_valid(enemy) and enemy.global_position.distance_to(hazard) < radius:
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
	player.set_physics_process(false)
	reward_panel.visible = true
	hud_hint.text = "DOOR REACHED - CHOOSE A MUTATION OR DESCEND"
	reward_status.text = "DNA: %02d  |  MUTATION SLOTS: %d / 2" % [dna, mutations_purchased]
	_refresh_mutation_buttons()
	queue_redraw()


func _refresh_mutation_buttons() -> void:
	var slots_full := mutations_purchased >= 2
	mutation_one_button.disabled = slots_full or dna < DNA_COST or player.spread_mutation
	mutation_two_button.disabled = slots_full or dna < DNA_COST or player.leech_mutation
	if player.spread_mutation:
		mutation_one_button.text = "SPLINTERED BLOOD  |  OWNED"
	else:
		mutation_one_button.text = "SPLINTERED BLOOD  |  5 DNA"
	if player.leech_mutation:
		mutation_two_button.text = "FLESH KNIT  |  OWNED"
	else:
		mutation_two_button.text = "FLESH KNIT  |  5 DNA"


func _purchase_mutation(mutation: String) -> void:
	if game_state != "reward" or player.global_position.distance_to(DOOR_POSITION) > 48.0 or mutations_purchased >= 2 or dna < DNA_COST:
		return
	if mutation == "splinter" and not player.spread_mutation:
		player.spread_mutation = true
	elif mutation == "leech" and not player.leech_mutation:
		player.leech_mutation = true
	else:
		return
	dna -= DNA_COST
	mutations_purchased += 1
	reward_status.text = "DNA: %02d  |  MUTATION SLOTS: %d / 2" % [dna, mutations_purchased]
	_refresh_mutation_buttons()
	_update_hud()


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
	hud_room.text = "DNA %02d   |   ROOM %d / %d" % [dna, room_index + 1, rooms.size()]
	if boss_enemy != null and is_instance_valid(boss_enemy):
		hud_hint.text = "THE GUARDIAN READIES ITS NEXT ATTACK"
	elif game_state == "playing":
		hud_hint.text = "CLEAR ALL INFECTED  |  %s" % str(active_room.get("subtitle", ""))
	elif game_state == "clear":
		hud_hint.text = "ROOM CLEAR - WALK TO THE OPEN DOOR"
