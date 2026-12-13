extends Node2D

var direction := Vector2.RIGHT
var speed := 420.0
var damage := 1.0
var faction := "player"
var projectile_color := Color("#ff4057")
var remaining_lifetime := 2.8
var hit_radius := 8.0
var piercing := false
var hit_targets: Array[int] = []
var spent := false


func configure(shot_direction: Vector2, shot_speed: float, shot_damage: float, shot_faction: String, shot_color: Color, can_pierce: bool) -> void:
	direction = shot_direction.normalized()
	speed = shot_speed
	damage = shot_damage
	faction = shot_faction
	projectile_color = shot_color
	piercing = can_pierce


func _process(delta: float) -> void:
	if spent:
		return
	var previous_position := global_position
	var next_position := previous_position + direction * speed * delta
	var query := PhysicsRayQueryParameters2D.create(previous_position, next_position, 2)
	var collision := get_world_2d().direct_space_state.intersect_ray(query)
	if not collision.is_empty():
		spent = true
		queue_free()
		return
	global_position = next_position
	remaining_lifetime -= delta
	if remaining_lifetime <= 0.0 or global_position.x < 54.0 or global_position.x > 1226.0 or global_position.y < 82.0 or global_position.y > 680.0:
		spent = true
		queue_free()
	queue_redraw()


func has_hit(target_id: int) -> bool:
	return hit_targets.has(target_id)


func register_hit(target_id: int) -> void:
	hit_targets.append(target_id)
	if not piercing:
		spent = true
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, hit_radius + 5.0, Color(projectile_color, 0.18))
	draw_circle(Vector2.ZERO, hit_radius, projectile_color)
	draw_circle(-direction * 3.0, hit_radius * 0.45, Color("#fff0d6"))
