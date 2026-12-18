class_name BombSquadBrain
extends "res://scripts/enemy/brains/enemy_brain.gd"

enum State { IDLE, WINDUP }

var state := State.IDLE


func _tick_behavior(delta: float, direction: Vector2, distance: float) -> void:
	if telegraph_time > 0.0:
		_set_velocity(Vector2.ZERO)
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			explosion_requested.emit(actor.global_position, data.bomb_blast_radius, data.bomb_damage, actor)
			self_damage_requested.emit(health.current_health)
		return
	_set_velocity(direction * movement.speed)
	if distance < data.bomb_trigger_distance and attack_cooldown <= 0.0:
		telegraph_time = data.bomb_telegraph_time
		state = State.WINDUP


func is_cooldown_active() -> bool:
	return state == State.IDLE
