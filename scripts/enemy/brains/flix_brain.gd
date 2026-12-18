class_name FlixBrain
extends "res://scripts/enemy/brains/enemy_brain.gd"

enum Phase { READY, TELEGRAPH }

var phase := Phase.READY


func _tick_behavior(delta: float, direction: Vector2, distance: float) -> void:
	var enraged := health.current_health <= health.maximum_health * data.flix_enrage_threshold
	if distance > data.flix_chase_range:
		_set_velocity(direction * movement.speed)
	elif distance < data.flix_retreat_range:
		_set_velocity(-direction * movement.speed * data.flix_retreat_speed_multiplier)
	else:
		_set_velocity(Vector2.ZERO)
	if telegraph_time > 0.0:
		telegraph_time -= delta
		if telegraph_time <= 0.0:
			if boss_attack_index == 0:
				fire_flix_scream(enraged)
				attack_cooldown = data.flix_scream_enraged_cooldown if enraged else data.flix_scream_cooldown
			else:
				var offset := data.flix_summon_offset
				var positions: Array[Vector2] = [
					(actor.global_position + Vector2(-offset.x, offset.y)).clamp(movement.arena_min, movement.arena_max),
					(actor.global_position + Vector2(offset.x, offset.y)).clamp(movement.arena_min, movement.arena_max)
				]
				minions_requested.emit(positions)
				attack_cooldown = data.flix_summon_enraged_cooldown if enraged else data.flix_summon_cooldown
			boss_attack_index = (boss_attack_index + 1) % 2
			phase = Phase.READY
	elif attack_cooldown <= 0.0:
		telegraph_time = data.flix_telegraph_enraged_time if enraged else data.flix_telegraph_time
		phase = Phase.TELEGRAPH


func fire_flix_scream(enraged: bool) -> void:
	var shot_count := data.flix_scream_enraged_shots if enraged else data.flix_scream_shots
	var shots: Array[Vector2] = []
	for index in range(shot_count):
		shots.append(Vector2.RIGHT.rotated(TAU * float(index) / float(shot_count)))
	var speed := data.flix_scream_enraged_speed if enraged else data.flix_scream_speed
	fire_requested.emit(actor.global_position, shots, data.flix_scream_damage, speed)
