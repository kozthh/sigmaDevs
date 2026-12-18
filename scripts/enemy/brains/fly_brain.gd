class_name FlyBrain
extends "res://scripts/enemy/brains/enemy_brain.gd"


func _tick_behavior(_delta: float, direction: Vector2, _distance: float) -> void:
	telegraph_time = 0.0
	attack_timer = 0.0
	_set_velocity(direction * movement.speed)
