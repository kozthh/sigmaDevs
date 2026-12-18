class_name EnemyActor
extends CharacterBody2D

signal fire_requested(origin: Vector2, directions: Array[Vector2], damage: float, speed: float)
signal minions_requested(positions: Array[Vector2])
signal explosion_requested(center: Vector2, radius: float, damage: int, source: Node2D)
signal defeated(enemy: Node2D, dna_value: int)
signal health_changed(current: float, maximum: float)

const ENEMY_DATA := {
	"fly": preload("res://resources/enemies/fly.tres"),
	"slime": preload("res://resources/enemies/slime.tres"),
	"skeleton": preload("res://resources/enemies/skeleton.tres"),
	"worm": preload("res://resources/enemies/worm.tres"),
	"bomb_squad": preload("res://resources/enemies/bomb_squad.tres"),
	"flix": preload("res://resources/enemies/flix.tres")
}
const EnemyDataScript = preload("res://scripts/enemy/enemy_data.gd")
const HealthComponentScript = preload("res://scripts/enemy/components/health_component.gd")
const TargetingComponentScript = preload("res://scripts/enemy/components/targeting_component.gd")
const MovementComponentScript = preload("res://scripts/enemy/components/movement_component.gd")
const EnemyVisualsScript = preload("res://scripts/enemy/components/enemy_visuals.gd")
const EnemyBrainScript = preload("res://scripts/enemy/brains/enemy_brain.gd")
const FALLBACK_BRAIN := preload("res://scripts/enemy/brains/fly_brain.gd")
const SOLID_COLLISION_MASK := 2

@export var show_health_bar := false
var enemy_kind := "stalker"
var model_kind := "fly"
var is_boss := false
var is_minion := false
var defeated_once := false
var can_damage_contact := true
var data: EnemyDataScript
var health_component: HealthComponentScript
var targeting_component: TargetingComponentScript
var movement_component: MovementComponentScript
var visuals: EnemyVisualsScript
var brain: EnemyBrainScript
var _bound := false

var target: Node2D:
	get:
		if targeting_component == null:
			return null
		return targeting_component.target
	set(value):
		if targeting_component != null:
			targeting_component.set_target(value)

var health: float:
	get:
		if health_component == null:
			return 0.0
		return health_component.current_health
	set(value):
		if health_component != null:
			health_component.set_health(value)

var maximum_health: float:
	get:
		if health_component == null:
			return 0.0
		return health_component.maximum_health

var movement_speed: float:
	get:
		if movement_component == null:
			return 0.0
		return movement_component.speed
	set(value):
		if movement_component != null:
			movement_component.speed = value

var hit_radius: float:
	get:
		if movement_component == null:
			return 0.0
		return movement_component.hit_radius
	set(value):
		if movement_component != null:
			movement_component.hit_radius = value

var can_take_damage: bool:
	get:
		if health_component == null:
			return true
		return health_component.damage_enabled
	set(value):
		if health_component != null:
			health_component.damage_enabled = value

var emerge_point: Vector2:
	get:
		if brain == null:
			return Vector2.ZERO
		return brain.emerge_point


func configure(kind: String, player_target: Node2D, visual_kind: String = "") -> void:
	_bind_components()
	enemy_kind = kind
	model_kind = visual_kind if not visual_kind.is_empty() else ("flix" if kind == "guardian" else ("skeleton" if kind == "spitter" else "fly"))
	is_boss = kind == "guardian"
	if is_boss:
		model_kind = "flix"
		data = ENEMY_DATA.get("flix") as EnemyDataScript
	else:
		data = ENEMY_DATA.get(model_kind) as EnemyDataScript
		if data == null or data.is_boss:
			data = EnemyDataScript.new()
	if data == null:
		data = EnemyDataScript.new()
	show_health_bar = data.show_health_bar
	defeated_once = false
	can_damage_contact = true
	targeting_component.set_target(player_target)
	health_component.setup(data.maximum_health)
	movement_component.configure(data.movement_speed, data.hit_radius)
	visuals.configure(model_kind, data.hit_radius, is_boss, show_health_bar, data.bomb_blast_radius)
	_configure_collision(data.hit_radius)
	_create_brain(data)
	visuals.bind_refs(self, brain, targeting_component, health_component)


func _bind_components() -> void:
	if _bound:
		return
	health_component = get_node("HealthComponent") as HealthComponentScript
	targeting_component = get_node("TargetingComponent") as TargetingComponentScript
	movement_component = get_node("MovementComponent") as MovementComponentScript
	visuals = get_node("Visuals") as EnemyVisualsScript
	_bound = true
	health_component.health_changed.connect(_on_health_changed)
	health_component.damaged.connect(_on_health_damaged)
	health_component.died.connect(_on_health_died)


func _configure_collision(radius: float) -> void:
	var collision := get_node_or_null("Collision") as CollisionShape2D
	if collision == null:
		return
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape


func _create_brain(enemy_data: EnemyDataScript) -> void:
	if brain != null:
		brain.queue_free()
		brain = null
	var script_resource: Script = enemy_data.brain_script
	if script_resource == null:
		script_resource = FALLBACK_BRAIN
	brain = script_resource.new() as EnemyBrainScript
	brain.name = "Brain"
	add_child(brain)
	brain.setup(self, enemy_data, health_component, targeting_component, movement_component)
	brain.fire_requested.connect(_on_brain_fire)
	brain.minions_requested.connect(_on_brain_minions)
	brain.explosion_requested.connect(_on_brain_explosion)
	brain.self_damage_requested.connect(take_damage)
	brain.combat_flags_changed.connect(_on_brain_combat_flags_changed)
	brain.body_collision_enabled_changed.connect(_on_brain_body_collision_changed)
	brain.emerge_point_locked.connect(_on_brain_emerge_point_locked)


func _ready() -> void:
	_bind_components()
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = SOLID_COLLISION_MASK
	health_changed.emit(health_component.current_health, health_component.maximum_health)


func set_room_obstacles(obstacles: Array) -> void:
	_bind_components()
	movement_component.set_obstacles(obstacles)


func _physics_process(delta: float) -> void:
	if targeting_component.target == null or defeated_once:
		return
	var direction := targeting_component.direction_from(global_position)
	var distance := targeting_component.distance_from(global_position)
	visuals.begin_frame(delta, direction.x < 0.0)
	brain.tick(delta, direction, distance)
	visuals.update_animation(delta, velocity)
	movement_component.move(self, brain.should_clamp_interior())
	visuals.queue_redraw()


func take_damage(amount: float) -> void:
	if defeated_once or health_component == null or not health_component.damage_enabled:
		return
	health_component.apply_damage(amount)


func _on_health_changed(current: float, maximum: float) -> void:
	health_changed.emit(current, maximum)


func _on_health_damaged(_amount: float, _current: float) -> void:
	if visuals != null:
		visuals.play_hit()


func _on_health_died() -> void:
	defeated_once = true
	var dna_value := data.dna_value if data != null else 2
	defeated.emit(self, dna_value)


func _on_brain_fire(origin: Vector2, directions: Array[Vector2], damage: float, speed: float) -> void:
	fire_requested.emit(origin, directions, damage, speed)


func _on_brain_minions(positions: Array[Vector2]) -> void:
	minions_requested.emit(positions)


func _on_brain_explosion(center: Vector2, radius: float, damage: int, source: Node2D) -> void:
	explosion_requested.emit(center, radius, damage, source)


func _on_brain_combat_flags_changed(contact: bool, vulnerable: bool) -> void:
	can_damage_contact = contact
	if health_component != null:
		health_component.damage_enabled = vulnerable


func _on_brain_body_collision_changed(enabled: bool) -> void:
	collision_mask = SOLID_COLLISION_MASK if enabled else 0


func _on_brain_emerge_point_locked(point: Vector2) -> void:
	global_position = point
