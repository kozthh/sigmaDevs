class_name SkeletonBrain
extends "res://scripts/enemy/brains/enemy_brain.gd"

enum State { IDLE, WINDUP, RECOVER }

var state := State.IDLE


func _tick_behavior(delta: float, direction: Vector2, distance: float) -> void:
	if distance > data.skeleton_chase_range:
		_set_velocity(direction * movement.speed)
	elif distance < data.skeleton_retreat_range:
		_set_velocity(-direction * movement.speed * data.skeleton_retreat_speed_multiplier)
	else:
		_set_velocity(Vector2.ZERO)
	if state == State.RECOVER:
		attack_timer -= delta
		if attack_timer <= 0.0:
			state = State.IDLE
		return
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			var shots: Array[Vector2] = [direction.rotated(-data.skeleton_spread_angle), direction, direction.rotated(data.skeleton_spread_angle)]
			fire_requested.emit(actor.global_position, shots, data.skeleton_shot_damage, data.skeleton_shot_speed)
			state = State.RECOVER
			attack_timer = data.skeleton_recover_time
			attack_cooldown = data.skeleton_attack_cooldown
	elif distance < data.skeleton_trigger_range and attack_cooldown <= 0.0:
		telegraph_time = data.skeleton_telegraph_time
		state = State.WINDUP


func is_cooldown_active() -> bool:
	return state != State.WINDUP


func wants_attack_animation() -> bool:
	return telegraph_time > 0.0 or state == State.RECOVER
