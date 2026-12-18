class_name EnemyBrain
extends Node

const EnemyDataScript = preload("res://scripts/enemy/enemy_data.gd")
const HealthComponentScript = preload("res://scripts/enemy/components/health_component.gd")
const TargetingComponentScript = preload("res://scripts/enemy/components/targeting_component.gd")
const MovementComponentScript = preload("res://scripts/enemy/components/movement_component.gd")

signal fire_requested(origin: Vector2, directions: Array[Vector2], damage: float, speed: float)
signal minions_requested(positions: Array[Vector2])
signal explosion_requested(center: Vector2, radius: float, damage: int, source: Node2D)
signal self_damage_requested(amount: float)
signal combat_flags_changed(contact: bool, vulnerable: bool)
signal body_collision_enabled_changed(enabled: bool)
signal emerge_point_locked(point: Vector2)

var data: EnemyDataScript
var actor: CharacterBody2D
var health: HealthComponentScript
var targeting: TargetingComponentScript
var movement: MovementComponentScript
var telegraph_time := 0.0
var attack_cooldown := 1.5
var attack_timer := 0.0
var attack_direction := Vector2.RIGHT
var boss_attack_index := 0
var emerge_point := Vector2.ZERO


func setup(p_actor: CharacterBody2D, p_data: EnemyDataScript, p_health: HealthComponentScript, p_targeting: TargetingComponentScript, p_movement: MovementComponentScript) -> void:
	actor = p_actor
	data = p_data
	health = p_health
	targeting = p_targeting
	movement = p_movement
	attack_cooldown = data.attack_cooldown


func tick(delta: float, direction: Vector2, distance: float) -> void:
	_tick_behavior(delta, direction, distance)
	if is_cooldown_active():
		attack_cooldown -= delta


func _tick_behavior(_delta: float, _direction: Vector2, _distance: float) -> void:
	pass


func is_cooldown_active() -> bool:
	return true


func should_clamp_interior() -> bool:
	return false


func is_underground_visual() -> bool:
	return false


func is_emerge_warning() -> bool:
	return false


func wants_attack_animation() -> bool:
	return telegraph_time > 0.0


func get_worm_animation_state(_is_moving: bool) -> String:
	return ""


func _set_velocity(velocity: Vector2) -> void:
	movement.set_velocity(actor, velocity)


func _emit_combat_flags(contact: bool, vulnerable: bool) -> void:
	combat_flags_changed.emit(contact, vulnerable)
