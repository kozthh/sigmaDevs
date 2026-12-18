class_name TargetingComponent
extends Node

signal target_changed(target: Node2D)

var target: Node2D


func set_target(new_target: Node2D) -> void:
	target = new_target
	target_changed.emit(target)


func has_target() -> bool:
	return target != null


func direction_from(origin: Vector2) -> Vector2:
	if target == null:
		return Vector2.RIGHT
	var to_target := target.global_position - origin
	return to_target.normalized() if to_target.length() > 0.001 else Vector2.RIGHT


func distance_from(origin: Vector2) -> float:
	if target == null:
		return 0.0
	return target.global_position.distance_to(origin)
