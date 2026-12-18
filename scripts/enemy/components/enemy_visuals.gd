class_name EnemyVisuals
extends Node2D

const EnemyBrainScript = preload("res://scripts/enemy/brains/enemy_brain.gd")
const TargetingComponentScript = preload("res://scripts/enemy/components/targeting_component.gd")
const HealthComponentScript = preload("res://scripts/enemy/components/health_component.gd")

const ENEMY_MODELS := {
	"fly": preload("res://assets/models/enemies/infected_fly/walking/infected_fly_walk_1.png"),
	"slime": preload("res://assets/models/enemies/infected_slime/walking/slimepng.png"),
	"skeleton": preload("res://assets/models/enemies/bone_skeleton/walking/skeleton.png"),
	"worm": preload("res://assets/models/enemies/infected_worm/wormpng.png"),
	"bomb_squad": preload("res://assets/models/enemies/bomb_squad/runner/idle/bomb_squad.png"),
	"flix": preload("res://assets/models/enemies/boss/flix/walking/flix_walk_1.png")
}
const ENEMY_SCALES := {
	"fly": 0.20,
	"slime": 0.22,
	"skeleton": 0.24,
	"worm": 0.28,
	"bomb_squad": 0.59,
	"flix": 0.95
}
const ENEMY_ANIMATIONS := {
	"fly": {
		"idle": {"frames": [Rect2(37, 37, 263, 260), Rect2(373, 37, 263, 260), Rect2(709, 37, 262, 260), Rect2(1040, 37, 268, 260)], "fps": 8.0, "loop": true},
		"walk": {"frames": [Rect2(1366, 37, 301, 260), Rect2(1719, 37, 261, 260), Rect2(2037, 37, 285, 260), Rect2(2369, 37, 282, 260)], "fps": 10.0, "loop": true},
		"attack": {"frames": [Rect2(28, 334, 274, 281), Rect2(368, 334, 274, 281), Rect2(701, 334, 275, 281), Rect2(1039, 334, 273, 281)], "fps": 8.0, "loop": true},
		"hurt": {"frames": [Rect2(1350, 334, 310, 281), Rect2(1687, 334, 310, 281), Rect2(2040, 334, 290, 281), Rect2(2373, 334, 291, 281)], "fps": 12.0, "loop": false}
	},
	"slime": {
		"idle": {"frames": [Rect2(31, 220, 267, 258), Rect2(367, 220, 268, 258), Rect2(694, 220, 289, 258), Rect2(1038, 220, 269, 258)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1359, 220, 298, 258), Rect2(1720, 220, 225, 258), Rect2(2051, 220, 227, 258), Rect2(2366, 220, 302, 258)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(20, 644, 279, 246), Rect2(344, 644, 321, 246), Rect2(692, 644, 351, 246), Rect2(1044, 644, 261, 246)], "fps": 8.0, "loop": false},
		"hurt": {"frames": [Rect2(1376, 644, 283, 246), Rect2(1714, 644, 286, 246), Rect2(2052, 644, 270, 246), Rect2(2377, 644, 284, 246)], "fps": 12.0, "loop": false}
	},
	"skeleton": {
		"idle": {"frames": [Rect2(0, 0, 336, 378), Rect2(336, 0, 336, 378), Rect2(672, 0, 336, 378), Rect2(1008, 0, 336, 378)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1344, 0, 336, 378), Rect2(1680, 0, 336, 378), Rect2(2016, 0, 336, 378), Rect2(2352, 0, 336, 378)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(0, 378, 336, 378), Rect2(336, 378, 336, 378), Rect2(672, 378, 336, 378)], "fps": 3.2, "loop": false},
		"hurt": {"frames": [Rect2(1344, 378, 336, 378), Rect2(1680, 378, 336, 378), Rect2(2016, 378, 336, 378), Rect2(2352, 378, 336, 378)], "fps": 12.0, "loop": false}
	},
	"worm": {
		"idle": {"frames": [Rect2(35, 82, 260, 212), Rect2(377, 82, 241, 212), Rect2(736, 82, 218, 212), Rect2(1068, 82, 218, 212)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1381, 82, 263, 212), Rect2(1696, 82, 301, 212), Rect2(2028, 82, 312, 212), Rect2(2370, 82, 303, 212)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(59, 384, 215, 202), Rect2(341, 384, 327, 202), Rect2(686, 384, 312, 202), Rect2(1071, 384, 214, 202)], "fps": 8.0, "loop": false},
		"burrow": {"frames": [Rect2(1346, 384, 330, 202), Rect2(1731, 384, 252, 202), Rect2(2048, 384, 278, 202), Rect2(2397, 384, 245, 202)], "fps": 9.0, "loop": false},
		"tunnel": {"frames": [Rect2(2397, 384, 245, 202)], "fps": 1.0, "loop": true},
		"emerge": {"frames": [Rect2(35, 82, 260, 212), Rect2(377, 82, 241, 212), Rect2(736, 82, 218, 212), Rect2(1068, 82, 218, 212)], "fps": 9.0, "loop": false},
		"hurt": {"frames": [Rect2(24, 701, 301, 168), Rect2(366, 701, 284, 168)], "fps": 10.0, "loop": false}
	},
	"bomb_squad": {
		"idle": {"texture": preload("res://assets/models/enemies/bomb_squad/runner/idle/bomb_squad.png"), "frames": [Rect2(0, 0, 184, 121)], "fps": 1.0, "loop": true, "scale": 0.59},
		"walk": {"texture": preload("res://assets/models/enemies/bomb_squad/runner/walking/bomberPNG.png"), "frames": [Rect2(0, 71, 305, 281), Rect2(367, 71, 275, 281), Rect2(697, 71, 278, 281), Rect2(1039, 71, 274, 281), Rect2(1360, 71, 285, 281), Rect2(1702, 71, 290, 281), Rect2(2036, 71, 287, 281), Rect2(2364, 71, 309, 281)], "fps": 10.0, "loop": true, "scale": 0.254}
	},
	"flix": {
		"idle": {"frames": [Rect2(69, 159, 251, 217), Rect2(392, 159, 253, 217), Rect2(715, 159, 252, 217), Rect2(1031, 159, 252, 217)], "fps": 6.0, "loop": true},
		"walk": {"frames": [Rect2(1396, 159, 277, 217), Rect2(1716, 159, 276, 217), Rect2(2039, 159, 275, 217), Rect2(2377, 159, 255, 217)], "fps": 8.0, "loop": true},
		"attack": {"frames": [Rect2(42, 663, 305, 214), Rect2(365, 663, 311, 214), Rect2(687, 663, 312, 214), Rect2(1008, 663, 311, 214)], "fps": 7.0, "loop": true},
		"summon": {"frames": [Rect2(1389, 663, 324, 214), Rect2(1714, 663, 302, 214), Rect2(2016, 663, 339, 214), Rect2(2361, 663, 271, 214)], "fps": 7.0, "loop": true},
		"hurt": {"frames": [Rect2(53, 1162, 264, 222), Rect2(378, 1162, 276, 222), Rect2(704, 1162, 276, 222), Rect2(1017, 1162, 279, 222)], "fps": 10.0, "loop": false}
	}
}

var model_kind := "fly"
var hit_radius := 17.0
var is_boss := false
var show_health_bar := false
var bomb_blast_radius := 112.0
var actor: Node2D
var brain: EnemyBrainScript
var targeting: TargetingComponentScript
var health: HealthComponentScript
var model_sprite: Sprite2D
var damage_flash := 0.0
var hurt_anim_time := 0.0
var animation_name := "idle"
var animation_timer := 0.0


func configure(p_model_kind: String, p_hit_radius: float, p_is_boss: bool, p_show_health_bar: bool, p_bomb_blast_radius: float) -> void:
	model_kind = p_model_kind
	hit_radius = p_hit_radius
	is_boss = p_is_boss
	show_health_bar = p_show_health_bar
	bomb_blast_radius = p_bomb_blast_radius
	model_sprite = get_node_or_null("ModelSprite") as Sprite2D
	if model_sprite == null:
		model_sprite = Sprite2D.new()
		model_sprite.name = "ModelSprite"
		add_child(model_sprite)
	model_sprite.texture = ENEMY_MODELS.get(model_kind) as Texture2D
	var visual_scale: float = ENEMY_SCALES.get(model_kind, 0.56)
	if ENEMY_ANIMATIONS.has(model_kind):
		model_sprite.region_enabled = true
		model_sprite.region_rect = ENEMY_ANIMATIONS[model_kind]["idle"]["frames"][0]
		model_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	else:
		model_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	model_sprite.scale = Vector2.ONE * visual_scale


func bind_refs(p_actor: Node2D, p_brain: EnemyBrainScript, p_targeting: TargetingComponentScript, p_health: HealthComponentScript) -> void:
	actor = p_actor
	brain = p_brain
	targeting = p_targeting
	health = p_health


func play_hit() -> void:
	damage_flash = 0.12
	hurt_anim_time = 0.28


func begin_frame(delta: float, facing_left: bool) -> void:
	damage_flash = maxf(damage_flash - delta, 0.0)
	if model_sprite == null:
		return
	model_sprite.flip_h = facing_left
	if damage_flash > 0.0:
		model_sprite.modulate = Color("#fff0e8")
	elif model_kind == "worm" and brain != null and brain.is_underground_visual():
		model_sprite.modulate = Color(1.0, 1.0, 1.0, 0.62)
	elif model_kind == "bomb_squad" and brain != null and brain.telegraph_time > 0.0:
		var pulse := 0.5 + 0.5 * sin(brain.telegraph_time * TAU * 4.0)
		model_sprite.modulate = Color("#ff6b4a").lerp(Color("#ffd0c0"), pulse)
	else:
		model_sprite.modulate = Color.WHITE


func update_animation(delta: float, velocity: Vector2) -> void:
	var animations: Dictionary = ENEMY_ANIMATIONS.get(model_kind, {})
	if model_sprite == null or animations.is_empty():
		return
	hurt_anim_time = maxf(hurt_anim_time - delta, 0.0)
	var next_animation := _resolve_animation_state(velocity)
	if not animations.has(next_animation):
		next_animation = "idle"

	var anim_data: Dictionary = animations[next_animation]
	if next_animation != animation_name:
		animation_name = next_animation
		animation_timer = 0.0
		var anim_texture: Variant = anim_data.get("texture")
		if anim_texture is Texture2D:
			model_sprite.texture = anim_texture
		if anim_data.has("scale"):
			model_sprite.scale = Vector2.ONE * float(anim_data["scale"])
	else:
		animation_timer += delta

	var frames: Array = anim_data["frames"]
	var fps: float = anim_data["fps"]
	var loop: bool = anim_data["loop"]
	var raw_index := int(animation_timer * fps)
	var frame_index := raw_index % frames.size() if loop else mini(raw_index, frames.size() - 1)
	model_sprite.region_rect = frames[frame_index]


func _resolve_animation_state(velocity: Vector2) -> String:
	if model_kind == "bomb_squad":
		if brain != null and brain.telegraph_time > 0.0:
			return "idle"
		return "walk" if velocity.length_squared() > 1.0 else "idle"
	if hurt_anim_time > 0.0:
		return "hurt"
	if is_boss:
		if brain != null and brain.telegraph_time > 0.0:
			if brain.boss_attack_index == 1:
				return "summon"
			if brain.boss_attack_index == 0:
				return "attack"
		return "walk" if velocity.length_squared() > 1.0 else "idle"
	if model_kind == "worm":
		if brain != null:
			return brain.get_worm_animation_state(velocity.length_squared() > 1.0)
	if brain != null and brain.wants_attack_animation():
		return "attack"
	if velocity.length_squared() > 1.0:
		return "walk"
	return "idle"


func _draw() -> void:
	if brain == null or actor == null or targeting == null or health == null:
		return
	if model_kind == "worm" and brain.is_emerge_warning():
		var local_emerge := brain.emerge_point - actor.global_position
		draw_circle(local_emerge, hit_radius + 14.0, Color(1.0, 0.25, 0.3, 0.28))
		draw_arc(local_emerge, hit_radius + 16.0, 0.0, TAU, 36, Color("#ff495c"), 3.0, true)
		draw_arc(local_emerge, hit_radius + 4.0, 0.0, TAU, 28, Color("#ffd16b"), 2.0, true)

	if brain.telegraph_time > 0.0:
		var warning_color := Color("#ffd16b") if not is_boss else Color("#ff344d")
		if is_boss and brain.boss_attack_index == 0:
			draw_arc(Vector2.ZERO, 250.0, 0.0, TAU, 56, warning_color, 3.0, true)
		elif is_boss and brain.boss_attack_index == 1:
			draw_circle(Vector2(-105.0, 12.0), 26.0, Color(warning_color, 0.34))
			draw_circle(Vector2(105.0, 12.0), 26.0, Color(warning_color, 0.34))
		elif model_kind == "bomb_squad":
			draw_circle(Vector2.ZERO, bomb_blast_radius, Color(1.0, 0.25, 0.22, 0.14))
			draw_arc(Vector2.ZERO, bomb_blast_radius, 0.0, TAU, 48, Color("#ff6b4a"), 2.5, true)
		elif targeting.target != null:
			var aim := (targeting.target.global_position - actor.global_position).normalized()
			draw_line(Vector2.ZERO, aim * (hit_radius + 105.0), warning_color, 3.0, true)
			draw_arc(Vector2.ZERO, hit_radius + 12.0, 0.0, TAU, 32, warning_color, 2.0, true)

	if show_health_bar:
		if is_boss:
			var bar_width := 128.0
			draw_rect(Rect2(-bar_width * 0.5, -137.0, bar_width, 7.0), Color("#25131b"))
			draw_rect(Rect2(-bar_width * 0.5, -137.0, bar_width * health.current_health / health.maximum_health, 7.0), Color("#ef4653"))
		else:
			var bar_width := 34.0
			draw_rect(Rect2(-bar_width * 0.5, -hit_radius - 24.0, bar_width, 4.0), Color("#25131b"))
			draw_rect(Rect2(-bar_width * 0.5, -hit_radius - 24.0, bar_width * health.current_health / health.maximum_health, 4.0), Color("#ef5961"))
