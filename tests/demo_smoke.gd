extends SceneTree

const RoomLayouts = preload("res://scripts/room_layouts.gd")
const EnemyScene = preload("res://scenes/enemy.tscn")
const EnemyActorScript = preload("res://scripts/enemy.gd")
const EnemyBrainScript = preload("res://scripts/enemy/brains/enemy_brain.gd")
const EnemyVisualsScript = preload("res://scripts/enemy/components/enemy_visuals.gd")
const SlimeBrainScript = preload("res://scripts/enemy/brains/slime_brain.gd")
const SkeletonBrainScript = preload("res://scripts/enemy/brains/skeleton_brain.gd")
const WormBrainScript = preload("res://scripts/enemy/brains/worm_brain.gd")
const BombSquadBrainScript = preload("res://scripts/enemy/brains/bomb_squad_brain.gd")
const FlixBrainScript = preload("res://scripts/enemy/brains/flix_brain.gd")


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
	var title_panel: Control = game.get("title_panel")
	var home_background := title_panel.find_child("HomeBackground", true, false) as TextureRect
	if home_background == null or home_background.texture == null:
		_fail("The title screen should use the supplied Blood Bound home background.")
		return
	if home_background.texture.get_width() != 2688 or home_background.texture.get_height() != 1512:
		_fail("The home background should use the full 2688x1512 artwork.")
		return
	if not home_background.size.is_equal_approx(Vector2(1280.0, 720.0)) or home_background.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR:
		_fail("The home background should fill the viewport and use painted-art filtering.")
		return
	var play_hotspot := title_panel.find_child("PlayHotspot", true, false) as Button
	var characters_hotspot := title_panel.find_child("CharactersHotspot", true, false) as Button
	if play_hotspot == null or characters_hotspot == null or play_hotspot.size.x < 200.0 or characters_hotspot.size.x < 200.0:
		_fail("The baked PLAY and CHARACTERS buttons should have usable click hotspots.")
		return
	var menu_preview_sprite := title_panel.find_child("PreviewCharacter", true, false) as TextureRect
	var menu_preview_frames: Array = game.get("menu_preview_frames")
	if menu_preview_sprite == null or menu_preview_sprite.texture == null or menu_preview_frames.size() != 8:
		_fail("The title screen should show the eight-frame animated character preview.")
		return
	if menu_preview_sprite.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST:
		_fail("The character preview should use crisp nearest-neighbour pixel filtering.")
		return
	if not menu_preview_sprite.custom_minimum_size.is_equal_approx(Vector2(336.0, 378.0)) or not menu_preview_sprite.size.is_equal_approx(Vector2(336.0, 378.0)):
		_fail("The character preview should use an exact half-scale pixel-art size.")
		return
	var first_preview_frame := menu_preview_frames[0] as AtlasTexture
	if first_preview_frame == null or not first_preview_frame.region.size.is_equal_approx(Vector2(672.0, 756.0)):
		_fail("The character preview should slice the supplied 4x2 home animation sheet.")
		return
	var side_panel := title_panel.find_child("MenuSidePanel", true, false) as Control
	if side_panel == null or not Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)).encloses(side_panel.get_global_rect()):
		_fail("The seed and preview column should stay inside the 1280x720 viewport.")
		return
	game.set("menu_preview_time", 0.0)
	game.set("menu_preview_index", 0)
	var preview_texture_before := menu_preview_sprite.texture
	game.call("_update_menu_preview", 0.2)
	if int(game.get("menu_preview_index")) != 1 or menu_preview_sprite.texture == preview_texture_before:
		_fail("The menu preview should advance animation frames while the title screen is active.")
		return
	characters_hotspot.pressed.emit()
	var character_label := title_panel.find_child("PreviewCharacterName", true, false) as Label
	if character_label == null or not character_label.text.contains("RIPPER") or not menu_preview_sprite.modulate.is_equal_approx(Color("#ffb08a")):
		_fail("The CHARACTERS hotspot should update the preview tint and character label immediately.")
		return
	characters_hotspot.pressed.emit()
	if not character_label.text.contains("FUSED") or not menu_preview_sprite.modulate.is_equal_approx(Color.WHITE):
		_fail("Cycling characters should restore the Fused preview styling.")
		return
	var seed_edit := title_panel.find_child("SeedEdit", true, false) as LineEdit
	var seed_randomize := title_panel.find_child("SeedRandomizeButton", true, false) as Button
	var menu_error := title_panel.find_child("MenuErrorLabel", true, false) as Label
	if seed_edit == null or seed_randomize == null or menu_error == null:
		_fail("The title screen should expose a seed section with validation feedback.")
		return
	var original_seed := int(game.get("run_seed"))
	seed_randomize.pressed.emit()
	if not seed_edit.text.strip_edges().is_valid_int():
		_fail("The RANDOM seed button should produce a valid integer seed.")
		return
	seed_edit.text = "not-a-seed"
	game.call("_start_run")
	if game.get("game_state") != "menu" or not menu_error.text.contains("Seed"):
		_fail("Starting with an invalid seed should stay on the menu and explain the error.")
		return
	seed_edit.text = str(original_seed)
	game.call("_return_to_menu")
	await process_frame
	play_hotspot.pressed.emit()
	await process_frame
	if game.get("game_state") != "playing":
		_fail("Starting a run should enter the first room.")
		return
	if title_panel.visible:
		_fail("Starting a run should hide the title screen.")
		return
	var preview_index_at_start := int(game.get("menu_preview_index"))
	game.call("_update_menu_preview", 1.0)
	if int(game.get("menu_preview_index")) != preview_index_at_start:
		_fail("The menu preview should stop updating once gameplay starts.")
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
	if spitter.get("show_health_bar"):
		_fail("Regular enemies should not show health bars.")
		return
	var player_model := game.get("player").get_node_or_null("CharacterModel") as AnimatedSprite2D
	var enemy_model := spitter.get_node_or_null("Visuals/ModelSprite") as Sprite2D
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
	var spitter_brain := spitter.get_node("Brain")
	spitter_brain.set("attack_cooldown", 0.0)
	await physics_frame
	await physics_frame
	if spitter_brain.get("telegraph_time") <= 0.0:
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

	var pool: Dictionary = game.get_script().get_script_constant_map()["MUTATION_POOL"]
	var offers: Array = game.get("offered_mutations")
	if offers.size() != 3:
		_fail("The reward panel should offer three mutations.")
		return
	for index in range(offers.size()):
		for other in range(index + 1, offers.size()):
			if offers[index] == offers[other]:
				_fail("Reward offers should be unique.")
				return
		var offer_id: String = offers[index]
		if offer_id not in pool or not (player.get("character_name") in pool[offer_id]["characters"]):
			_fail("Reward offers should be valid for the current character.")
			return
		var offer_button: Button = game.get("mutation_buttons")[index]
		if not offer_button.visible or not offer_button.text.contains("DNA") or not offer_button.text.contains("\n"):
			_fail("Each offered mutation should show its name, cost, and effect.")
			return
	var chosen: String = offers[0]
	var chosen_cost: int = pool[chosen]["cost"]
	var dna_before_purchase: int = game.get("dna")
	game.call("_purchase_mutation", chosen)
	if game.get("mutations_purchased") != 1 or not player.get("owned_mutations").has(chosen):
		_fail("The DNA purchase should apply a mutation and consume one slot.")
		return
	if game.get("dna") != dna_before_purchase - chosen_cost:
		_fail("A purchased mutation should cost its listed DNA price.")
		return
	if chosen in game.get("offered_mutations"):
		_fail("Purchased mutations should leave the offer list.")
		return
	var first_purchased_button: Button = game.get("mutation_buttons")[0]
	if first_purchased_button.text.begins_with(pool[chosen]["name"]):
		_fail("Purchased mutations should leave the offer list.")
		return

	var dna_before_sip: int = maxi(int(game.get("dna")), 10)
	game.set("dna", dna_before_sip)
	player.set("health", player.get("maximum_health") - 1)
	var health_before_sip: int = player.get("health")
	game.call("_purchase_blood_sip")
	if player.get("health") != health_before_sip + 1 or not game.get("blood_sip_used") or game.get("dna") != dna_before_sip - 2:
		_fail("Blood Sip should trade 2 DNA for one heart without using a slot.")
		return
	game.call("_purchase_blood_sip")
	if player.get("health") != health_before_sip + 1:
		_fail("Blood Sip should be usable only once per room.")
		return
	var sip_button: Button = game.get("blood_sip_button")
	game.set("blood_sip_used", false)
	player.set("health", player.get("maximum_health"))
	game.call("_refresh_reward_buttons")
	if not sip_button.disabled or not sip_button.text.contains("FULL HEALTH"):
		_fail("Blood Sip should be disabled at full health.")
		return
	game.set("dna", 0)
	player.set("health", player.get("maximum_health") - 1)
	game.call("_refresh_reward_buttons")
	if not sip_button.text.contains("NOT ENOUGH DNA"):
		_fail("Blood Sip should report insufficient DNA.")
		return
	var first_unaffordable_button: Button = game.get("mutation_buttons")[0]
	if not first_unaffordable_button.disabled or not first_unaffordable_button.text.contains("NOT ENOUGH DNA"):
		_fail("Mutation buttons should report insufficient DNA.")
		return

	game.set("dna", 99)
	game.call("_refresh_reward_buttons")
	var second_offer: String = game.get("offered_mutations")[0]
	game.call("_purchase_mutation", second_offer)
	if game.get("mutations_purchased") != 2:
		_fail("A second mutation should fill both run-wide slots.")
		return
	game.call("_refresh_reward_buttons")
	for index in range(game.get("offered_mutations").size()):
		var full_button: Button = game.get("mutation_buttons")[index]
		if not full_button.disabled or not full_button.text.contains("MUTATION SLOTS FULL"):
			_fail("Mutations should be disabled once both slots are full.")
			return
	if game.get("continue_button").disabled:
		_fail("Continue should stay available after both slots are full.")
		return

	player.set("attack_speed_multiplier", 1.2)
	player.set("primary_cooldown", 0.0)
	player.call("_attack_ranged")
	if not is_equal_approx(player.get("primary_cooldown"), 0.2):
		_fail("Frenzy should scale the ranged attack cooldown.")
		return

	player.set("health", player.get("maximum_health"))
	var maximum_before_bone: int = player.get("maximum_health")
	game.call("_apply_mutation", "bone_plating")
	if player.get("maximum_health") != maximum_before_bone + 1 or player.get("health") != maximum_before_bone + 1:
		_fail("Bone Plating should add one max heart and restore one heart.")
		return
	var speed_before_quick: float = player.get("move_speed")
	game.call("_apply_mutation", "quick_nerves")
	if not is_equal_approx(player.get("move_speed"), speed_before_quick * 1.15):
		_fail("Quick Nerves should raise movement speed by 15%.")
		return
	var multiplier_before_frenzy: float = player.get("attack_speed_multiplier")
	game.call("_apply_mutation", "frenzy")
	if not is_equal_approx(player.get("attack_speed_multiplier"), multiplier_before_frenzy * 1.2):
		_fail("Frenzy should raise attack speed by 20%.")
		return
	player.set("spread_mutation", false)
	game.call("_apply_mutation", "splinter")
	player.set("leech_mutation", false)
	game.call("_apply_mutation", "leech")
	if not player.get("spread_mutation") or not player.get("leech_mutation"):
		_fail("Splintered Blood and Flesh Knit should apply their combat effects.")
		return

	var dna_before_room_transition: int = game.get("dna")
	var health_before_room_transition: int = player.get("health")
	game.call("_next_room")
	await process_frame
	if player.get("health") != health_before_room_transition:
		_fail("Moving to the next room should not restore the player's health.")
		return
	if game.get("dna") != dna_before_room_transition:
		_fail("Unspent DNA should carry into the next room.")
		return
	await create_timer(0.8).timeout
	await physics_frame

	var tested_archetypes: Dictionary = {}
	for room_number in range(1, 4):
		if room_number == 2:
			if not await _run_gradual_regular_room_test(game, player):
				return
			player.global_position = Vector2(640.0, 180.0)
			Input.action_press("move_up")
			for unused_frame in range(20):
				await physics_frame
			Input.action_release("move_up")
			if game.get("game_state") != "reward":
				_fail("The next room should be reachable by walking to its open door.")
				return
			if game.get("blood_sip_used"):
				_fail("Blood Sip should reset for each room reward.")
				return
			for offer: String in game.get("offered_mutations"):
				if player.get("owned_mutations").has(offer):
					_fail("Owned mutations should not be offered again.")
					return
			game.call("_next_room")
			await process_frame
			await create_timer(0.8).timeout
			await physics_frame
			continue
		var active_enemies: Array = game.get("enemies").duplicate()
		if active_enemies.is_empty():
			_fail("Every room must have an enemy or the guardian.")
			return
		for enemy: Node in active_enemies:
			var room_model := enemy.get_node_or_null("Visuals/ModelSprite") as Sprite2D
			if room_model == null or room_model.texture == null:
				_fail("Every room enemy should use an imported model image.")
				return
			var model_kind: String = enemy.get("model_kind")
			if not tested_archetypes.has(model_kind):
				if not _test_enemy_archetype(game, player, enemy, model_kind):
					return
				if model_kind != "flix":
					tested_archetypes[model_kind] = true
		if room_number == 3:
			var guardian: Node = active_enemies[0]
			if guardian.get("model_kind") != "flix":
				_fail("The floor guardian should use Flix's supplied boss artwork.")
				return
			if not guardian.get("show_health_bar"):
				_fail("The floor guardian should show its health bar.")
				return
			if not _living_regulars(game).is_empty():
				_fail("Room 4 should start with Flix alone and spawn its regular enemies gradually.")
				return
			if int(game.get("gradual_total")) != 20 or int(game.get("gradual_spawned")) != 0:
				_fail("Room 4 should schedule exactly twenty regular enemies alongside Flix.")
				return
			game.call("_update_hud")
			if int(game.call("_enemies_left")) != 21:
				_fail("Room 4's enemy count should include the unspawned quota plus the living guardian.")
				return
			if str(game.get("hud_room").text).contains("Enemies left"):
				_fail("The HUD should not display an enemy counter.")
				return
			var guardian_brain := guardian.get_node("Brain") as FlixBrainScript
			guardian_brain.fire_flix_scream(false)
			if game.get("projectiles").size() != 8:
				_fail("Flix's scream should send a readable eight-shot wave.")
				return
			for shot: Node in game.get("projectiles").duplicate():
				shot.queue_free()
			game.get("projectiles").clear()
			guardian.set("health", guardian.get("maximum_health") * 0.49)
			guardian_brain.fire_flix_scream(true)
			if game.get("projectiles").size() != 12:
				_fail("Flix's enraged scream should send a faster twelve-shot wave.")
				return
			for shot: Node in game.get("projectiles").duplicate():
				shot.queue_free()
			game.get("projectiles").clear()
			guardian_brain.boss_attack_index = 1
			guardian_brain.phase = FlixBrainScript.Phase.READY
			guardian_brain.attack_cooldown = 0.0
			guardian_brain.telegraph_time = 0.0
			guardian_brain.tick(0.0, Vector2.RIGHT, 200.0)
			if not is_equal_approx(guardian_brain.telegraph_time, 0.62):
				_fail("Flix should use faster enraged telegraph timing below half health.")
				return
			guardian_brain.tick(0.63, Vector2.RIGHT, 200.0)
			if guardian_brain.phase != FlixBrainScript.Phase.READY or guardian_brain.boss_attack_index != 0:
				_fail("Flix should rotate between scream ring and slime summons without lunging.")
				return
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
			game.call("_update_hud")
			if int(game.get("gradual_spawned")) != 0 or int(game.call("_enemies_left")) != 21:
				_fail("Flix's summoned slimes must not count toward room 4's quota or enemy count.")
				return
			if str(game.get("hud_room").text).contains("Enemies left"):
				_fail("The HUD should not display an enemy counter.")
				return
			var plan_size: int = (game.get("gradual_plan") as Array).size()
			var saved_spawned: int = int(game.get("gradual_spawned"))
			var saved_wave_index: int = int(game.get("gradual_wave_index"))
			game.set("gradual_spawned", int(game.get("gradual_total")))
			game.set("gradual_wave_index", plan_size)
			if game.call("_room_clear_condition_met"):
				_fail("Room 4 must not clear with its spawned quota exhausted while Flix lives.")
				return
			game.set("gradual_spawned", saved_spawned)
			game.set("gradual_wave_index", saved_wave_index)
			guardian.set("health", 1.0)
			for shot_index in range(2):
				game.call("_spawn_projectile", guardian.global_position, Vector2.RIGHT, 450.0, 1.0, "player", Color("#ff4057"), false)
			game.call("_update_projectile_hits")
			await process_frame
			if game.get("game_state") == "victory":
				_fail("Room 4 must wait for its full spawned quota even if Flix dies first.")
				return
			if game.get("boss_enemy") != null:
				_fail("Flix should be removed when defeated.")
				return
			var minions_after_boss := 0
			for enemy: Node in game.get("enemies"):
				if enemy.get("is_minion") and not enemy.get("defeated_once"):
					minions_after_boss += 1
			if minions_after_boss != 0:
				_fail("Flix's summoned slimes should be removed when Flix dies.")
				return
			game.call("_update_hud")
			if int(game.call("_enemies_left")) != 20:
				_fail("Unspawned regular enemies should remain in the enemy count after Flix dies.")
				return
			if str(game.get("hud_room").text).contains("Enemies left"):
				_fail("The HUD should not display an enemy counter.")
				return
			if not await _drain_gradual_room(game):
				return
			if game.get("game_state") != "victory":
				_fail("Room 4 should end in victory once Flix and all twenty regular enemies are dead.")
				return
			if int(game.get("gradual_spawned")) != 20:
				_fail("Room 4 should spawn exactly twenty regular enemies.")
				return
		else:
			for enemy: Node in active_enemies:
				enemy.call("take_damage", 1000.0)
			await process_frame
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
			if game.get("blood_sip_used"):
				_fail("Blood Sip should reset for each room reward.")
				return
			for offer: String in game.get("offered_mutations"):
				if player.get("owned_mutations").has(offer):
					_fail("Owned mutations should not be offered again.")
					return
			game.call("_next_room")
			await process_frame
			await create_timer(0.8).timeout
			await physics_frame
	for model_kind in ["fly", "slime", "skeleton", "worm", "bomb_squad"]:
		if tested_archetypes.has(model_kind):
			continue
		var probe_enemy := EnemyScene.instantiate() as EnemyActorScript
		probe_enemy.configure("stalker", player, model_kind)
		probe_enemy.set_room_obstacles(game.get("active_room").get("obstacles", []))
		probe_enemy.global_position = Vector2(640.0, 520.0)
		game.add_child(probe_enemy)
		await process_frame
		probe_enemy.set_physics_process(false)
		var probe_sprite := probe_enemy.get_node_or_null("Visuals/ModelSprite") as Sprite2D
		if probe_sprite == null or probe_sprite.texture == null:
			_fail("Every common enemy archetype should use an imported model image.")
			return
		if not _verify_enemy_walk_animation(probe_enemy, probe_sprite):
			_fail("Animated enemies should advance walking spritesheet frames when moving.")
			return
		if not _test_enemy_archetype(game, player, probe_enemy, model_kind):
			return
		tested_archetypes[model_kind] = true
		probe_enemy.queue_free()
		await process_frame
	if tested_archetypes.size() != 5:
		_fail("The seeded demo route should cover all five distinct common-enemy archetypes.")
		return

	game.call("_return_to_menu")
	await process_frame
	if not title_panel.visible or int(game.get("menu_preview_index")) > 1 or float(game.get("menu_preview_time")) > 0.5:
		_fail("Returning to the title screen should reset and resume the preview.")
		return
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
	var ripper_owned: Array = ripper.get("owned_mutations")
	if game.get("dna") != 0 or game.get("mutations_purchased") != 0 or not ripper_owned.is_empty():
		_fail("Starting a new run should reset DNA, mutation slots, and owned mutations.")
		return
	var ripper_eligible: Array = game.call("_eligible_mutation_ids")
	if "splinter" in ripper_eligible or "leech" not in ripper_eligible:
		_fail("Splintered Blood should be filtered out for The Ripper.")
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


func _test_enemy_archetype(game: Node, player: Node2D, enemy: Node, model_kind: String) -> bool:
	var room_model := enemy.get_node_or_null("Visuals/ModelSprite") as Sprite2D
	if room_model == null or room_model.texture == null:
		_fail("Every room enemy should use an imported model image.")
		return false
	if not _verify_enemy_walk_animation(enemy, room_model):
		_fail("Animated enemies should advance walking spritesheet frames when moving.")
		return false
	var brain := enemy.get_node("Brain") as EnemyBrainScript
	match model_kind:
		"fly":
			brain.telegraph_time = 0.0
			brain.attack_cooldown = 0.0
			brain.tick(0.6, Vector2.RIGHT, 200.0)
			if brain.telegraph_time > 0.0 or not enemy.get("velocity").is_equal_approx(Vector2.RIGHT * float(enemy.get("movement_speed"))):
				_fail("Infected flies should chase at base speed without diving.")
				return false
		"slime":
			var slime_brain := brain as SlimeBrainScript
			slime_brain.state = SlimeBrainScript.State.IDLE
			slime_brain.telegraph_time = 0.0
			slime_brain.attack_cooldown = 0.0
			slime_brain.tick(0.4, Vector2.RIGHT, 200.0)
			if slime_brain.state != SlimeBrainScript.State.HOP:
				_fail("Infected slimes should telegraph and hop at the player.")
				return false
		"skeleton":
			var projectile_count_before: int = game.get("projectiles").size()
			var skeleton_brain := brain as SkeletonBrainScript
			skeleton_brain.state = SkeletonBrainScript.State.IDLE
			skeleton_brain.telegraph_time = 0.0
			skeleton_brain.attack_cooldown = 0.0
			skeleton_brain.tick(0.7, Vector2.RIGHT, 300.0)
			skeleton_brain.tick(0.7, Vector2.RIGHT, 300.0)
			if game.get("projectiles").size() != projectile_count_before + 3:
				_fail("Bone skeletons should throw a three-bone spread after telegraphing.")
				return false
			for shot: Node in game.get("projectiles").duplicate():
				shot.queue_free()
			game.get("projectiles").clear()
		"worm":
			var worm_brain := brain as WormBrainScript
			worm_brain.state = WormBrainScript.State.IDLE
			worm_brain.telegraph_time = 0.0
			worm_brain.attack_cooldown = 0.0
			worm_brain.tick(0.1, Vector2.RIGHT, 200.0)
			if worm_brain.state != WormBrainScript.State.WINDUP or worm_brain.telegraph_time <= 0.0:
				_fail("Infected worms should telegraph before going underground.")
				return false
			worm_brain.tick(0.6, Vector2.RIGHT, 200.0)
			worm_brain.tick(0.5, Vector2.RIGHT, 200.0)
			if worm_brain.state != WormBrainScript.State.TUNNEL or enemy.get("can_damage_contact") or enemy.get("can_take_damage") or enemy.get("collision_mask") != 0:
				_fail("Tunneling worms should pass under obstacles without taking or dealing contact damage.")
				return false
			var worm_health_underground: float = enemy.get("health")
			enemy.call("take_damage", 5.0)
			if enemy.get("health") != worm_health_underground:
				_fail("Worms underground should take no damage.")
				return false
			var room_obstacles_for_worm: Array = game.get("active_room").get("obstacles")
			if not room_obstacles_for_worm.is_empty():
				enemy.global_position = (room_obstacles_for_worm[0] as Rect2).get_center()
			worm_brain.tick(1.0, Vector2.RIGHT, 200.0)
			if worm_brain.state != WormBrainScript.State.EMERGE_WARN:
				_fail("Tunneling worms should lock an emerge point and warn before surfacing.")
				return false
			var emerge_point: Vector2 = enemy.get("emerge_point")
			var worm_radius: float = enemy.get("hit_radius")
			for obs_rect: Rect2 in room_obstacles_for_worm:
				if obs_rect.grow(worm_radius).has_point(emerge_point):
					_fail("Worms must never surface inside an obstacle.")
					return false
			if emerge_point.x < 80.0 + worm_radius or emerge_point.x > 1200.0 - worm_radius or emerge_point.y < 116.0 + worm_radius or emerge_point.y > 644.0 - worm_radius:
				_fail("Worms must never surface inside a wall or outside the room.")
				return false
			worm_brain.tick(0.5, Vector2.RIGHT, 200.0)
			if worm_brain.state != WormBrainScript.State.EMERGE or not enemy.get("can_damage_contact") or not enemy.get("can_take_damage") or enemy.get("collision_mask") != 2:
				_fail("Worms surfacing at their emerge point should restore collision and damage states.")
				return false
			worm_brain.tick(0.5, Vector2.RIGHT, 200.0)
			if worm_brain.state != WormBrainScript.State.RECOVER:
				_fail("Worms should recover after surfacing.")
				return false
		"bomb_squad":
			var bomb_brain := brain as BombSquadBrainScript
			bomb_brain.state = BombSquadBrainScript.State.IDLE
			bomb_brain.telegraph_time = 0.0
			bomb_brain.attack_cooldown = 0.0
			bomb_brain.tick(0.1, Vector2.RIGHT, 120.0)
			if bomb_brain.state != BombSquadBrainScript.State.WINDUP or bomb_brain.telegraph_time <= 0.0 or not enemy.get("velocity").is_equal_approx(Vector2.RIGHT * float(enemy.get("movement_speed"))):
				_fail("Bomb Squad enemies should approach at base speed and telegraph before exploding.")
				return false
			var health_before_blast: int = player.get("health")
			var invulnerability_before_blast: float = player.get("invulnerability_time")
			player.set("health", player.get("maximum_health"))
			player.set("invulnerability_time", 0.0)
			game.call("_on_enemy_explosion", player.global_position, 10.0, 1, enemy)
			if player.get("health") != player.get("maximum_health") - 1:
				_fail("Bomb Squad explosions should damage the player within the blast radius.")
				return false
			player.set("health", health_before_blast)
			player.set("invulnerability_time", invulnerability_before_blast)
			bomb_brain.tick(0.8, Vector2.RIGHT, 120.0)
			if not enemy.get("defeated_once"):
				_fail("Bomb Squad enemies should detonate after their telegraph without rushing.")
				return false
	return true


func _run_gradual_regular_room_test(game: Node, player: Node2D) -> bool:
	if game.get("room_index") != 2 or game.get("game_state") != "playing":
		_fail("The third room should begin playing its gradual spawn schedule.")
		return false
	if not _living_regulars(game).is_empty():
		_fail("The third room should start empty and spawn its enemies gradually.")
		return false
	if int(game.get("gradual_total")) != 15 or int(game.get("gradual_spawned")) != 0:
		_fail("The third room should schedule exactly fifteen regular enemies.")
		return false
	if game.get("door_open"):
		_fail("The third room's exit should stay closed until its quota is spawned and killed.")
		return false
	game.call("_update_hud")
	if int(game.call("_enemies_left")) != 15:
		_fail("The third room should start at fifteen enemies left.")
		return false
	if str(game.get("hud_room").text).contains("Enemies left"):
		_fail("The HUD should not display an enemy counter.")
		return false
	var plan: Array = game.get("gradual_plan")
	var plan_total := 0
	for wave: Dictionary in plan:
		var delay := float(wave.get("delay"))
		if delay < 2.0 or delay > 4.0:
			_fail("Gradual spawn waves should wait between two and four seconds.")
			return false
		var wave_enemies: Array = wave.get("enemies")
		if wave_enemies.is_empty() or wave_enemies.size() > 3:
			_fail("Gradual spawn waves should contain one to three enemies.")
			return false
		for enemy_data: Dictionary in wave_enemies:
			if not str(enemy_data.get("model")) in ["fly", "slime", "skeleton", "worm", "bomb_squad"]:
				_fail("Gradual spawn waves should only use the five common enemy models.")
				return false
			var corner_index := int(enemy_data.get("corner_index"))
			if corner_index < 0 or corner_index > 3:
				_fail("Gradual spawn waves should target one of the four safe corners.")
				return false
		plan_total += wave_enemies.size()
	if plan_total != 15:
		_fail("The third room's gradual plan should total fifteen enemies.")
		return false
	var repeated_plan: Array = game.call("_build_gradual_plan", 2)
	if var_to_str(repeated_plan) != var_to_str(plan):
		_fail("Gradual spawn plans should be deterministic for the same run seed and room.")
		return false
	player.global_position = Vector2(640.0, 360.0)
	game.set("gradual_spawn_timer", 0.0)
	game.call("_update_gradual_spawning", 0.0)
	var warnings: Array = game.get("spawn_warnings")
	if warnings.is_empty() or warnings.size() > 3:
		_fail("Gradual spawns should begin with a one-to-three enemy warning batch.")
		return false
	if not _living_regulars(game).is_empty():
		_fail("Gradual enemies should not appear before their warning timer elapses.")
		return false
	for warning: Dictionary in warnings:
		if not _is_gradual_spawn_position(game, player, warning.get("position")):
			_fail("Gradual spawn warnings should only mark safe corners away from the player.")
			return false
	game.call("_update_gradual_spawning", 0.4)
	if int(game.get("gradual_spawned")) != 0:
		_fail("Gradual enemies should wait for their full warning time.")
		return false
	game.call("_update_gradual_spawning", 0.41)
	var spawned_after_warning := int(game.get("gradual_spawned"))
	if spawned_after_warning < 1 or spawned_after_warning > 3:
		_fail("A gradual warning should resolve into a one-to-three enemy wave.")
		return false
	var first_wave_enemies := _living_regulars(game)
	if first_wave_enemies.size() != spawned_after_warning:
		_fail("Every warned gradual enemy should spawn after its warning.")
		return false
	for enemy: Node in first_wave_enemies:
		if not str(enemy.get("model_kind")) in ["fly", "slime", "skeleton", "worm", "bomb_squad"]:
			_fail("Gradually spawned enemies should use common enemy models.")
			return false
		if not _is_gradual_spawn_position(game, player, enemy.global_position):
			_fail("Gradually spawned enemies should appear only at safe corner positions.")
			return false
	_kill_regular_enemies(game)
	await process_frame
	if game.get("game_state") != "playing" or game.get("door_open"):
		_fail("Killing the currently spawned enemies must not clear a room with unspawned enemies left.")
		return false
	if int(game.get("gradual_spawned")) >= 15:
		_fail("The early-clear check requires the third room to still have unspawned enemies.")
		return false
	var reached_cap := false
	for unused_iteration in range(40):
		game.call("_update_gradual_spawning", 10.0)
		await process_frame
		var living_count := _living_regulars(game).size()
		if living_count > 6:
			_fail("Gradual rooms should never exceed six living regular enemies.")
			return false
		if living_count == 6:
			reached_cap = true
			break
	if not reached_cap:
		_fail("The third room should eventually reach its six-enemy living cap.")
		return false
	var spawned_at_cap := int(game.get("gradual_spawned"))
	game.call("_update_gradual_spawning", 10.0)
	await process_frame
	if _living_regulars(game).size() > 6 or int(game.get("gradual_spawned")) != spawned_at_cap:
		_fail("Gradual spawning should pause while six living regular enemies remain.")
		return false
	game.call("_show_pause")
	var spawned_before_pause := int(game.get("gradual_spawned"))
	game.call("_update_gradual_spawning", 10.0)
	if int(game.get("gradual_spawned")) != spawned_before_pause:
		_fail("Paused games should not spawn enemies.")
		return false
	game.call("_resume_game")
	if not await _drain_gradual_room(game):
		return false
	if int(game.get("gradual_spawned")) != 15:
		_fail("The third room should spawn exactly fifteen regular enemies.")
		return false
	if game.get("game_state") != "clear" or not game.get("door_open"):
		_fail("The third room should open its door once all fifteen spawned enemies are dead.")
		return false
	game.call("_update_hud")
	if int(game.call("_enemies_left")) != 0:
		_fail("The third room's enemy count should reach zero when cleared.")
		return false
	if str(game.get("hud_room").text).contains("Enemies left"):
		_fail("The HUD should not display an enemy counter.")
		return false
	return true


func _drain_gradual_room(game: Node) -> bool:
	for unused_iteration in range(120):
		if game.get("game_state") != "playing":
			break
		game.set("gradual_spawn_timer", 0.0)
		game.call("_update_gradual_spawning", 10.0)
		await process_frame
		_kill_regular_enemies(game)
		await process_frame
		if int(game.get("gradual_spawned")) >= int(game.get("gradual_total")):
			var warnings: Array = game.get("spawn_warnings")
			var pending: Array = game.get("gradual_wave_pending")
			if warnings.is_empty() and pending.is_empty():
				_kill_regular_enemies(game)
				await process_frame
				return true
	_fail("Gradual spawning did not complete within the expected number of waves.")
	return false


func _kill_regular_enemies(game: Node) -> void:
	for enemy: Node in (game.get("enemies") as Array).duplicate():
		if is_instance_valid(enemy) and not enemy.get("defeated_once") and not enemy.get("is_boss") and not enemy.get("is_minion"):
			enemy.call("take_damage", 1000.0)


func _living_regulars(game: Node) -> Array:
	var regulars: Array = []
	for enemy: Node in game.get("enemies"):
		if is_instance_valid(enemy) and not enemy.get("defeated_once") and not enemy.get("is_boss") and not enemy.get("is_minion"):
			regulars.append(enemy)
	return regulars


func _is_gradual_spawn_position(game: Node, player: Node2D, spawn_position: Vector2) -> bool:
	var corners: Array = game.get_script().get_script_constant_map()["GRADUAL_SPAWN_CORNERS"]
	var on_corner := false
	for corner: Vector2 in corners:
		if corner.distance_to(spawn_position) < 0.5:
			on_corner = true
			break
	if not on_corner:
		return false
	if spawn_position.distance_to(player.global_position) < 160.0:
		return false
	for obstacle_value in game.get("active_room").get("obstacles", []):
		if (obstacle_value as Rect2).grow(30.0).has_point(spawn_position):
			return false
	return true


func _verify_enemy_walk_animation(enemy: Node, room_model: Sprite2D) -> bool:
	if not room_model.region_enabled:
		return false
	var visuals := enemy.get_node("Visuals") as EnemyVisualsScript
	var brain := enemy.get_node("Brain") as EnemyBrainScript
	visuals.animation_name = "idle"
	visuals.animation_timer = 0.0
	visuals.hurt_anim_time = 0.0
	brain.telegraph_time = 0.0
	brain.boss_attack_index = 0
	if brain is SlimeBrainScript:
		(brain as SlimeBrainScript).state = SlimeBrainScript.State.IDLE
	elif brain is SkeletonBrainScript:
		(brain as SkeletonBrainScript).state = SkeletonBrainScript.State.IDLE
	elif brain is WormBrainScript:
		(brain as WormBrainScript).state = WormBrainScript.State.IDLE
	elif brain is BombSquadBrainScript:
		(brain as BombSquadBrainScript).state = BombSquadBrainScript.State.IDLE
	elif brain is FlixBrainScript:
		(brain as FlixBrainScript).phase = FlixBrainScript.Phase.READY
	visuals.update_animation(0.016, Vector2(66.0, 0.0))
	var first_walk_rect: Rect2 = room_model.region_rect
	if visuals.animation_name != "walk":
		return false
	visuals.update_animation(0.15, Vector2(66.0, 0.0))
	var second_walk_rect: Rect2 = room_model.region_rect
	return second_walk_rect != first_walk_rect


func _fail(message: String) -> void:
	push_error(message)
	call_deferred("_quit_failure")


func _quit_success() -> void:
	quit(0)


func _quit_failure() -> void:
	quit(1)
