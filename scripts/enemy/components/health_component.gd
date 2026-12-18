class_name HealthComponent
extends Node

signal health_changed(current: float, maximum: float)
signal damaged(amount: float, current: float)
signal died

@export var maximum_health := 3.0
@export var damage_enabled := true
var current_health := 3.0
var _death_emitted := false


func setup(max_health: float) -> void:
	maximum_health = max_health
	current_health = max_health
	damage_enabled = true
	_death_emitted = false


func set_health(value: float) -> void:
	current_health = value
	if current_health > 0.0:
		_death_emitted = false


func apply_damage(amount: float) -> bool:
	if not damage_enabled or _death_emitted:
		return false
	current_health = maxf(current_health - amount, 0.0)
	health_changed.emit(current_health, maximum_health)
	damaged.emit(amount, current_health)
	if current_health <= 0.0:
		_death_emitted = true
		died.emit()
	return true


func heal(amount: float) -> void:
	current_health = minf(current_health + amount, maximum_health)
	health_changed.emit(current_health, maximum_health)
