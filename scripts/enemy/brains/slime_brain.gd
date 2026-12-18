class_name SlimeBrain
extends "res://scripts/enemy/brains/enemy_brain.gd"

enum State { IDLE, WINDUP, HOP, RECOVER }

var state := State.IDLE


func _tick_behavior(delta: float, direction: Vector2, distance: float) -> void:
	if state == State.HOP:
		attack_timer -= delta
		_set_velocity(attack_direction * movement.speed * data.slime_hop_speed_multiplier)
		if attack_timer <= 0.0:
			state = State.RECOVER
			attack_timer = data.slime_recover_time
		return
	if state == State.RECOVER:
		attack_timer -= delta
		_set_velocity(direction * movement.speed * data.slime_recover_speed_multiplier)
		if attack_timer <= 0.0:
			state = State.IDLE
		return
	var speed_multiplier := data.slime_far_speed_multiplier if distance > data.slime_near_distance else data.slime_near_speed_multiplier
	_set_velocity(direction * movement.speed * speed_multiplier)
	if distance < data.slime_trigger_distance and attack_cooldown <= 0.0 and telegraph_time <= 0.0:
		telegraph_time = data.slime_telegraph_time
		state = State.WINDUP
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			attack_direction = direction
			state = State.HOP
			attack_timer = data.slime_hop_time
			attack_cooldown = data.slime_attack_cooldown


func is_cooldown_active() -> bool:
	return state != State.HOP


func wants_attack_animation() -> bool:
	return telegraph_time > 0.0 or state in [State.WINDUP, State.HOP, State.RECOVER]
