class_name MovementComponent
extends Node

const ARENA_INTERIOR_MIN := Vector2(80.0, 116.0)
const ARENA_INTERIOR_MAX := Vector2(1200.0, 644.0)
const OBSTACLE_CLEARANCE := 4.0
const SOLID_COLLISION_MASK := 2

var speed := 90.0
var hit_radius := 17.0
var arena_min := Vector2(86.0, 125.0)
var arena_max := Vector2(1194.0, 635.0)
var room_obstacles: Array[Rect2] = []


func configure(p_speed: float, p_hit_radius: float) -> void:
	speed = p_speed
	hit_radius = p_hit_radius


func set_obstacles(obstacles: Array) -> void:
	room_obstacles.clear()
	for obstacle_value: Variant in obstacles:
		if obstacle_value is Rect2:
			room_obstacles.append(obstacle_value)


func set_velocity(body: CharacterBody2D, velocity: Vector2) -> void:
	body.velocity = velocity


func move(body: CharacterBody2D, use_interior_clamp: bool) -> void:
	body.move_and_slide()
	if use_interior_clamp:
		var margin := hit_radius + OBSTACLE_CLEARANCE
		body.global_position = body.global_position.clamp(ARENA_INTERIOR_MIN + Vector2.ONE * margin, ARENA_INTERIOR_MAX - Vector2.ONE * margin)
	else:
		body.global_position = body.global_position.clamp(arena_min, arena_max)


func find_safe_emerge_point(desired: Vector2, actor: Node2D, search_step: float, search_rings: int, search_directions: int, fallback: Vector2) -> Vector2:
	var margin := hit_radius + OBSTACLE_CLEARANCE
	var min_pos := ARENA_INTERIOR_MIN + Vector2.ONE * margin
	var max_pos := ARENA_INTERIOR_MAX - Vector2.ONE * margin
	var clamped := desired.clamp(min_pos, max_pos)
	if _is_safe_surface_point(clamped, min_pos, max_pos, margin, actor):
		return clamped
	for ring in range(1, search_rings + 1):
		var search_radius := float(ring) * search_step
		for step_index in range(search_directions):
			var angle := TAU * float(step_index) / float(search_directions)
			var candidate := (clamped + Vector2.RIGHT.rotated(angle) * search_radius).clamp(min_pos, max_pos)
			if _is_safe_surface_point(candidate, min_pos, max_pos, margin, actor):
				return candidate
	var fallback_point := fallback.clamp(min_pos, max_pos)
	if _is_safe_surface_point(fallback_point, min_pos, max_pos, margin, actor):
		return fallback_point
	return clamped


func _is_safe_surface_point(candidate: Vector2, min_pos: Vector2, max_pos: Vector2, margin: float, actor: Node2D) -> bool:
	if candidate.x < min_pos.x or candidate.x > max_pos.x or candidate.y < min_pos.y or candidate.y > max_pos.y:
		return false
	for obstacle: Rect2 in room_obstacles:
		if obstacle.grow(margin).has_point(candidate):
			return false
	if actor.is_inside_tree() and actor.get_world_2d() != null:
		var shape := CircleShape2D.new()
		shape.radius = hit_radius + 2.0
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = shape
		query.transform = Transform2D(0.0, candidate)
		query.collision_mask = SOLID_COLLISION_MASK
		if not actor.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true
