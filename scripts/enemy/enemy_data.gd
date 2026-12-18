class_name EnemyData
extends Resource

@export var model_kind := ""
@export var brain_script: Script
@export var maximum_health := 4.0
@export var movement_speed := 104.0
@export var hit_radius := 18.0
@export var attack_cooldown := 1.0
@export var dna_value := 2
@export var show_health_bar := false
@export var is_boss := false

@export_group("Slime")
@export var slime_trigger_distance := 340.0
@export var slime_near_distance := 100.0
@export var slime_telegraph_time := 0.38
@export var slime_hop_time := 0.32
@export var slime_recover_time := 0.3
@export var slime_attack_cooldown := 1.8
@export var slime_hop_speed_multiplier := 2.45
@export var slime_recover_speed_multiplier := 0.4
@export var slime_far_speed_multiplier := 0.72
@export var slime_near_speed_multiplier := 0.35

@export_group("Skeleton")
@export var skeleton_trigger_range := 510.0
@export var skeleton_chase_range := 330.0
@export var skeleton_retreat_range := 195.0
@export var skeleton_retreat_speed_multiplier := 0.85
@export var skeleton_telegraph_time := 0.65
@export var skeleton_recover_time := 0.24
@export var skeleton_attack_cooldown := 1.75
@export var skeleton_spread_angle := 0.15
@export var skeleton_shot_damage := 0.8
@export var skeleton_shot_speed := 320.0

@export_group("Worm")
@export var worm_trigger_distance := 440.0
@export var worm_telegraph_time := 0.52
@export var worm_burrow_time := 0.44
@export var worm_tunnel_time := 0.9
@export var worm_tunnel_speed_multiplier := 1.35
@export var worm_emerge_warn_time := 0.45
@export var worm_surface_time := 0.44
@export var worm_recover_time := 0.45
@export var worm_attack_cooldown := 1.9
@export var worm_recover_speed_multiplier := 0.55
@export var worm_chase_speed_multiplier := 0.75
@export var worm_emerge_search_step := 24.0
@export var worm_emerge_search_rings := 10
@export var worm_emerge_search_directions := 16
@export var worm_emerge_fallback := Vector2(640.0, 580.0)

@export_group("Bomb Squad")
@export var bomb_trigger_distance := 155.0
@export var bomb_telegraph_time := 0.72
@export var bomb_blast_radius := 112.0
@export var bomb_damage := 1

@export_group("Flix")
@export var flix_telegraph_time := 0.82
@export var flix_telegraph_enraged_time := 0.62
@export var flix_scream_cooldown := 1.8
@export var flix_scream_enraged_cooldown := 1.45
@export var flix_summon_cooldown := 2.8
@export var flix_summon_enraged_cooldown := 2.3
@export var flix_enrage_threshold := 0.5
@export var flix_chase_range := 245.0
@export var flix_retreat_range := 150.0
@export var flix_retreat_speed_multiplier := 0.5
@export var flix_scream_shots := 8
@export var flix_scream_enraged_shots := 12
@export var flix_scream_damage := 1.0
@export var flix_scream_speed := 230.0
@export var flix_scream_enraged_speed := 265.0
@export var flix_summon_offset := Vector2(105.0, 12.0)
