extends CharacterBody2D

signal fire_requested(origin: Vector2, directions: Array[Vector2], damage: float, speed: float)
signal minions_requested(positions: Array[Vector2])
signal explosion_requested(center: Vector2, radius: float, damage: int, source: Node2D)
signal defeated(enemy: Node2D, dna_value: int)
signal health_changed(current: float, maximum: float)

const ARENA_INTERIOR_MIN := Vector2(80.0, 116.0)
const ARENA_INTERIOR_MAX := Vector2(1200.0, 644.0)
const OBSTACLE_CLEARANCE := 4.0

const WORM_TRIGGER_DISTANCE := 440.0
const WORM_TELEGRAPH_TIME := 0.52
const WORM_BURROW_TIME := 0.44
const WORM_TUNNEL_TIME := 0.90
const WORM_TUNNEL_SPEED_MULTIPLIER := 1.35
const WORM_EMERGE_WARN_TIME := 0.45
const WORM_SURFACE_TIME := 0.44
const WORM_RECOVER_TIME := 0.45
const WORM_ATTACK_COOLDOWN := 1.90
const WORM_EMERGE_SEARCH_STEP := 24.0
const WORM_EMERGE_SEARCH_RINGS := 10
const WORM_EMERGE_SEARCH_DIRECTIONS := 16

const BOMB_SQUAD_TRIGGER_DISTANCE := 155.0
const BOMB_SQUAD_TELEGRAPH_TIME := 0.72
const BOMB_SQUAD_BLAST_RADIUS := 112.0

const FLIX_TELEGRAPH_TIME := 0.82
const FLIX_TELEGRAPH_ENRAGED_TIME := 0.62
const FLIX_SCREAM_COOLDOWN := 1.8
const FLIX_SCREAM_ENRAGED_COOLDOWN := 1.45
const FLIX_SUMMON_COOLDOWN := 2.8
const FLIX_SUMMON_ENRAGED_COOLDOWN := 2.3

const ENEMY_MODELS := {
	"fly": preload("res://assets/models/enemies/infected_fly/walking/infected_fly_walk_1.png"),
	"slime": preload("res://assets/models/enemies/infected_slime/walking/slimepng.png"),
	"skeleton": preload("res://assets/models/enemies/bone_skeleton/walking/skeleton.png"),
	"worm": preload("res://assets/models/enemies/infected_worm/wormpng.png"),
	"bomb_squad": preload("res://assets/models/enemies/bomb_squad/runner/idle/bomb_squad.png"),
	"flix": preload("res://assets/models/enemies/boss/flix/walking/flix_walk_1.png")
}
const ENEMY_SCALES := {
	"fly": 0.20,
	"slime": 0.22,
	"skeleton": 0.24,
	"worm": 0.28,
	"bomb_squad": 0.59,
	"flix": 0.95
}
const ENEMY_ANIMATIONS := {
	"fly": {
		"idle": {"frames": [Rect2(37, 37, 263, 260), Rect2(373, 37, 263, 260), Rect2(709, 37, 262, 260), Rect2(1040, 37, 268, 260)], "fps": 8.0, "loop": true},
		"walk": {"frames": [Rect2(1366, 37, 301, 260), Rect2(1719, 37, 261, 260), Rect2(2037, 37, 285, 260), Rect2(2369, 37, 282, 260)], "fps": 10.0, "loop": true},
		"attack": {"frames": [Rect2(28, 334, 274, 281), Rect2(368, 334, 274, 281), Rect2(701, 334, 275, 281), Rect2(1039, 334, 273, 281)], "fps": 8.0, "loop": true},
		"hurt": {"frames": [Rect2(1350, 334, 310, 281), Rect2(1687, 334, 310, 281), Rect2(2040, 334, 290, 281), Rect2(2373, 334, 291, 281)], "fps": 12.0, "loop": false}
	},
	"slime": {
		"idle": {"frames": [Rect2(31, 220, 267, 258), Rect2(367, 220, 268, 258), Rect2(694, 220, 289, 258), Rect2(1038, 220, 269, 258)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1359, 220, 298, 258), Rect2(1720, 220, 225, 258), Rect2(2051, 220, 227, 258), Rect2(2366, 220, 302, 258)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(20, 644, 279, 246), Rect2(344, 644, 321, 246), Rect2(692, 644, 351, 246), Rect2(1044, 644, 261, 246)], "fps": 8.0, "loop": false},
		"hurt": {"frames": [Rect2(1376, 644, 283, 246), Rect2(1714, 644, 286, 246), Rect2(2052, 644, 270, 246), Rect2(2377, 644, 284, 246)], "fps": 12.0, "loop": false}
	},
	"skeleton": {
		"idle": {"frames": [Rect2(0, 0, 336, 378), Rect2(336, 0, 336, 378), Rect2(672, 0, 336, 378), Rect2(1008, 0, 336, 378)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1344, 0, 336, 378), Rect2(1680, 0, 336, 378), Rect2(2016, 0, 336, 378), Rect2(2352, 0, 336, 378)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(0, 378, 336, 378), Rect2(336, 378, 336, 378), Rect2(672, 378, 336, 378)], "fps": 3.2, "loop": false},
		"hurt": {"frames": [Rect2(1344, 378, 336, 378), Rect2(1680, 378, 336, 378), Rect2(2016, 378, 336, 378), Rect2(2352, 378, 336, 378)], "fps": 12.0, "loop": false}
	},
	"worm": {
		"idle": {"frames": [Rect2(35, 82, 260, 212), Rect2(377, 82, 241, 212), Rect2(736, 82, 218, 212), Rect2(1068, 82, 218, 212)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1381, 82, 263, 212), Rect2(1696, 82, 301, 212), Rect2(2028, 82, 312, 212), Rect2(2370, 82, 303, 212)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(59, 384, 215, 202), Rect2(341, 384, 327, 202), Rect2(686, 384, 312, 202), Rect2(1071, 384, 214, 202)], "fps": 8.0, "loop": false},
		"burrow": {"frames": [Rect2(1346, 384, 330, 202), Rect2(1731, 384, 252, 202), Rect2(2048, 384, 278, 202), Rect2(2397, 384, 245, 202)], "fps": 9.0, "loop": false},
		"tunnel": {"frames": [Rect2(2397, 384, 245, 202)], "fps": 1.0, "loop": true},
		"emerge": {"frames": [Rect2(35, 82, 260, 212), Rect2(377, 82, 241, 212), Rect2(736, 82, 218, 212), Rect2(1068, 82, 218, 212)], "fps": 9.0, "loop": false},
		"hurt": {"frames": [Rect2(24, 701, 301, 168), Rect2(366, 701, 284, 168)], "fps": 10.0, "loop": false}
	},
	"bomb_squad": {
		"idle": {"texture": preload("res://assets/models/enemies/bomb_squad/runner/idle/bomb_squad.png"), "frames": [Rect2(0, 0, 184, 121)], "fps": 1.0, "loop": true, "scale": 0.59},
		"walk": {"texture": preload("res://assets/models/enemies/bomb_squad/runner/walking/bomberPNG.png"), "frames": [Rect2(0, 71, 305, 281), Rect2(367, 71, 275, 281), Rect2(697, 71, 278, 281), Rect2(1039, 71, 274, 281), Rect2(1360, 71, 285, 281), Rect2(1702, 71, 290, 281), Rect2(2036, 71, 287, 281), Rect2(2364, 71, 309, 281)], "fps": 10.0, "loop": true, "scale": 0.254}
	},
	"flix": {
		"idle": {"frames": [Rect2(69, 159, 251, 217), Rect2(392, 159, 253, 217), Rect2(715, 159, 252, 217), Rect2(1031, 159, 252, 217)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1396, 159, 277, 217), Rect2(1716, 159, 276, 217), Rect2(2039, 159, 275, 217), Rect2(2377, 159, 255, 217)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(42, 663, 305, 214), Rect2(365, 663, 311, 214), Rect2(687, 663, 312, 214), Rect2(1008, 663, 311, 214)], "fps": 7.0, "loop": true},
		"summon": {"frames": [Rect2(1389, 663, 324, 214), Rect2(1714, 663, 302, 214), Rect2(2016, 663, 339, 214), Rect2(2361, 663, 271, 214)], "fps": 7.0, "loop": true},
		"hurt": {"frames": [Rect2(53, 1162, 264, 222), Rect2(378, 1162, 276, 222), Rect2(704, 1162, 276, 222), Rect2(1017, 1162, 279, 222)], "fps": 10.0, "loop": false}
	}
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
var can_take_damage := true
var arena_min := Vector2(86.0, 125.0)
var arena_max := Vector2(1194.0, 635.0)
var room_obstacles: Array[Rect2] = []
var emerge_point := Vector2.ZERO
var attack_state := "idle"
var attack_timer := 0.0
var attack_direction := Vector2.RIGHT
var boss_attack_index := 0
var animation_name := "idle"
var animation_timer := 0.0
var hurt_anim_time := 0.0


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
	var visual_scale: float = ENEMY_SCALES.get(model_kind, 0.56)
	if ENEMY_ANIMATIONS.has(model_kind):
		model_sprite.region_enabled = true
		model_sprite.region_rect = ENEMY_ANIMATIONS[model_kind]["idle"]["frames"][0]
		model_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	else:
		model_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	model_sprite.scale = Vector2.ONE * visual_scale
	add_child(model_sprite)
	health_changed.emit(health, maximum_health)


func set_room_obstacles(obstacles: Array) -> void:
	room_obstacles.clear()
	for obstacle_value: Variant in obstacles:
		if obstacle_value is Rect2:
			room_obstacles.append(obstacle_value)


func _physics_process(delta: float) -> void:
	if target == null or defeated_once:
		return

	damage_flash = maxf(damage_flash - delta, 0.0)
	var to_player := target.global_position - global_position
	model_sprite.flip_h = to_player.x < 0.0
	if damage_flash > 0.0:
		model_sprite.modulate = Color("#fff0e8")
	elif model_kind == "worm" and attack_state in ["tunnel", "emerge_warn"]:
		model_sprite.modulate = Color(1.0, 1.0, 1.0, 0.62)
	elif model_kind == "bomb_squad" and telegraph_time > 0.0:
		var pulse := 0.5 + 0.5 * sin(telegraph_time * TAU * 4.0)
		model_sprite.modulate = Color("#ff6b4a").lerp(Color("#ffd0c0"), pulse)
	else:
		model_sprite.modulate = Color.WHITE
	var distance := to_player.length()
	var direction := to_player.normalized() if distance > 0.001 else Vector2.RIGHT

	if is_boss:
		_process_flix(delta, direction, distance)
	else:
		if model_kind == "fly":
			_process_fly(delta, direction, distance)
		elif model_kind == "slime":
			_process_slime(delta, direction, distance)
		elif model_kind == "skeleton":
			_process_skeleton(delta, direction, distance)
		elif model_kind == "worm":
			_process_worm(delta, direction, distance)
		elif model_kind == "bomb_squad":
			_process_bomb_squad(delta, direction, distance)
		else:
			velocity = direction * movement_speed

	_update_enemy_animation(delta)

	if attack_state == "idle" or attack_state == "recover":
		attack_cooldown -= delta
	move_and_slide()
	if model_kind == "worm" and attack_state in ["tunnel", "emerge_warn"]:
		var margin := hit_radius + OBSTACLE_CLEARANCE
		global_position = global_position.clamp(ARENA_INTERIOR_MIN + Vector2.ONE * margin, ARENA_INTERIOR_MAX - Vector2.ONE * margin)
	else:
		global_position = global_position.clamp(arena_min, arena_max)
	queue_redraw()


func _process_fly(_delta: float, direction: Vector2, _distance: float) -> void:
	attack_state = "idle"
	telegraph_time = 0.0
	attack_timer = 0.0
	velocity = direction * movement_speed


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


func _resolve_animation_state() -> String:
	if model_kind == "bomb_squad":
		if telegraph_time > 0.0:
			return "idle"
		return "walk" if velocity.length_squared() > 1.0 else "idle"
	if hurt_anim_time > 0.0:
		return "hurt"
	if is_boss:
		if telegraph_time > 0.0:
			if boss_attack_index == 1:
				return "summon"
			if boss_attack_index == 0:
				return "attack"
		return "walk" if velocity.length_squared() > 1.0 else "idle"
	if model_kind == "worm":
		if attack_state == "burrow":
			return "burrow"
		if attack_state in ["tunnel", "emerge_warn"]:
			return "tunnel"
		if attack_state == "emerge":
			return "emerge"
		if telegraph_time > 0.0:
			return "attack"
		return "walk" if velocity.length_squared() > 1.0 else "idle"
	if telegraph_time > 0.0 or attack_state in ["hop", "recover"]:
		return "attack"
	if velocity.length_squared() > 1.0:
		return "walk"
	return "idle"


func _update_enemy_animation(delta: float) -> void:
	var animations: Dictionary = ENEMY_ANIMATIONS.get(model_kind, {})
	if model_sprite == null or animations.is_empty():
		return
	hurt_anim_time = maxf(hurt_anim_time - delta, 0.0)
	var next_animation := _resolve_animation_state()
	if not animations.has(next_animation):
		next_animation = "idle"

	var anim_data: Dictionary = animations[next_animation]
	if next_animation != animation_name:
		animation_name = next_animation
		animation_timer = 0.0
		var anim_texture: Variant = anim_data.get("texture")
		if anim_texture is Texture2D:
			model_sprite.texture = anim_texture
		if anim_data.has("scale"):
			model_sprite.scale = Vector2.ONE * float(anim_data["scale"])
	else:
		animation_timer += delta

	var frames: Array = anim_data["frames"]
	var fps: float = anim_data["fps"]
	var loop: bool = anim_data["loop"]
	var raw_index := int(animation_timer * fps)
	var frame_index := raw_index % frames.size() if loop else mini(raw_index, frames.size() - 1)
	model_sprite.region_rect = frames[frame_index]


func _process_worm(delta: float, direction: Vector2, distance: float) -> void:
	if attack_state == "burrow":
		can_damage_contact = false
		can_take_damage = false
		velocity = Vector2.ZERO
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_state = "tunnel"
			attack_timer = WORM_TUNNEL_TIME
			collision_mask = 0
		return
	if attack_state == "tunnel":
		can_damage_contact = false
		can_take_damage = false
		collision_mask = 0
		velocity = direction * movement_speed * WORM_TUNNEL_SPEED_MULTIPLIER
		attack_timer -= delta
		if attack_timer <= 0.0:
			emerge_point = _find_safe_emerge_point(global_position)
			global_position = emerge_point
			velocity = Vector2.ZERO
			attack_state = "emerge_warn"
			attack_timer = WORM_EMERGE_WARN_TIME
		return
	if attack_state == "emerge_warn":
		can_damage_contact = false
		can_take_damage = false
		collision_mask = 0
		velocity = Vector2.ZERO
		global_position = emerge_point
		attack_timer -= delta
		if attack_timer <= 0.0:
			global_position = emerge_point
			collision_mask = 2
			can_damage_contact = true
			can_take_damage = true
			attack_state = "emerge"
			attack_timer = WORM_SURFACE_TIME
		return
	if attack_state == "emerge":
		can_damage_contact = true
		can_take_damage = true
		collision_mask = 2
		velocity = Vector2.ZERO
		attack_timer -= delta
		if attack_timer <= 0.0:
			attack_state = "recover"
			attack_timer = WORM_RECOVER_TIME
			attack_cooldown = WORM_ATTACK_COOLDOWN
		return
	if attack_state == "recover":
		can_damage_contact = true
		can_take_damage = true
		collision_mask = 2
		attack_timer -= delta
		velocity = direction * movement_speed * 0.55
		if attack_timer <= 0.0:
			attack_state = "idle"
		return

	can_damage_contact = true
	can_take_damage = true
	collision_mask = 2
	if telegraph_time > 0.0:
		velocity = Vector2.ZERO
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			attack_state = "burrow"
			attack_timer = WORM_BURROW_TIME
			can_damage_contact = false
			can_take_damage = false
		return

	velocity = direction * movement_speed * 0.75
	if distance < WORM_TRIGGER_DISTANCE and attack_cooldown <= 0.0:
		telegraph_time = WORM_TELEGRAPH_TIME
		attack_state = "windup"


func _find_safe_emerge_point(desired: Vector2) -> Vector2:
	var margin := hit_radius + OBSTACLE_CLEARANCE
	var min_pos := ARENA_INTERIOR_MIN + Vector2.ONE * margin
	var max_pos := ARENA_INTERIOR_MAX - Vector2.ONE * margin
	var clamped := desired.clamp(min_pos, max_pos)
	if _is_safe_surface_point(clamped, min_pos, max_pos, margin):
		return clamped
	for ring in range(1, WORM_EMERGE_SEARCH_RINGS + 1):
		var search_radius := float(ring) * WORM_EMERGE_SEARCH_STEP
		for step_index in range(WORM_EMERGE_SEARCH_DIRECTIONS):
			var angle := TAU * float(step_index) / float(WORM_EMERGE_SEARCH_DIRECTIONS)
			var candidate := (clamped + Vector2.RIGHT.rotated(angle) * search_radius).clamp(min_pos, max_pos)
			if _is_safe_surface_point(candidate, min_pos, max_pos, margin):
				return candidate
	var fallback := Vector2(640.0, 580.0).clamp(min_pos, max_pos)
	if _is_safe_surface_point(fallback, min_pos, max_pos, margin):
		return fallback
	return clamped


func _is_safe_surface_point(candidate: Vector2, min_pos: Vector2, max_pos: Vector2, margin: float) -> bool:
	if candidate.x < min_pos.x or candidate.x > max_pos.x or candidate.y < min_pos.y or candidate.y > max_pos.y:
		return false
	for obstacle: Rect2 in room_obstacles:
		if obstacle.grow(margin).has_point(candidate):
			return false
	if is_inside_tree() and get_world_2d() != null:
		var shape := CircleShape2D.new()
		shape.radius = hit_radius + 2.0
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0.0, candidate)
		query.collision_mask = 2
		if not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true


func _process_bomb_squad(delta: float, direction: Vector2, distance: float) -> void:
	if telegraph_time > 0.0:
		velocity = Vector2.ZERO
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			explosion_requested.emit(global_position, BOMB_SQUAD_BLAST_RADIUS, 1, self)
			take_damage(health)
		return
	velocity = direction * movement_speed
	if distance < BOMB_SQUAD_TRIGGER_DISTANCE and attack_cooldown <= 0.0:
		telegraph_time = BOMB_SQUAD_TELEGRAPH_TIME
		attack_state = "windup"


func _process_flix(delta: float, direction: Vector2, distance: float) -> void:
	var enraged := health <= maximum_health * 0.5
	velocity = Vector2.ZERO
	if distance > 245.0:
		velocity = direction * movement_speed
	elif distance < 150.0:
		velocity = -direction * movement_speed * 0.5
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			if boss_attack_index == 0:
				_fire_flix_scream(enraged)
				attack_cooldown = FLIX_SCREAM_ENRAGED_COOLDOWN if enraged else FLIX_SCREAM_COOLDOWN
			else:
				var positions: Array[Vector2] = [
					(global_position + Vector2(-105.0, 12.0)).clamp(arena_min, arena_max),
					(global_position + Vector2(105.0, 12.0)).clamp(arena_min, arena_max)
				]
				minions_requested.emit(positions)
				attack_cooldown = FLIX_SUMMON_ENRAGED_COOLDOWN if enraged else FLIX_SUMMON_COOLDOWN
			boss_attack_index = (boss_attack_index + 1) % 2
	elif attack_cooldown <= 0.0:
		telegraph_time = FLIX_TELEGRAPH_ENRAGED_TIME if enraged else FLIX_TELEGRAPH_TIME


func _fire_flix_scream(enraged: bool) -> void:
	var shot_count := 12 if enraged else 8
	var shots: Array[Vector2] = []
	for index in range(shot_count):
		shots.append(Vector2.RIGHT.rotated(TAU * float(index) / float(shot_count)))
	fire_requested.emit(global_position, shots, 1.0, 265.0 if enraged else 230.0)


func take_damage(amount: float) -> void:
	if defeated_once or not can_take_damage:
		return
	health = maxf(health - amount, 0.0)
	damage_flash = 0.12
	hurt_anim_time = 0.28
	health_changed.emit(health, maximum_health)
	if health <= 0.0:
		defeated_once = true
		defeated.emit(self, 12 if is_boss else 2)


func _draw() -> void:
	if model_kind == "worm" and attack_state == "emerge_warn":
		var local_emerge := emerge_point - global_position
		draw_circle(local_emerge, hit_radius + 14.0, Color(1.0, 0.25, 0.3, 0.28))
		draw_arc(local_emerge, hit_radius + 16.0, 0.0, TAU, 36, Color("#ff495c"), 3.0, true)
		draw_arc(local_emerge, hit_radius + 4.0, 0.0, TAU, 28, Color("#ffd16b"), 2.0, true)

	if telegraph_time > 0.0:
		var warning_color := Color("#ffd16b") if not is_boss else Color("#ff344d")
		if is_boss and boss_attack_index == 0:
			draw_arc(Vector2.ZERO, 250.0, 0.0, TAU, 56, warning_color, 3.0, true)
		elif is_boss and boss_attack_index == 1:
			draw_circle(Vector2(-105.0, 12.0), 26.0, Color(warning_color, 0.34))
			draw_circle(Vector2(105.0, 12.0), 26.0, Color(warning_color, 0.34))
		elif model_kind == "bomb_squad":
			draw_circle(Vector2.ZERO, BOMB_SQUAD_BLAST_RADIUS, Color(1.0, 0.25, 0.22, 0.14))
			draw_arc(Vector2.ZERO, BOMB_SQUAD_BLAST_RADIUS, 0.0, TAU, 48, Color("#ff6b4a"), 2.5, true)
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
