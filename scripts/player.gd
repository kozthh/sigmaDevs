extends CharacterBody2D

signal shot_requested(origin: Vector2, directions: Array[Vector2], damage: float, color: Color, piercing: bool)
signal melee_requested(center: Vector2, direction: Vector2, damage: float, reach: float)
signal health_changed(health: int, maximum: int)
signal died

const ARENA_MIN := Vector2(80.0, 115.0)
const ARENA_MAX := Vector2(1200.0, 645.0)
const CHARACTER_SHEET := preload("res://assets/models/characters/the_fused.png")
const CHARACTER_CELL_SIZE := Vector2(160.0, 160.0)
const CHARACTER_FRAME_OFFSET := Vector2(1.0, 20.0)
const CHARACTER_FRAME_SIZE := Vector2(158.0, 139.0)
const CHARACTER_ANIMATION_STARTS := {
	"idle": Vector2i(0, 0),
	"walk_down": Vector2i(4, 0),
	"walk_left": Vector2i(0, 1),
	"walk_right": Vector2i(4, 1),
	"walk_up": Vector2i(0, 2),
	"shoot": Vector2i(4, 2),
	"dash": Vector2i(0, 3),
	"hurt": Vector2i(4, 3),
	"death": Vector2i(0, 4)
}

var character_name := "The Fused"
var move_speed := 235.0
var base_damage := 1.0
var maximum_health := 3
var health := 3
var primary_cooldown := 0.0
var secondary_cooldown := 0.0
var invulnerability_time := 0.0
var swing_time := 0.0
var spread_mutation := false
var leech_mutation := false
var owned_mutations: Array[String] = []
var attack_speed_multiplier := 1.0
var aim_direction := Vector2.RIGHT
var shot_color := Color("#ff4057")
var melee_damage := 1.0
var melee_reach := 76.0
var character_sprite: AnimatedSprite2D


func configure(character: String) -> void:
	character_name = character
	primary_cooldown = 0.0
	secondary_cooldown = 0.0
	invulnerability_time = 0.0
	swing_time = 0.0
	spread_mutation = false
	leech_mutation = false
	owned_mutations.clear()
	attack_speed_multiplier = 1.0
	if character == "The Ripper":
		move_speed = 185.0
		base_damage = 1.65
		maximum_health = 2
		health = 2
		shot_color = Color("#ff754b")
		melee_damage = 1.7
		melee_reach = 98.0
	else:
		move_speed = 235.0
		base_damage = 1.0
		maximum_health = 3
		health = 3
		shot_color = Color("#ff4057")
		melee_damage = 1.0
		melee_reach = 76.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 2
	var collision_shape := CollisionShape2D.new()
	var body_shape := CircleShape2D.new()
	body_shape.radius = 12.0
	collision_shape.shape = body_shape
	add_child(collision_shape)
	character_sprite = AnimatedSprite2D.new()
	character_sprite.name = "CharacterModel"
	character_sprite.sprite_frames = _make_character_frames()
	character_sprite.scale = Vector2(0.52, 0.52)
	add_child(character_sprite)
	character_sprite.play("idle")
	health_changed.emit(health, maximum_health)


func _physics_process(delta: float) -> void:
	primary_cooldown = maxf(primary_cooldown - delta, 0.0)
	secondary_cooldown = maxf(secondary_cooldown - delta, 0.0)
	invulnerability_time = maxf(invulnerability_time - delta, 0.0)
	swing_time = maxf(swing_time - delta, 0.0)

	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = movement * move_speed
	move_and_slide()
	global_position = global_position.clamp(ARENA_MIN, ARENA_MAX)

	var keyboard_aim := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if keyboard_aim.length_squared() > 0.05:
		aim_direction = keyboard_aim.normalized()
	else:
		var mouse_direction := get_global_mouse_position() - global_position
		if mouse_direction.length_squared() > 1.0:
			aim_direction = mouse_direction.normalized()

	if character_name == "The Ripper":
		if Input.is_action_pressed("attack_primary") and primary_cooldown <= 0.0:
			_attack_melee(melee_damage, melee_reach)
	else:
		if Input.is_action_pressed("attack_primary") and primary_cooldown <= 0.0:
			_attack_ranged()

	if Input.is_action_pressed("attack_secondary") and secondary_cooldown <= 0.0:
		_attack_melee(melee_damage, melee_reach)

	_update_character_animation(movement)
	queue_redraw()


func _make_character_frames() -> SpriteFrames:
	var sprite_frames := SpriteFrames.new()
	for animation_name in CHARACTER_ANIMATION_STARTS:
		sprite_frames.add_animation(animation_name)
		sprite_frames.set_animation_speed(animation_name, 8.0)
		sprite_frames.set_animation_loop(animation_name, animation_name != "death")
		var start: Vector2i = CHARACTER_ANIMATION_STARTS[animation_name]
		for frame_index in range(4):
			sprite_frames.add_frame(animation_name, atlas_frame(CHARACTER_SHEET, character_frame_region(start, frame_index)))
	return sprite_frames


static func atlas_frame(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = sheet
	atlas_texture.region = region
	return atlas_texture


static func character_frame_region(start: Vector2i, frame_index: int) -> Rect2:
	var origin := Vector2(float(start.x), float(start.y)) * CHARACTER_CELL_SIZE + CHARACTER_FRAME_OFFSET
	origin.x += float(frame_index) * CHARACTER_CELL_SIZE.x
	return Rect2(origin, CHARACTER_FRAME_SIZE)


func _update_character_animation(movement: Vector2) -> void:
	character_sprite.visible = invulnerability_time <= 0.0 or int(invulnerability_time * 12.0) % 2 != 0
	var animation := "idle"
	if character_name != "The Ripper" and Input.is_action_pressed("attack_primary"):
		animation = "shoot"
	elif movement.length_squared() > 0.01:
		if absf(movement.x) > absf(movement.y):
			animation = "walk_right" if movement.x > 0.0 else "walk_left"
		else:
			animation = "walk_down" if movement.y > 0.0 else "walk_up"
	if character_sprite.animation != animation:
		character_sprite.play(animation)
	character_sprite.flip_h = animation == "shoot" and aim_direction.x < 0.0


func _attack_ranged() -> void:
	primary_cooldown = 0.24 / attack_speed_multiplier
	var directions: Array[Vector2] = []
	if spread_mutation:
		directions.append(aim_direction.rotated(-0.2))
		directions.append(aim_direction)
		directions.append(aim_direction.rotated(0.2))
	else:
		directions.append(aim_direction)
	var damage := base_damage * (0.62 if spread_mutation else 1.0)
	shot_requested.emit(global_position + aim_direction * 22.0, directions, damage, shot_color, false)


func _attack_melee(damage: float, reach: float) -> void:
	if character_name == "The Ripper":
		primary_cooldown = 0.58 / attack_speed_multiplier
	secondary_cooldown = 0.48 / attack_speed_multiplier
	swing_time = 0.18 / attack_speed_multiplier
	melee_requested.emit(global_position, aim_direction, damage, reach)


func take_damage(amount: int = 1) -> void:
	if invulnerability_time > 0.0 or health <= 0:
		return
	health = maxi(health - amount, 0)
	invulnerability_time = 0.9
	health_changed.emit(health, maximum_health)
	if health <= 0:
		died.emit()


func heal(amount: int = 1) -> void:
	if health <= 0:
		return
	var previous_health := health
	health = mini(health + amount, maximum_health)
	if health != previous_health:
		health_changed.emit(health, maximum_health)


func _draw() -> void:
	draw_circle(Vector2(0.0, 8.0), 17.0, Color(0.0, 0.0, 0.0, 0.35))
	if swing_time > 0.0:
		draw_arc(Vector2.ZERO, melee_reach * 0.7, aim_direction.angle() - 0.8, aim_direction.angle() + 0.8, 18, shot_color, 7.0, true)
