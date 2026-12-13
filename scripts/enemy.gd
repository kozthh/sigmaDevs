extends CharacterBody2D

signal fire_requested(origin: Vector2, directions: Array[Vector2], damage: float, speed: float)
signal minions_requested(positions: Array[Vector2])
signal explosion_requested(center: Vector2, radius: float, damage: int, source: Node2D)
signal defeated(enemy: Node2D, dna_value: int)
signal health_changed(current: float, maximum: float)

const ENEMY_MODELS := {
	"fly": preload("res://assets/models/enemies/infected_fly.png"),
	"slime": preload("res://assets/models/enemies/infected_slime.png"),
	"skeleton": preload("res://assets/models/enemies/bone_skeleton.png"),
	"worm": preload("res://assets/models/enemies/infected_worm.png"),
	"bomb_squad": preload("res://assets/models/enemies/bomb_squad.png"),
	"flix": preload("res://assets/models/enemies/flix_boss.png")
}

var enemy_kind := "stalker"
var model_kind := "fly"
var target: Node2D
var model_sprite: Sprite2D
var is_boss := false
var is_minion := false
var maximum_health := 3.0
var health := 3.0
var movement_speed := 90.0
var hit_radius := 17.0
var damage_flash := 0.0
var attack_cooldown := 1.5
var telegraph_time := 0.0
var defeated_once := false
var can_damage_contact := true
var arena_min := Vector2(86.0, 125.0)
var arena_max := Vector2(1194.0, 635.0)
var attack_state := "idle"
var attack_timer := 0.0
var attack_direction := Vector2.RIGHT
var boss_attack_index := 0


func configure(kind: String, player_target: Node2D, visual_kind: String = "") -> void:
	enemy_kind = kind
	model_kind = visual_kind if not visual_kind.is_empty() else ("flix" if kind == "guardian" else ("skeleton" if kind == "spitter" else "fly"))
	target = player_target
	is_boss = kind == "guardian"
	if is_boss:
		model_kind = "flix"
		maximum_health = 58.0
		movement_speed = 58.0
		hit_radius = 90.0
		attack_cooldown = 1.0
	elif model_kind == "fly":
		maximum_health = 3.0
		movement_speed = 132.0
		hit_radius = 14.0
		attack_cooldown = 0.95
	elif model_kind == "slime":
		maximum_health = 5.0
		movement_speed = 84.0
		hit_radius = 19.0
		attack_cooldown = 1.2
	elif model_kind == "skeleton":
		maximum_health = 5.0
		movement_speed = 66.0
		hit_radius = 17.0
		attack_cooldown = 1.15
	elif model_kind == "worm":
		maximum_health = 6.0
		movement_speed = 94.0
		hit_radius = 21.0
		attack_cooldown = 1.15
	elif model_kind == "bomb_squad":
		maximum_health = 6.0
		movement_speed = 88.0
		hit_radius = 20.0
		attack_cooldown = 1.3
	else:
		maximum_health = 4.0
		movement_speed = 104.0
		hit_radius = 18.0
		attack_cooldown = 1.0
	health = maximum_health


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 2
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = hit_radius
	collision.shape = shape
	add_child(collision)
	model_sprite = Sprite2D.new()
	model_sprite.name = "ModelSprite"
	model_sprite.texture = ENEMY_MODELS.get(model_kind) as Texture2D
	model_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var visual_scale := 0.56
	match model_kind:
		"fly":
			visual_scale = 0.48
		"slime":
			visual_scale = 0.53
		"skeleton":
			visual_scale = 0.62
		"worm":
			visual_scale = 0.62
		"bomb_squad":
			visual_scale = 0.59
		"flix":
			visual_scale = 0.58
	model_sprite.scale = Vector2.ONE * visual_scale
	add_child(model_sprite)
	health_changed.emit(health, maximum_health)


func _physics_process(delta: float) -> void:
	if target == null or defeated_once:
		return

	damage_flash = maxf(damage_flash - delta, 0.0)
	var to_player := target.global_position - global_position
	model_sprite.flip_h = to_player.x < 0.0
	model_sprite.modulate = Color("#fff0e8") if damage_flash > 0.0 else Color.WHITE
	var distance := to_player.length()
	var direction := to_player.normalized() if distance > 0.001 else Vector2.RIGHT

	if is_boss:
		_process_flix(delta, direction, distance)
	else:
		match model_kind:
			"fly":
				_process_fly(delta, direction, distance)
			"slime":
				_process_slime(delta, direction, distance)
			"skeleton":
				_process_skeleton(delta, direction, distance)
			"worm":
				_process_worm(delta, direction, distance)
			"bomb_squad":
				_process_bomb_squad(delta, direction, distance)
			_:
				velocity = direction * movement_speed

	if attack_state == "idle" or attack_state == "recover":
		attack_cooldown -= delta
	move_and_slide()
	global_position = global_position.clamp(arena_min, arena_max)
	queue_redraw()


func _process_fly(delta: float, direction: Vector2, distance: float) -> void:
	if attack_state == "dive":
		attack_timer -= delta
		velocity = attack_direction * movement_speed * 3.1
		if attack_timer <= 0.0:
			attack_state = "recover"
			attack_timer = 0.42
		return
	if attack_state == "recover":
		attack_timer -= delta
		velocity = direction * movement_speed * 0.35
		if attack_timer <= 0.0:
			attack_state = "idle"
		return
	velocity = direction * movement_speed
	if distance < 390.0 and attack_cooldown <= 0.0 and telegraph_time <= 0.0:
		telegraph_time = 0.58
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			attack_direction = direction
			attack_state = "dive"
			attack_timer = 0.34
			attack_cooldown = 1.6


func _process_slime(delta: float, direction: Vector2, distance: float) -> void:
	if attack_state == "hop":
		attack_timer -= delta
		velocity = attack_direction * movement_speed * 2.45
		if attack_timer <= 0.0:
			attack_state = "recover"
			attack_timer = 0.3
		return
	if attack_state == "recover":
		attack_timer -= delta
		velocity = direction * movement_speed * 0.4
		if attack_timer <= 0.0:
			attack_state = "idle"
		return
	velocity = direction * movement_speed * (0.72 if distance > 100.0 else 0.35)
	if distance < 340.0 and attack_cooldown <= 0.0 and telegraph_time <= 0.0:
		telegraph_time = 0.38
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			attack_direction = direction
			attack_state = "hop"
			attack_timer = 0.32
			attack_cooldown = 1.8


func _process_skeleton(delta: float, direction: Vector2, distance: float) -> void:
	if distance > 330.0:
		velocity = direction * movement_speed
	elif distance < 195.0:
		velocity = -direction * movement_speed * 0.85
	else:
		velocity = Vector2.ZERO
	if attack_state == "recover":
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_state = "idle"
		return
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			var shots: Array[Vector2] = [direction.rotated(-0.15), direction, direction.rotated(0.15)]
			fire_requested.emit(global_position, shots, 0.8, 320.0)
			attack_state = "recover"
			attack_timer = 0.24
			attack_cooldown = 1.75
	elif distance < 510.0 and attack_cooldown <= 0.0:
		telegraph_time = 0.65
		attack_state = "windup"


func _process_worm(delta: float, direction: Vector2, distance: float) -> void:
	if attack_state == "burrow":
		attack_timer -= delta
		can_damage_contact = false
		model_sprite.modulate = Color(1.0, 1.0, 1.0, 0.22)
		velocity = attack_direction * movement_speed * 0.85
		if attack_timer <= 0.0:
			attack_state = "lunge"
			attack_timer = 0.48
			can_damage_contact = true
			model_sprite.modulate = Color.WHITE
		return
	if attack_state == "lunge":
		attack_timer -= delta
		velocity = attack_direction * movement_speed * 3.6
		if attack_timer <= 0.0:
			attack_state = "recover"
			attack_timer = 0.48
		return
	if attack_state == "recover":
		attack_timer -= delta
		velocity = direction * movement_speed * 0.55
		if attack_timer <= 0.0:
			attack_state = "idle"
		return
	velocity = direction * movement_speed * 0.75
	if distance < 440.0 and attack_cooldown <= 0.0 and telegraph_time <= 0.0:
		telegraph_time = 0.52
		attack_state = "windup"
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			attack_direction = direction
			attack_state = "burrow"
			attack_timer = 0.46
			attack_cooldown = 1.75


func _process_bomb_squad(delta: float, direction: Vector2, distance: float) -> void:
	if attack_state == "rush":
		attack_timer -= delta
		velocity = attack_direction * movement_speed * 3.0
		if attack_timer <= 0.0:
			velocity = Vector2.ZERO
			explosion_requested.emit(global_position, 112.0, 1, self)
			take_damage(health)
		return
	velocity = direction * movement_speed
	if distance < 270.0 and attack_cooldown <= 0.0 and telegraph_time <= 0.0:
		telegraph_time = 0.72
		attack_state = "windup"
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			attack_direction = direction
			attack_state = "rush"
			attack_timer = 0.64
			attack_cooldown = 2.0


func _process_flix(delta: float, direction: Vector2, distance: float) -> void:
	if attack_state == "lunge":
		attack_timer -= delta
		velocity = attack_direction * movement_speed * 5.2
		if attack_timer <= 0.0:
			attack_state = "recover"
			attack_timer = 0.62
		return
	if attack_state == "recover":
		attack_timer -= delta
		velocity = Vector2.ZERO
		if attack_timer <= 0.0:
			attack_state = "idle"
		return

	var enraged := health <= maximum_health * 0.5
	velocity = Vector2.ZERO
	if distance > 245.0:
		velocity = direction * movement_speed
	elif distance < 150.0:
		velocity = -direction * movement_speed * 0.5
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			match boss_attack_index:
				0:
					_fire_flix_scream(enraged)
					attack_cooldown = 1.45 if enraged else 1.8
				1:
					attack_direction = direction
					attack_state = "lunge"
					attack_timer = 0.48
					attack_cooldown = 0.75
				2:
					var positions: Array[Vector2] = [
						(global_position + Vector2(-105.0, 12.0)).clamp(arena_min, arena_max),
						(global_position + Vector2(105.0, 12.0)).clamp(arena_min, arena_max)
					]
					minions_requested.emit(positions)
					attack_cooldown = 2.3 if enraged else 2.8
			boss_attack_index = (boss_attack_index + 1) % 3
	elif attack_cooldown <= 0.0:
		telegraph_time = 0.62 if enraged else 0.82


func _fire_flix_scream(enraged: bool) -> void:
	var shot_count := 12 if enraged else 8
	var shots: Array[Vector2] = []
	for index in range(shot_count):
		shots.append(Vector2.RIGHT.rotated(TAU * float(index) / float(shot_count)))
	fire_requested.emit(global_position, shots, 1.0, 265.0 if enraged else 230.0)


func take_damage(amount: float) -> void:
	if defeated_once:
		return
	health = maxf(health - amount, 0.0)
	damage_flash = 0.12
	health_changed.emit(health, maximum_health)
	if health <= 0.0:
		defeated_once = true
		defeated.emit(self, 12 if is_boss else 2)


func _draw() -> void:
	if telegraph_time > 0.0:
		var warning_color := Color("#ffd16b") if not is_boss else Color("#ff344d")
		if is_boss and boss_attack_index == 0:
			draw_arc(Vector2.ZERO, 250.0, 0.0, TAU, 56, warning_color, 3.0, true)
		elif is_boss and boss_attack_index == 2:
			draw_circle(Vector2(-105.0, 12.0), 26.0, Color(warning_color, 0.34))
			draw_circle(Vector2(105.0, 12.0), 26.0, Color(warning_color, 0.34))
		elif target != null:
			var aim := (target.global_position - global_position).normalized()
			draw_line(Vector2.ZERO, aim * (hit_radius + 105.0), warning_color, 3.0, true)
			draw_arc(Vector2.ZERO, hit_radius + 12.0, 0.0, TAU, 32, warning_color, 2.0, true)

	if is_boss:
		var bar_width := 128.0
		draw_rect(Rect2(-bar_width * 0.5, -137.0, bar_width, 7.0), Color("#25131b"))
		draw_rect(Rect2(-bar_width * 0.5, -137.0, bar_width * health / maximum_health, 7.0), Color("#ef4653"))
	else:
		var bar_width := 34.0
		draw_rect(Rect2(-bar_width * 0.5, -hit_radius - 24.0, bar_width, 4.0), Color("#25131b"))
		draw_rect(Rect2(-bar_width * 0.5, -hit_radius - 24.0, bar_width * health / maximum_health, 4.0), Color("#ef5961"))
