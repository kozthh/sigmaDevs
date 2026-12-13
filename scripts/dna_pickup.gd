extends Node2D

var value := 2
var phase := 0.0


func _ready() -> void:
	add_to_group("dna_pickups")
	phase = float(get_instance_id() % 1000) * 0.01


func _process(delta: float) -> void:
	phase += delta * 2.2
	queue_redraw()


func _draw() -> void:
	var bob := sin(phase) * 3.0
	var shard := PackedVector2Array([
		Vector2(0.0, -11.0 + bob),
		Vector2(8.0, -1.0 + bob),
		Vector2(3.0, 10.0 + bob),
		Vector2(-6.0, 5.0 + bob)
	])
	draw_circle(Vector2.ZERO, 14.0, Color(0.8, 0.1, 0.2, 0.18))
	draw_colored_polygon(shard, Color("#ef4160"))
	draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[0]]), Color("#ffd1be"), 1.5, true)
	draw_circle(Vector2(-2.0, -1.0 + bob), 2.0, Color("#fff0dd"))
