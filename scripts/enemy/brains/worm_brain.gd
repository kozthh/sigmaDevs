class_name WormBrain
extends "res://scripts/enemy/brains/enemy_brain.gd"

enum State { IDLE, WINDUP, BURROW, TUNNEL, EMERGE_WARN, EMERGE, RECOVER }

var state := State.IDLE


func _tick_behavior(delta: float, direction: Vector2, distance: float) -> void:
	if state == State.BURROW:
		_emit_combat_flags(false, false)
		_set_velocity(Vector2.ZERO)
		attack_timer -= delta
		if attack_timer <= 0.0:
			state = State.TUNNEL
			attack_timer = data.worm_tunnel_time
			body_collision_enabled_changed.emit(false)
		return
	if state == State.TUNNEL:
		_emit_combat_flags(false, false)
		body_collision_enabled_changed.emit(false)
		_set_velocity(direction * movement.speed * data.worm_tunnel_speed_multiplier)
		attack_timer -= delta
		if attack_timer <= 0.0:
			emerge_point = movement.find_safe_emerge_point(
				actor.global_position,
				actor,
				data.worm_emerge_search_step,
				data.worm_emerge_search_rings,
				data.worm_emerge_search_directions,
				data.worm_emerge_fallback
			)
			emerge_point_locked.emit(emerge_point)
			_set_velocity(Vector2.ZERO)
			state = State.EMERGE_WARN
			attack_timer = data.worm_emerge_warn_time
		return
	if state == State.EMERGE_WARN:
		_emit_combat_flags(false, false)
		body_collision_enabled_changed.emit(false)
		_set_velocity(Vector2.ZERO)
		emerge_point_locked.emit(emerge_point)
		attack_timer -= delta
		if attack_timer <= 0.0:
			body_collision_enabled_changed.emit(true)
			_emit_combat_flags(true, true)
			state = State.EMERGE
			attack_timer = data.worm_surface_time
		return
	if state == State.EMERGE:
		_emit_combat_flags(true, true)
		body_collision_enabled_changed.emit(true)
		_set_velocity(Vector2.ZERO)
		attack_timer -= delta
		if attack_timer <= 0.0:
			state = State.RECOVER
			attack_timer = data.worm_recover_time
			attack_cooldown = data.worm_attack_cooldown
		return
	if state == State.RECOVER:
		_emit_combat_flags(true, true)
		body_collision_enabled_changed.emit(true)
		attack_timer -= delta
		_set_velocity(direction * movement.speed * data.worm_recover_speed_multiplier)
		if attack_timer <= 0.0:
			state = State.IDLE
		return

	_emit_combat_flags(true, true)
	body_collision_enabled_changed.emit(true)
	if telegraph_time > 0.0:
		_set_velocity(Vector2.ZERO)
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			state = State.BURROW
			attack_timer = data.worm_burrow_time
			_emit_combat_flags(false, false)
		return

	_set_velocity(direction * movement.speed * data.worm_chase_speed_multiplier)
	if distance < data.worm_trigger_distance and attack_cooldown <= 0.0:
		telegraph_time = data.worm_telegraph_time
		state = State.WINDUP


func is_cooldown_active() -> bool:
	return state == State.IDLE or state == State.RECOVER


func should_clamp_interior() -> bool:
	return state == State.TUNNEL or state == State.EMERGE_WARN


func is_underground_visual() -> bool:
	return state == State.TUNNEL or state == State.EMERGE_WARN


func is_emerge_warning() -> bool:
	return state == State.EMERGE_WARN


func get_worm_animation_state(is_moving: bool) -> String:
	if state == State.BURROW:
		return "burrow"
	if state == State.TUNNEL or state == State.EMERGE_WARN:
		return "tunnel"
	if state == State.EMERGE:
		return "emerge"
	if telegraph_time > 0.0:
		return "attack"
	return "walk" if is_moving else "idle"
