extends SceneTree

const RoomLayouts = preload("res://scripts/room_layouts.gd")


func _initialize() -> void:
	call_deferred("_run_smoke_test")


func _run_smoke_test() -> void:
	var first_layout: Array[Dictionary] = RoomLayouts.for_seed(73421)
	var repeated_layout: Array[Dictionary] = RoomLayouts.for_seed(73421)
	if first_layout.size() != 4 or repeated_layout.size() != 4:
		_fail("A demo run must contain three standard rooms and one boss room.")
		return
	for index in range(first_layout.size()):
		if first_layout[index].get("name") != repeated_layout[index].get("name"):
			_fail("The same seed produced a different room order.")
			return
	if first_layout[0].get("name") == first_layout[1].get("name") or first_layout[1].get("name") == first_layout[2].get("name"):
		_fail("A seeded run should not repeat a hand-designed room.")
		return
	if first_layout[3].get("name") != "FLIX'S PIT":
		_fail("Flix's room must be last in the first-floor route.")
		return

	var game_scene := load("res://scenes/main.tscn") as PackedScene
	var game: Node = game_scene.instantiate()
	root.add_child(game)
	await process_frame
	if game.get("game_state") != "menu":
		_fail("The game should start at its title menu.")
		return

	game.call("_start_run")
	await process_frame
	if game.get("game_state") != "playing":
		_fail("Starting a run should enter the first room.")
		return
	if not InputMap.has_action("move_up") or not InputMap.has_action("attack_primary"):
		_fail("The project input map should define movement and primary attack.")
		return
	if not game.get("loading_overlay").visible:
		_fail("Starting a run should show the Blood Bound loading screen.")
		return
	var room_floor: Texture2D = game.get("room_floor_texture")
	if room_floor == null or room_floor.get_width() != 576 or room_floor.get_height() != 280:
		_fail("The room should use the seeded, pixel-art dungeon floor texture.")
		return
	var hud: Control = game.get("hud_panel")
	if hud.find_child("HudPortrait", true, false) == null or not game.get("hud_status").text.contains("♥"):
		_fail("The combat HUD should show the character portrait and current hearts.")
		return
	if hud.size.x < 290.0 or hud.size.y > 120.0 or game.get("hud_status").autowrap_mode != TextServer.AUTOWRAP_OFF:
		_fail("The portrait, hearts, and DNA HUD should stay in a compact horizontal layout.")
		return
	var loading_logo := game.get("loading_overlay").find_child("BloodBoundLogo", true, false) as TextureRect
	if loading_logo == null or loading_logo.texture == null or game.get("loading_segments").size() != 32:
		_fail("The loading screen should use the supplied Blood Bound artwork and segmented progress bar.")
		return
	await create_timer(0.8).timeout
	await physics_frame

	var spitter: Node
	for enemy: Node in game.get("enemies"):
		if enemy.get("enemy_kind") == "spitter":
			spitter = enemy
			break
	if spitter == null:
		_fail("A standard room should include a telegraphed ranged enemy.")
		return
	var player_model := game.get("player").get_node_or_null("CharacterModel") as AnimatedSprite2D
	var enemy_model := spitter.get_node_or_null("ModelSprite") as Sprite2D
	if player_model == null or not player_model.sprite_frames.has_animation("walk_left"):
		_fail("The player should use the supplied character spritesheet.")
		return
	var shooting_frame := player_model.sprite_frames.get_frame_texture("shoot", 0) as AtlasTexture
	if shooting_frame == null or shooting_frame.region.position.x != 641.0 or shooting_frame.region.size.x != 158.0:
		_fail("Player animation crops should exclude opaque spritesheet divider pixels.")
		return
	if enemy_model == null or enemy_model.texture == null:
		_fail("Enemies should use the supplied enemy model artwork.")
		return
	var enemy_image := enemy_model.texture.get_image()
	if enemy_image == null or enemy_image.is_empty() or enemy_image.get_pixel(0, 0).a > 0.0:
		_fail("Enemy artwork should keep its background transparent instead of showing a rectangular sprite box.")
		return
	spitter.set("attack_cooldown", 0.0)
	await physics_frame
	await physics_frame
	if spitter.get("telegraph_time") <= 0.0:
		_fail("The spitter should telegraph before firing.")
		return

	game.call("_show_pause")
	if game.get("game_state") != "paused" or not paused:
		_fail("Pause should stop the run and show the pause state.")
		return
	game.call("_resume_game")
	if game.get("game_state") != "playing" or paused:
		_fail("Resume should return to active gameplay.")
		return

	var player: Node2D = game.get("player")
	var player_start := player.global_position
	Input.action_press("move_right")
	await physics_frame
	if player_model.animation != "walk_right":
		_fail("The supplied character spritesheet should animate the player's movement.")
		return
	await physics_frame
	Input.action_release("move_right")
	if player.global_position.x <= player_start.x:
		_fail("The movement input should move the player.")
		return

	var obstacle: Rect2 = game.get("active_room").get("obstacles")[0]
	player.global_position = Vector2(obstacle.position.x - 30.0, obstacle.get_center().y)
	Input.action_press("move_right")
	for unused_frame in range(8):
		await physics_frame
	Input.action_release("move_right")
	if player.global_position.x > obstacle.position.x - 10.0:
		_fail("Room obstacles should physically block player movement.")
		return

	var blocker_enemy: Node2D = game.get("enemies")[0]
	var enemy_position_before_test := blocker_enemy.global_position
	var player_position_before_test := player.global_position
	player.set_physics_process(false)
	blocker_enemy.global_position = Vector2(obstacle.position.x - 28.0, obstacle.get_center().y)
	player.global_position = Vector2(obstacle.end.x + 80.0, obstacle.get_center().y)
	for unused_frame in range(30):
		await physics_frame
	if blocker_enemy.global_position.x + blocker_enemy.get("hit_radius") > obstacle.position.x + 1.0:
		_fail("Enemies should stop at solid room obstacles instead of passing through them.")
		return
	blocker_enemy.global_position = enemy_position_before_test
	player.global_position = player_position_before_test
	player.set_physics_process(true)

	player.global_position = Vector2(110.0, 300.0)
	Input.action_press("move_left")
	for unused_frame in range(10):
		await physics_frame
	Input.action_release("move_left")
	if player.global_position.x < 90.0:
		_fail("Arena walls should physically block player movement.")
		return

	var projectile_origin := Vector2(obstacle.position.x - 24.0, obstacle.get_center().y)
	game.call("_spawn_projectile", projectile_origin, Vector2.RIGHT, 1200.0, 1.0, "player", Color("#ff4057"), false)
	var wall_projectile: Node = game.get("projectiles")[-1]
	for unused_frame in range(3):
		await physics_frame
		await process_frame
	if is_instance_valid(wall_projectile) and not wall_projectile.get("spent"):
		_fail("Player projectiles should stop when they hit room obstacles.")
		return
	for projectile_value: Variant in game.get("projectiles").duplicate():
		if is_instance_valid(projectile_value):
			projectile_value.queue_free()
	game.get("projectiles").clear()

	Input.action_press("attack_primary")
	await physics_frame
	await physics_frame
	Input.action_release("attack_primary")
	if game.get("projectiles").is_empty():
		_fail("The Fused's primary attack should fire Tears of Blood.")
		return
	var player_projectiles: Array = []
	for projectile: Node in game.get("projectiles"):
		if projectile.faction == "player":
			player_projectiles.append(projectile)
	if player_projectiles.is_empty() or player_projectiles.back().get("speed") != 320.0:
		_fail("Player projectiles should travel slower than before.")
		return

	var melee_target: Node2D = game.get("enemies")[0]
	var health_before: float = melee_target.get("health")
	player.global_position = melee_target.global_position - Vector2(70.0, 0.0)
	Input.action_press("aim_right")
	Input.action_press("attack_secondary")
	await physics_frame
	await physics_frame
	Input.action_release("aim_right")
	Input.action_release("attack_secondary")
	if melee_target.get("health") >= health_before:
		_fail("The secondary melee attack should damage a nearby enemy.")
		return

	player.set("invulnerability_time", 0.0)
	player.global_position = melee_target.global_position
	var health_before_contact: int = player.get("health")
	game.call("_check_enemy_contact")
	if player.get("health") >= health_before_contact:
		_fail("An infected enemy reaching the player should deal contact damage.")
		return

	var hazard: Vector2 = game.get("active_room").get("hazard")
	player.set("invulnerability_time", 0.0)
	player.global_position = hazard
	game.set("hazard_cooldown", 0.0)
	var health_before_hazard: int = player.get("health")
	game.call("_apply_environmental_damage")
	if player.get("health") >= health_before_hazard:
		_fail("The environmental blood pool should damage the player.")
		return

	var initial_enemies: Array = game.get("enemies").duplicate()
	for enemy: Node in initial_enemies:
		enemy.call("take_damage", 1000.0)
	await process_frame
	if game.get("game_state") != "clear" or not game.get("door_open"):
		_fail("Clearing a room should open its exit without skipping to the reward.")
		return
	if not get_nodes_in_group("enemies").is_empty():
		_fail("Defeated enemies should be removed from the scene tree.")
		return
	player.global_position = Vector2(640.0, 580.0)
	game.call("_next_room")
	if game.get("game_state") != "clear" or game.get("room_index") != 0:
		_fail("Room progression should not be available before reaching the door.")
		return
	player.global_position = Vector2(640.0, 180.0)
	Input.action_press("move_up")
	for unused_frame in range(20):
		await physics_frame
	Input.action_release("move_up")
	if game.get("game_state") != "reward":
		_fail("Walking into the open door should reveal the room reward.")
		return

	var pickups: Array = game.get("pickups")
	for pickup: Node2D in pickups.duplicate():
		player.global_position = pickup.global_position
		game.call("_collect_dna")
	player.global_position = Vector2(640.0, 128.0)
	if game.get("dna") < 5:
		_fail("Clearing the first room should provide enough DNA for a mutation.")
		return
	game.call("_purchase_mutation", "splinter")
	if not player.get("spread_mutation") or game.get("mutations_purchased") != 1:
		_fail("The DNA purchase should apply a mutation and consume one slot.")
		return
	player.set("health", player.get("maximum_health") - 1)
	var health_before_room_transition: int = player.get("health")
	game.call("_next_room")
	await process_frame
	if player.get("health") != health_before_room_transition:
		_fail("Moving to the next room should not restore the player's health.")
		return
	await create_timer(0.8).timeout
	await physics_frame

	var tested_archetypes: Dictionary = {}
	for room_number in range(1, 4):
		var active_enemies: Array = game.get("enemies").duplicate()
		if active_enemies.is_empty():
			_fail("Every room must have an enemy or the guardian.")
			return
		for enemy: Node in active_enemies:
			var room_model := enemy.get_node_or_null("ModelSprite") as Sprite2D
			if room_model == null or room_model.texture == null:
				_fail("Every room enemy should use an imported model image.")
				return
			var model_kind: String = enemy.get("model_kind")
			if model_kind in ["fly", "slime", "skeleton", "worm", "flix"] and not tested_archetypes.has(model_kind):
				if not _verify_enemy_walk_animation(enemy, room_model):
					_fail("Animated enemies should advance walking spritesheet frames when moving.")
					return
			if model_kind != "flix" and not tested_archetypes.has(model_kind):
				match model_kind:
					"fly":
						enemy.set("attack_state", "idle")
						enemy.set("telegraph_time", 0.0)
						enemy.set("attack_cooldown", 0.0)
						enemy.call("_process_fly", 0.6, Vector2.RIGHT, 200.0)
						if enemy.get("attack_state") != "dive":
							_fail("Infected flies should telegraph and dive at the player.")
							return
					"slime":
						enemy.set("attack_state", "idle")
						enemy.set("telegraph_time", 0.0)
						enemy.set("attack_cooldown", 0.0)
						enemy.call("_process_slime", 0.4, Vector2.RIGHT, 200.0)
						if enemy.get("attack_state") != "hop":
							_fail("Infected slimes should telegraph and hop at the player.")
							return
					"skeleton":
						var projectile_count_before: int = game.get("projectiles").size()
						enemy.set("attack_state", "idle")
						enemy.set("telegraph_time", 0.0)
						enemy.set("attack_cooldown", 0.0)
						enemy.call("_process_skeleton", 0.7, Vector2.RIGHT, 300.0)
						enemy.call("_process_skeleton", 0.7, Vector2.RIGHT, 300.0)
						if game.get("projectiles").size() != projectile_count_before + 3:
							_fail("Bone skeletons should throw a three-bone spread after telegraphing.")
							return
						for shot: Node in game.get("projectiles").duplicate():
							shot.queue_free()
						game.get("projectiles").clear()
					"worm":
						enemy.set("attack_state", "idle")
						enemy.set("telegraph_time", 0.0)
						enemy.set("attack_cooldown", 0.0)
						enemy.call("_process_worm", 0.6, Vector2.RIGHT, 200.0)
						if enemy.get("attack_state") != "burrow":
							_fail("Infected worms should burrow before their lunge.")
							return
					"bomb_squad":
						enemy.set("attack_state", "idle")
						enemy.set("telegraph_time", 0.0)
						enemy.set("attack_cooldown", 0.0)
						enemy.call("_process_bomb_squad", 0.73, Vector2.RIGHT, 200.0)
						if enemy.get("attack_state") != "rush":
							_fail("Bomb Squad enemies should warn before rushing.")
							return
						var health_before_blast: int = player.get("health")
						var invulnerability_before_blast: float = player.get("invulnerability_time")
						player.set("health", player.get("maximum_health"))
						player.set("invulnerability_time", 0.0)
						game.call("_on_enemy_explosion", player.global_position, 10.0, 1, enemy)
						if player.get("health") != player.get("maximum_health") - 1:
							_fail("Bomb Squad explosions should damage the player within the blast radius.")
							return
						player.set("health", health_before_blast)
						player.set("invulnerability_time", invulnerability_before_blast)
						enemy.call("_process_bomb_squad", 0.7, Vector2.RIGHT, 200.0)
						if not enemy.get("defeated_once"):
							_fail("Bomb Squad rushes should end in a damaging explosion.")
							return
				tested_archetypes[model_kind] = true
		if room_number == 3:
			var guardian: Node = active_enemies[0]
			if guardian.get("model_kind") != "flix":
				_fail("The floor guardian should use Flix's supplied boss artwork.")
				return
			guardian.call("_fire_flix_scream", false)
			if game.get("projectiles").size() != 8:
				_fail("Flix's scream should send a readable eight-shot wave.")
				return
			for shot: Node in game.get("projectiles").duplicate():
				shot.queue_free()
			game.get("projectiles").clear()
			guardian.set("health", guardian.get("maximum_health") * 0.49)
			guardian.call("_fire_flix_scream", true)
			if game.get("projectiles").size() != 12:
				_fail("Flix's enraged scream should send a faster twelve-shot wave.")
				return
			for shot: Node in game.get("projectiles").duplicate():
				shot.queue_free()
			game.get("projectiles").clear()
			guardian.set("boss_attack_index", 1)
			guardian.set("attack_state", "idle")
			guardian.set("attack_cooldown", 0.0)
			guardian.set("telegraph_time", 0.0)
			guardian.call("_process_flix", 0.0, Vector2.RIGHT, 200.0)
			guardian.call("_process_flix", 0.63, Vector2.RIGHT, 200.0)
			if guardian.get("attack_state") != "lunge":
				_fail("Flix should telegraph and perform its lunging bite.")
				return
			guardian.set("attack_state", "idle")
			guardian.set("attack_timer", 0.0)
			var summons: Array[Vector2] = [Vector2(510.0, 330.0), Vector2(770.0, 330.0)]
			guardian.emit_signal("minions_requested", summons)
			var more_summons: Array[Vector2] = []
			for summon_index in range(8):
				more_summons.append(Vector2(500.0 + float(summon_index) * 30.0, 400.0))
			game.call("_on_boss_minions_requested", more_summons)
			var living_minions := 0
			for enemy: Node in game.get("enemies"):
				if enemy.get("is_minion") and not enemy.get("defeated_once"):
					living_minions += 1
			if living_minions != 4:
				_fail("Flix summons should remain capped at four living minions.")
				return
			guardian.set("health", 1.0)
			for shot_index in range(2):
				game.call("_spawn_projectile", guardian.global_position, Vector2.RIGHT, 450.0, 1.0, "player", Color("#ff4057"), false)
			game.call("_update_projectile_hits")
			if game.get("game_state") != "victory" or not game.get("projectiles").is_empty():
				_fail("Defeating Flix with an active projectile must end safely and clear remaining shots.")
				return
		for enemy: Node in active_enemies:
			enemy.call("take_damage", 1000.0)
		await process_frame
		if room_number < 3:
			if game.get("game_state") != "clear" or not game.get("door_open"):
				_fail("A cleared combat room should open its exit door.")
				return
			player.global_position = Vector2(640.0, 180.0)
			Input.action_press("move_up")
			for unused_frame in range(20):
				await physics_frame
			Input.action_release("move_up")
			if game.get("game_state") != "reward":
				_fail("The next room should be reachable by walking to its open door.")
				return
			game.call("_next_room")
			await process_frame
			await create_timer(0.8).timeout
			await physics_frame
		elif game.get("game_state") != "victory":
			_fail("Defeating the guardian should end the demo in victory.")
			return
	if tested_archetypes.size() != 5:
		_fail("The seeded demo route should cover all five distinct common-enemy archetypes.")
		return

	game.call("_return_to_menu")
	await process_frame
	var character_picker: OptionButton = game.get("character_select")
	character_picker.select(1)
	game.call("_start_run")
	await process_frame
	await create_timer(0.8).timeout
	await physics_frame
	var ripper: Node2D = game.get("player")
	if ripper.get("character_name") != "The Ripper" or ripper.get("health") != 2:
		_fail("The Ripper should start with two hearts and the correct character.")
		return
	var ripper_target: Node2D = game.get("enemies")[0]
	var ripper_target_health: float = ripper_target.get("health")
	ripper.global_position = ripper_target.global_position - Vector2(75.0, 0.0)
	Input.action_press("aim_right")
	Input.action_press("attack_primary")
	await physics_frame
	await physics_frame
	Input.action_release("aim_right")
	Input.action_release("attack_primary")
	if ripper_target.get("health") >= ripper_target_health:
		_fail("The Ripper's primary attack should use the Spine Sword Chainsaw melee.")
		return
	ripper.set("leech_mutation", true)
	ripper.call("take_damage", 2)
	if game.get("game_state") != "game_over" or ripper.get("health") != 0:
		_fail("Lethal damage should leave the player in the game-over state.")
		return
	var enemy_defeated_after_death := Node2D.new()
	game.add_child(enemy_defeated_after_death)
	game.call("_on_enemy_defeated", enemy_defeated_after_death, 2)
	ripper.call("heal", 3)
	if ripper.get("health") != 0 or game.get("game_state") != "game_over":
		_fail("Enemy kills and healing must not revive the player after death.")
		return

	game.call("_return_to_menu")
	game.queue_free()
	await process_frame
	print("Blood Bound demo smoke test passed.")
	call_deferred("_quit_success")


func _verify_enemy_walk_animation(enemy: Node, room_model: Sprite2D) -> bool:
	if not room_model.region_enabled:
		return false
	enemy.set("animation_name", "idle")
	enemy.set("animation_timer", 0.0)
	enemy.set("hurt_anim_time", 0.0)
	enemy.set("attack_state", "idle")
	enemy.set("telegraph_time", 0.0)
	enemy.set("velocity", Vector2(66.0, 0.0))
	enemy.call("_update_enemy_animation", 0.016)
	var first_walk_rect: Rect2 = room_model.region_rect
	if enemy.get("animation_name") != "walk":
		return false
	enemy.call("_update_enemy_animation", 0.15)
	var second_walk_rect: Rect2 = room_model.region_rect
	enemy.set("velocity", Vector2.ZERO)
	return second_walk_rect != first_walk_rect


func _fail(message: String) -> void:
	push_error(message)
	call_deferred("_quit_failure")


func _quit_success() -> void:
	quit(0)


func _quit_failure() -> void:
	quit(1)
