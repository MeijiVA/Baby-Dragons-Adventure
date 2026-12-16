extends Node


func _ready() -> void:
	call_deferred("_start")


func _assert_shop_tier_ui(gameplay_scene: Node2D, stage: int) -> void:
	var previous_level := GameState.level
	var previous_coins := GameState.coins
	var previous_max_hearts := GameState.max_hearts
	var previous_boots_purchased := GameState.boots_purchased
	var previous_wing_boost_purchased := GameState.wing_boost_purchased
	var previous_wall_grips_purchased := GameState.wall_grips_purchased
	var previous_combat_upgrades := GameState.combat_upgrades.duplicate(true)
	GameState.level = stage
	GameState.coins = 0
	GameState.max_hearts = 3
	GameState.boots_purchased = false
	GameState.wing_boost_purchased = false
	GameState.wall_grips_purchased = false
	GameState.combat_upgrades.clear()
	gameplay_scene.call("_open_shop")
	var shop_path := "HUD/ShopPanel/"
	var boots := gameplay_scene.get_node(shop_path + "BuyBoots") as Button
	var wing_boost := gameplay_scene.get_node(shop_path + "BuyWingBoost") as Button
	var wall_grips := gameplay_scene.get_node(shop_path + "BuyWallGrips") as Button
	var heart := gameplay_scene.get_node(shop_path + "BuyHeartContainer") as Button
	var charged_melee := gameplay_scene.get_node(shop_path + "BuyChargedMelee") as Button
	var multi_shot := gameplay_scene.get_node(shop_path + "BuyMultiShot") as Button
	var long_dash := gameplay_scene.get_node(shop_path + "BuyDashBoost") as Button
	if stage == 1:
		assert(boots.text.contains("Recommended: Wind Boots"))
		assert(boots.text.contains("Need 6 more"))
		assert(long_dash.text.contains("Need 6 more"))
		assert(wing_boost.text.contains("Unlocks in Stage 2"))
		assert(heart.text.contains("Unlocks in Stage 2"))
		assert(charged_melee.text.contains("Unlocks in Stage 3"))
	elif stage == 2:
		assert(wing_boost.text.contains("Recommended: Wing Boost"))
		assert(wing_boost.text.contains("Need 10 more"))
		assert(multi_shot.text.contains("Need 10 more"))
		assert(heart.text.contains("Need 10 more"))
		assert(wall_grips.text.contains("Unlocks in Stage 3"))
		assert(charged_melee.text.contains("Unlocks in Stage 3"))
	else:
		assert(wall_grips.text.contains("Recommended: Wall Grips"))
		assert(wall_grips.text.contains("Need 12 more"))
		assert(charged_melee.text.contains("Need 10 more"))
	gameplay_scene.call("_close_shop")
	GameState.level = previous_level
	GameState.coins = previous_coins
	GameState.max_hearts = previous_max_hearts
	GameState.boots_purchased = previous_boots_purchased
	GameState.wing_boost_purchased = previous_wing_boost_purchased
	GameState.wall_grips_purchased = previous_wall_grips_purchased
	GameState.combat_upgrades.clear()
	for upgrade_id in previous_combat_upgrades:
		GameState.combat_upgrades[upgrade_id] = previous_combat_upgrades[upgrade_id]


func _start() -> void:
	GameState.tutorial_seen = true
	GameSettings.blockout_testing_mode = true
	GameState.boots_purchased = false
	GameState.wing_boost_purchased = false
	GameState.wall_grips_purchased = false
	GameState.collected_coin_ids.clear()
	InputSettings._bindings = InputSettings.DEFAULT_BINDINGS.duplicate()
	InputSettings._gamepad_bindings = InputSettings.DEFAULT_GAMEPAD_BINDINGS.duplicate(true)
	InputSettings._apply_all_bindings()
	_assert_jump_binding()
	var hazard_script := load("res://route_hazard.gd") as Script
	var hazard = hazard_script.new()
	hazard.configure({"type": "moving", "axis": Vector2.RIGHT, "amplitude": 48.0})
	assert(hazard.hazard_type == &"moving")
	assert(is_equal_approx(hazard.amplitude, 48.0))
	hazard.free()

	var menu_scene := (load("res://menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu_scene)
	await get_tree().process_frame
	assert(not menu_scene.get_node("Story").visible)
	assert(menu_scene.get_node("VBox").visible)
	# Menu art is replaced by flat colour blocks, never textures.
	assert(menu_scene.get_node("Story/MommyReaction") is ColorRect)
	assert(menu_scene.get_node("Story/KidnappingVehicle") is ColorRect)
	assert(menu_scene.get_node("VBox/Portrait") is ColorRect)
	menu_scene.get_node("VBox/Controls").emit_signal("pressed")
	assert(menu_scene.get_node("ControlsPanel").visible)
	assert(not menu_scene.get_node("VBox").visible)
	menu_scene.get_node("ControlsPanel/Close").emit_signal("pressed")
	menu_scene.open_settings()
	# Block-out rendering is permanent, so the old test-mode toggle is gone.
	assert(menu_scene.get_node_or_null("SettingsPanel/BlockoutTestingMode") == null)
	var reduced_flash_toggle := menu_scene.get_node("SettingsPanel/ReducedFlash") as CheckButton
	assert(reduced_flash_toggle is CheckButton)
	assert(
		reduced_flash_toggle.toggled.is_connected(
			Callable(GameSettings, "set_reduced_flash")
		)
	)
	menu_scene.close_settings()
	menu_scene.get_node("VBox/Start").emit_signal("pressed")
	assert(menu_scene.get_node("Story").visible)
	assert(not menu_scene.get_node("VBox").visible)
	menu_scene.queue_free()
	await get_tree().process_frame
	GameState.level = 1
	GameState.hearts = 3
	GameState.max_hearts = 3
	GameState.lives = 3
	GameState.milk = 50
	GameState.level_start_milk = 50
	GameState.coins = 0
	GameState.boots_purchased = false
	GameState.wing_boost_purchased = false
	GameState.wall_grips_purchased = false
	GameState.combat_upgrades.clear()
	GameState.current_area_purchases.clear()
	GameState.collected_coin_ids.clear()
	GameState.purchase_area_level = 1
	GameState.active_stats_level = 0
	GameState.highest_level_unlocked = 1
	GameState.bonus_levels_unlocked = false
	GameState.story_completed = false
	GameState.story_flags.clear()
	GameState.secret_collectibles.clear()
	GameState.paused = false
	GameSettings.difficulty = 1
	GameSettings.assist_mode = false
	GameState.checkpoint = 1
	GameState.checkpoint_position = 110.0
	GameSettings.blockout_testing_mode = false
	var art_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(art_scene)
	await get_tree().process_frame
	_assert_responsive_layout(art_scene)
	# The legacy toggle no longer selects a textured mode: rendering stays flat
	# even with the setting turned off.
	assert(art_scene.blockout_test_mode)
	assert(not art_scene.player.get_node("Sprite2D").visible)
	assert(art_scene.player.get_node("Sprite2D").texture != null)
	assert(is_instance_valid(art_scene.player.blockout_body_visual))
	assert(art_scene.player.blockout_body_visual.visible)
	assert(art_scene.get_node("Backdrop").visible)
	assert(not art_scene.get_node("OriginalForest").visible)
	var flat_enemy_found := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not bool(enemy.get("boss")):
			assert(not enemy.get_node("Sprite2D").visible)
			assert(enemy.get_node("Sprite2D").texture != null)
			assert(is_instance_valid(enemy.get_node_or_null("BlockoutEnemyBody")))
			flat_enemy_found = true
			break
	assert(flat_enemy_found)
	art_scene.free()
	await get_tree().process_frame
	GameSettings.blockout_testing_mode = true
	var collected_test_coin := &"level_1_route_coin_0"
	assert(GameState.claim_coin(collected_test_coin))

	for level_order in range(1, 7):
		GameState.level = level_order
		GameState.set_story_flag(StringName("level_%d_intro_seen" % level_order))
		var bridge_ambush_flag := &""
		var bridge_ambush_was_set := false
		var gameplay_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(gameplay_scene)
		await get_tree().process_frame
		assert(gameplay_scene.level_data.level_order == level_order)
		if level_order <= 3:
			_assert_shop_tier_ui(gameplay_scene, level_order)
		assert(gameplay_scene.level_builder.get_child_count() > 0)
		assert(gameplay_scene.blockout_test_mode)
		assert(gameplay_scene.get_node("Backdrop").visible)
		assert(not gameplay_scene.get_node("OriginalForest").visible)
		assert(not gameplay_scene.player.get_node("Sprite2D").visible)
		assert(gameplay_scene.player.get_node("Sprite2D").texture != null)
		assert(is_instance_valid(gameplay_scene.player.blockout_body_visual))
		assert(gameplay_scene.level_builder.blockout_test_mode)
		if level_order == 1:
			for coin in get_tree().get_nodes_in_group("coins"):
				assert(StringName(str(coin.get_meta("coin_id"))) != collected_test_coin)
		for enemy in get_tree().get_nodes_in_group("enemies"):
			assert(not enemy.get_node("Sprite2D").visible)
			assert(enemy.get_node("Sprite2D").texture != null)
			assert(is_instance_valid(enemy.get_node_or_null("BlockoutEnemyBody")))
			assert(is_instance_valid(enemy.get_node_or_null("BlockoutContactHitbox")))
		if level_order == 1:
			gameplay_scene.show_story_card("Dialogue test", "Readable dialogue appears gradually.")
			assert(gameplay_scene.story_card_text.visible_characters == 0)
			gameplay_scene._update_dialogue_reveal(0.1)
			assert(gameplay_scene.story_card_text.visible_characters > 0)
			gameplay_scene._close_story_card()
			assert(gameplay_scene.story_card_text.visible_characters == -1)
			assert(gameplay_scene.story_card.visible)
			gameplay_scene._close_story_card()
			assert(not gameplay_scene.story_card.visible)
		if gameplay_scene.level_data.has_shop:
			var ate_mj := gameplay_scene.story_npc_actors.get("Ate MJ") as Node2D
			assert(is_instance_valid(ate_mj))
			GameState.paused = false
			# Put Baby Dragon back afterwards: the movement tests below assume
			# the level start, not the shop.
			var bubble_origin: Vector2 = gameplay_scene.player.global_position
			gameplay_scene.player.global_position = (
				ate_mj.global_position + Vector2(120.0, 0.0)
			)
			gameplay_scene._update_interact_bubble()
			assert(gameplay_scene.interact_bubble.visible)
			assert(
				gameplay_scene.interact_bubble_text.text.contains(
					InputSettings.binding_label("interact")
				)
			)
			gameplay_scene.player.global_position = (
				ate_mj.global_position + Vector2(900.0, 0.0)
			)
			gameplay_scene._update_interact_bubble()
			assert(not gameplay_scene.interact_bubble.visible)
			gameplay_scene.player.global_position = bubble_origin
			gameplay_scene.player.velocity = Vector2.ZERO
		var expected_hazard_count: int = (
			gameplay_scene.level_data.hazards.size()
			if not gameplay_scene.level_data.hazards.is_empty()
			else gameplay_scene.level_data.hazard_positions.size()
		)
		assert(
			get_tree().get_nodes_in_group("spike_hazards").size()
			== expected_hazard_count
		)
		# Shops and checkpoints are safe zones: nothing dangerous inside.
		for zone_hazard in get_tree().get_nodes_in_group("spike_hazards"):
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(zone_hazard as Node2D).global_position.x
				)
			)
		for zone_obstacle in get_tree().get_nodes_in_group("route_obstacles"):
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(zone_obstacle as Node2D).global_position.x
				)
			)
		for zone_enemy in get_tree().get_nodes_in_group("enemies"):
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(zone_enemy as Node2D).global_position.x
				)
			)
		for zone_block in get_tree().get_nodes_in_group("terrain_blocks"):
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(zone_block as Node2D).global_position.x
				)
			)
		for piece_node in get_tree().get_nodes_in_group("authored_set_piece"):
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(piece_node as Node2D).global_position.x
				)
			)
		if not gameplay_scene.level_data.has_shop:
			var zone_center: float = gameplay_scene.level_data.checkpoint_x
			assert(gameplay_scene.is_inside_safe_zone(zone_center))
			assert(gameplay_scene.is_inside_safe_zone(zone_center + 300.0))
			assert(not gameplay_scene.is_inside_safe_zone(zone_center + 400.0))
			assert(gameplay_scene.safe_zone_blocks_enemy(zone_center + 390.0))
			assert(not gameplay_scene.safe_zone_blocks_enemy(zone_center + 420.0))
		var expected_set_piece_count := 0
		for piece in gameplay_scene.level_data.set_pieces:
			expected_set_piece_count += piece.get("platforms", []).size()
			expected_set_piece_count += piece.get("moving_platforms", []).size()
			expected_set_piece_count += piece.get("obstacles", []).size()
		assert(
			get_tree().get_nodes_in_group("authored_set_piece").size()
			== expected_set_piece_count
		)
		if level_order == 1:
			var ambush_triggers := get_tree().get_nodes_in_group("ambush_triggers")
			assert(not ambush_triggers.is_empty())
			var ambush_trigger := ambush_triggers[0] as Area2D
			bridge_ambush_flag = StringName(ambush_trigger.get_meta("ambush_flag"))
			bridge_ambush_was_set = GameState.has_story_flag(bridge_ambush_flag)
			GameState.story_flags.erase(str(bridge_ambush_flag))
			ambush_trigger.monitoring = true
			var enemies_before_ambush := get_tree().get_nodes_in_group("enemies").size()
			gameplay_scene.level_builder._on_bridge_trigger(
				gameplay_scene.player,
				ambush_trigger
			)
			assert(GameState.has_story_flag(bridge_ambush_flag))
			assert(get_tree().get_nodes_in_group("enemies").size() == enemies_before_ambush + 1)
			var ambush_enemy: Node
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy != null and enemy.get("enemy_archetype") != null:
					if enemy.global_position.x == ambush_trigger.position.x:
						ambush_enemy = enemy
						break
			assert(is_instance_valid(ambush_enemy))
			assert(
				gameplay_scene.level_data.bridge_ambush_archetypes.has(
					str(ambush_enemy.enemy_archetype.role)
				)
			)
			gameplay_scene.level_builder._on_bridge_trigger(
				gameplay_scene.player,
				ambush_trigger
			)
			assert(get_tree().get_nodes_in_group("enemies").size() == enemies_before_ambush + 1)
			for _frame in range(90):
				await get_tree().physics_frame
			assert(gameplay_scene.player.is_on_floor())
			Input.action_press("move_right")
			Input.action_press("dash")
			await get_tree().physics_frame
			assert(gameplay_scene.player.dash_active)
			assert(gameplay_scene.player.dash_direction == 1)
			assert(
				(gameplay_scene.player.effect_markers["DashTrailOrigin"] as Marker2D)
				.position.x < 0.0
			)
			Input.action_release("dash")
			Input.action_release("move_right")
			Input.action_press("move_left")
			for _frame in range(3):
				await get_tree().physics_frame
			assert(gameplay_scene.player.dash_direction == 1)
			Input.action_release("move_left")
			for _frame in range(30):
				await get_tree().physics_frame
			assert(not gameplay_scene.player.dash_active)
			var start_x: float = gameplay_scene.player.global_position.x
			Input.action_press("move_right")
			for _frame in range(30):
				await get_tree().physics_frame
			Input.action_release("move_right")
			assert(gameplay_scene.player.global_position.x > start_x + 20.0)
			await _test_gamepad_up_aim_and_charge(gameplay_scene.player)
			await _test_touch_up_aim_and_charge(gameplay_scene)
			_assert_effect_marker_alignment(gameplay_scene.player)
			var initial_milk := GameState.milk
			GameState.milk = 50
			gameplay_scene.player.attack_cooldown = 0.0
			gameplay_scene.player.fire(false, Vector2.UP)
			assert(gameplay_scene.player.last_attack_direction == Vector2.UP)
			assert(GameState.milk == 49)
			var shot_cooldown: float = gameplay_scene.player.attack_cooldown
			gameplay_scene.player.perform_melee(false, Vector2.RIGHT)
			assert(not gameplay_scene.player.melee_area.monitoring)
			assert(is_equal_approx(gameplay_scene.player.attack_cooldown, shot_cooldown))
			gameplay_scene.player.attack_cooldown = 0.0
			gameplay_scene.player.perform_melee(false, Vector2.UP)
			assert(gameplay_scene.player.last_attack_direction == Vector2.UP)
			assert(gameplay_scene.player.melee_area.monitoring)
			var milk_before_blocked_shot := GameState.milk
			gameplay_scene.player.fire(false, Vector2.RIGHT)
			assert(GameState.milk == milk_before_blocked_shot)
			for _frame in range(5):
				await get_tree().physics_frame
			assert(gameplay_scene.player.melee_area.monitoring)
			for _frame in range(15):
				await get_tree().physics_frame
			assert(not gameplay_scene.player.melee_area.monitoring)
			GameState.milk = initial_milk

			GameState.combat_upgrades["charged_melee"] = true
			gameplay_scene.player.attack_cooldown = 0.0
			Input.action_press("melee")
			await get_tree().physics_frame
			assert(gameplay_scene.player.charging_melee)
			assert(gameplay_scene.player.charge_particles.visible)
			Input.action_release("melee")
			await get_tree().physics_frame
			assert(not gameplay_scene.player.charging_melee)
			assert(gameplay_scene.player.attack_cooldown > 0.0)
			assert(not gameplay_scene.player.charge_particles.visible)
			GameState.combat_upgrades.erase("charged_melee")
			Input.action_press("jump")
			for _frame in range(2):
				await get_tree().physics_frame
			Input.action_release("jump")
			assert(gameplay_scene.player.velocity.y < 0.0)
			for _frame in range(8):
				await get_tree().physics_frame
			var no_boots_jump_velocity: float = gameplay_scene.player.velocity.y
			Input.action_press("jump")
			await get_tree().physics_frame
			assert(not gameplay_scene.player.double_jump_available)
			assert(gameplay_scene.player.velocity.y > no_boots_jump_velocity)
			Input.action_release("jump")
			for _frame in range(100):
				await get_tree().physics_frame
			assert(gameplay_scene.player.is_on_floor())
			GameState.boots_purchased = true
			Input.action_press("run")
			Input.action_press("move_right")
			for _frame in range(3):
				await get_tree().physics_frame
			assert(gameplay_scene.player.animation_state == "run")
			Input.action_release("run")
			Input.action_release("move_right")
			Input.action_press("jump")
			for _frame in range(2):
				await get_tree().physics_frame
			Input.action_release("jump")
			for _frame in range(8):
				await get_tree().physics_frame
			assert(gameplay_scene.player._can_double_jump())
			var double_jump_start_velocity: float = gameplay_scene.player.velocity.y
			Input.action_press("jump")
			await get_tree().physics_frame
			assert(not gameplay_scene.player.double_jump_available)
			assert(gameplay_scene.player.velocity.y < double_jump_start_velocity)
			Input.action_release("jump")
			for _frame in range(100):
				await get_tree().physics_frame
			assert(gameplay_scene.player.is_on_floor())

			var standing_block_height := _polygon_bounds(
				gameplay_scene.player.blockout_body_visual.polygon
			).size.y
			Input.action_press("crouch")
			await get_tree().physics_frame
			assert(gameplay_scene.player.is_crouching)
			var player_shape := (
				gameplay_scene.player.get_node("CollisionShape2D")
				as CollisionShape2D
			)
			assert(
				(player_shape.shape as CapsuleShape2D).height < 62.0
			)
			assert(
				_polygon_bounds(gameplay_scene.player.blockout_body_visual.polygon).size.y
				< standing_block_height
			)
			Input.action_release("crouch")
			await get_tree().physics_frame
			assert(not gameplay_scene.player.is_crouching)
			assert(
				is_equal_approx(
					_polygon_bounds(gameplay_scene.player.blockout_body_visual.polygon).size.y,
					standing_block_height
				)
			)

			GameState.wing_boost_purchased = false
			Input.action_press("jump")
			for _frame in range(40):
				await get_tree().physics_frame
			assert(not gameplay_scene.player.is_gliding)
			GameState.wing_boost_purchased = true
			Input.action_release("jump")
			for _frame in range(100):
				await get_tree().physics_frame
			assert(gameplay_scene.player.is_on_floor())
			Input.action_press("jump")
			for _frame in range(40):
				await get_tree().physics_frame
			assert(gameplay_scene.player.is_gliding)
			assert(gameplay_scene.player.velocity.y <= gameplay_scene.player.GLIDE_FALL_SPEED)
			Input.action_release("jump")
			for _frame in range(100):
				await get_tree().physics_frame
			assert(gameplay_scene.player.is_on_floor())
			Input.action_press("aim_up")
			assert(gameplay_scene.player.get_attack_direction() == Vector2.UP)
			assert(not Input.is_action_pressed("jump"))
			gameplay_scene.player._set_melee_hitbox(Vector2.UP)
			assert(gameplay_scene.player._melee_shape.size.y > gameplay_scene.player._melee_shape.size.x)
			gameplay_scene.player.attack_cooldown = 0.0
			Input.action_press("shoot")
			await get_tree().physics_frame
			assert(gameplay_scene.player.charge_particles.visible)
			Input.action_release("shoot")
			await get_tree().physics_frame
			assert(gameplay_scene.player.last_attack_direction == Vector2.UP)
			assert(not gameplay_scene.player.charge_particles.visible)
			Input.action_release("aim_up")
			Input.action_press("drop_down")
			assert(gameplay_scene.player.get_attack_direction() == Vector2.DOWN)
			gameplay_scene.player._set_melee_hitbox(Vector2.DOWN)
			assert(gameplay_scene.player._melee_shape.size.y > gameplay_scene.player._melee_shape.size.x)
			Input.action_release("drop_down")
			GameState.wall_grips_purchased = false
			gameplay_scene.player.wall_grab_lockout = 0.0
			assert(
				not gameplay_scene.player._can_enter_wall_grab(Vector2.LEFT, 1.0)
			)
			GameState.wall_grips_purchased = true
			assert(
				gameplay_scene.player._can_enter_wall_grab(Vector2.LEFT, 1.0)
			)
			gameplay_scene.player._begin_wall_grab(Vector2.LEFT)
			assert(gameplay_scene.player.is_wall_grabbing)
			assert(
				is_equal_approx(
					gameplay_scene.player.velocity.y,
					gameplay_scene.player.WALL_GRAB_SLIDE_SPEED
				)
			)
			gameplay_scene.player.is_wall_grabbing = false
			gameplay_scene.player.is_ledge_grabbing = true
			gameplay_scene.player._perform_wall_jump(Vector2.LEFT)
			assert(not gameplay_scene.player.is_ledge_grabbing)
			assert(gameplay_scene.player.velocity.x < 0.0)
			assert(gameplay_scene.player.velocity.y < 0.0)
			gameplay_scene.player.global_position = Vector2(220.0, 550.0)
			gameplay_scene.player.velocity = Vector2.ZERO
			gameplay_scene.player.play_life_loss_animation()
			assert(gameplay_scene.player.life_loss_animation_active)
			for _frame in range(90):
				await get_tree().physics_frame
			assert(not gameplay_scene.player.life_loss_animation_active)
			assert(is_zero_approx(gameplay_scene.player.sprite.rotation))
			var ambusher: CharacterBody2D
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy.enemy_archetype.role == "ambusher":
					ambusher = enemy
					break
			assert(is_instance_valid(ambusher))
			ambusher.global_position = gameplay_scene.player.global_position + Vector2(300.0, 0.0)
			ambusher._start_ambush()
			var ambush_start_position: Vector2 = ambusher.global_position
			assert(ambusher.ambush_warning.visible)
			assert(ambusher.ambush_drop_position.x == ambush_start_position.x)
			var ambush_hitbox := ambusher.ambush_warning.get_node("Hitbox") as Polygon2D
			assert(ambush_hitbox.polygon.size() > 20)
			var ambush_bounds := _polygon_bounds(ambush_hitbox.polygon)
			assert(is_equal_approx(ambush_bounds.size.x, ambusher.AMBUSH_DAMAGE_RADIUS * 2.0))
			assert(ambush_bounds.size.y > ambusher.AMBUSH_HIDDEN_HEIGHT)
			ambusher.ambush_timer = ambusher.special_telegraph_time / 2.0
			ambusher._update_ambush(0.0)
			ambusher.ambush_timer = 0.0
			ambusher._update_ambush(0.01)
			assert(ambusher.ambush_state == ambusher.AmbushState.LEAP)
			assert(ambusher.velocity.y < 0.0)
			assert(is_zero_approx(ambusher.velocity.x))
			assert(ambusher.global_position == ambush_start_position)
			var ambush_teleport_target: Vector2 = (
				gameplay_scene.player.global_position + Vector2(80.0, 0.0)
			)
			gameplay_scene.player.global_position = ambush_teleport_target
			ambusher.ambush_timer = 0.0
			ambusher._update_ambush(0.01)
			assert(ambusher.ambush_state == ambusher.AmbushState.HIDDEN_WAIT)
			assert(not ambusher.get_node("Sprite2D").visible)
			assert(ambusher.ambush_timer >= 0.9)
			assert(ambusher.ambush_timer <= 1.3)
			assert(ambusher.global_position == ambusher.ambush_hidden_position)
			assert(is_equal_approx(ambusher.global_position.x, ambush_teleport_target.x))
			assert(is_equal_approx(ambusher.ambush_drop_position.x, ambush_teleport_target.x))
			assert(ambusher.ambush_warning.global_position == ambusher.global_position)
			assert(not ambusher._blockout_body_visual.visible)
			ambusher.ambush_timer = 0.0
			ambusher._update_ambush(0.01)
			assert(ambusher.ambush_state == ambusher.AmbushState.DROP)
			assert(is_equal_approx(ambusher.velocity.y, ambusher.AMBUSH_DROP_SPEED))
			assert(ambusher._blockout_body_visual.visible)

			var charger: CharacterBody2D
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy.enemy_archetype.role == "charger":
					charger = enemy
					break
			assert(is_instance_valid(charger))
			charger._start_charger(1.0)
			assert(charger.charger_warning.visible)
			var charger_hitbox := charger.charger_warning.get_node("Hitbox") as Polygon2D
			assert(charger_hitbox.polygon.size() > 20)
			var charger_bounds := _polygon_bounds(charger_hitbox.polygon)
			assert(charger_bounds.size.y >= charger.CONTACT_DAMAGE_RADIUS * 2.0)
			charger.charger_timer = charger.special_telegraph_time / 2.0
			charger._update_charger(0.0)
			charger.charger_timer = 0.0
			charger._update_charger(0.01)
			assert(charger.charger_state == charger.ChargerState.CHARGE)
			assert(not charger.charger_warning.visible)
		if gameplay_scene.level_data.has_boss:
			var boss_found := false
			var dragon_lady: CharacterBody2D
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if bool(enemy.get("boss")):
					boss_found = true
					dragon_lady = enemy as CharacterBody2D
					break
			assert(boss_found)
			assert(get_tree().get_nodes_in_group("boss_arena_platforms").size() == 2)
			if level_order == 3:
				assert(gameplay_scene.level_data.boss_hp == 10)
				assert(is_instance_valid(dragon_lady))
				assert(
					dragon_lady.BOSS_TIRED_TIME
					>= gameplay_scene.player.ATTACK_COOLDOWN * 3.0
				)
				assert(
					dragon_lady.get_node("Sprite2D").texture.resource_path
					== "res://assets/characters/dragon_lady_animation_strip.svg"
				)
				dragon_lady.attack_state = 1
				dragon_lady._update_boss_visual(0.0)
				assert(dragon_lady.get_node("Sprite2D").region_rect.position.x == 768.0)
				dragon_lady.attack_state = 2
				dragon_lady._update_boss_visual(0.0)
				assert(dragon_lady.get_node("Sprite2D").region_rect.position.x == 1024.0)
				dragon_lady._dead = true
				dragon_lady._update_boss_visual(0.0)
				assert(dragon_lady.get_node("Sprite2D").region_rect.position.x == 1536.0)
				dragon_lady._dead = false
				dragon_lady.attack_state = 0
				dragon_lady._update_boss_visual(0.0)
			# Arena walls replace the old locked camera.
			var walls := get_tree().get_nodes_in_group("boss_arena_walls")
			assert(walls.size() == 2)
			var arena_half: float = gameplay_scene.boss_arena_half_width
			var wall_xs: Array[float] = []
			for wall in walls:
				wall_xs.append((wall as Node2D).global_position.x)
				assert((wall as StaticBody2D).collision_layer == 4)
				var wall_shape := (
					(wall as StaticBody2D).get_node("CollisionShape2D")
					as CollisionShape2D
				)
				assert((wall_shape.shape as RectangleShape2D).size.y >= 2000.0)
			wall_xs.sort()
			assert(is_equal_approx(wall_xs[0], 16200.0 - arena_half))
			assert(is_equal_approx(wall_xs[1], 16200.0 + arena_half))
			assert(arena_half > 1280.0 * 0.5 / 1.15)
			# She waits for the cutscene before attacking.
			assert(not bool(dragon_lady.boss_fight_active))
			# Ten-hit rule: every hit removes exactly one point.
			var boss_hp_before: int = dragon_lady.hp
			dragon_lady.vulnerable = true
			dragon_lady.take_hit(2)
			assert(dragon_lady.hp == boss_hp_before - 1)
			dragon_lady.vulnerable = true
			dragon_lady.boss_tired = true
			dragon_lady.take_hit(2)
			assert(dragon_lady.hp == boss_hp_before - 2)
			# Warnings are built from the same numbers as the hit tests.
			dragon_lady._show_boss_club_warning()
			assert(dragon_lady.boss_club_warning.visible)
			var club_bounds := _polygon_bounds(
				(dragon_lady.boss_club_warning.get_node("Hitbox") as Polygon2D).polygon
			)
			assert(is_equal_approx(club_bounds.size.x, dragon_lady.BOSS_CLUB_RADIUS * 2.0))
			assert(is_equal_approx(club_bounds.size.y, dragon_lady.BOSS_CLUB_RADIUS * 2.0))
			dragon_lady._start_boss_sweep()
			assert(dragon_lady.boss_sweep_warning.visible)
			var lane_bounds := _polygon_bounds(
				(dragon_lady.boss_sweep_warning.get_node("Hitbox") as Polygon2D).polygon
			)
			assert(is_equal_approx(lane_bounds.size.x, arena_half * 2.0))
			assert(
				is_equal_approx(
					lane_bounds.size.y, dragon_lady.BOSS_SWEEP_HIT_HALF_HEIGHT * 2.0
				)
			)
			dragon_lady._start_boss_charge_warning()
			assert(dragon_lady.boss_charge_warning.visible)
			var charge_bounds := _polygon_bounds(
				(dragon_lady.boss_charge_warning.get_node("Hitbox") as Polygon2D).polygon
			)
			assert(charge_bounds.size.x >= dragon_lady.boss_charge_distance)
			assert(
				is_equal_approx(
					charge_bounds.size.y, dragon_lady.BOSS_CHARGE_RADIUS * 2.0
				)
			)
			dragon_lady._hide_boss_warnings()
			assert(not dragon_lady.boss_sweep_warning.visible)
			# Arena gate: teleport, walls, skippable cutscene, no replay.
			GameState.story_flags.erase("dragon_lady_intro_seen")
			GameState.paused = false
			assert(gameplay_scene.boss_arena_state == gameplay_scene.BOSS_ARENA_IDLE)
			gameplay_scene.player.global_position.x = (
				gameplay_scene.boss_arena_trigger_x + 1.0
			)
			gameplay_scene._update_boss_arena()
			assert(gameplay_scene.boss_arena_state == gameplay_scene.BOSS_ARENA_CUTSCENE)
			assert(
				is_equal_approx(
					gameplay_scene.player.global_position.x,
					16200.0 + gameplay_scene.BOSS_ARENA_ENTRY_OFFSET
				)
			)
			assert(GameState.paused)
			assert(gameplay_scene.story_card.visible)
			assert(gameplay_scene.story_card_skip.visible)
			assert(is_equal_approx(gameplay_scene.player_camera.limit_left, wall_xs[0]))
			assert(is_equal_approx(gameplay_scene.player_camera.limit_right, wall_xs[1]))
			gameplay_scene._skip_boss_cutscene()
			assert(gameplay_scene.boss_arena_state == gameplay_scene.BOSS_ARENA_FIGHT)
			assert(GameState.has_story_flag(&"dragon_lady_intro_seen"))
			assert(not gameplay_scene.story_card.visible)
			assert(not GameState.paused)
			assert(bool(dragon_lady.boss_fight_active))
			GameState.story_flags.erase("dragon_lady_intro_seen")
		gameplay_scene.free()
		await get_tree().process_frame
		if level_order == 1:
			var reloaded_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
			get_tree().root.add_child(reloaded_scene)
			await get_tree().process_frame
			var reloaded_trigger := get_tree().get_nodes_in_group("ambush_triggers")[0] as Area2D
			assert(
				StringName(reloaded_trigger.get_meta("ambush_flag"))
				== bridge_ambush_flag
			)
			assert(not reloaded_trigger.monitoring)
			for coin in get_tree().get_nodes_in_group("coins"):
				assert(StringName(str(coin.get_meta("coin_id"))) != collected_test_coin)
			var enemies_before_reload_trigger := get_tree().get_nodes_in_group("enemies").size()
			reloaded_scene.level_builder._on_bridge_trigger(
				reloaded_scene.player,
				reloaded_trigger
			)
			assert(
				get_tree().get_nodes_in_group("enemies").size()
				== enemies_before_reload_trigger
			)
			reloaded_scene.free()
			await get_tree().process_frame
			if not bridge_ambush_was_set:
				GameState.story_flags.erase(str(bridge_ambush_flag))
	GameState.level = 1
	GameState.checkpoint = 1
	GameState.checkpoint_position = 880.0
	GameState.defeated_enemy_ids = {"level_1_enemy_0": true}
	GameState.lives = 0
	GameSettings.blockout_testing_mode = true
	var game_over_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(game_over_scene)
	await get_tree().process_frame
	assert(game_over_scene.get_node("HUD/GameOver").visible)
	assert(game_over_scene.player.global_position.x == 880.0)
	assert(game_over_scene.cleared == 1)
	assert(
		game_over_scene.get_node("HUD/GameOver/Retry").pressed.is_connected(
			Callable(game_over_scene, "_on_retry_pressed")
		)
	)
	assert(
		game_over_scene.get_node("HUD/GameOver/Menu").pressed.is_connected(
			Callable(game_over_scene, "_on_menu_pressed")
		)
	)
	assert(
		str(game_over_scene.get_node("HUD/GameOver/Details").text).contains(
			"previous-area upgrades"
		)
	)
	game_over_scene.free()
	GameState.paused = false
	GameState.lives = 3
	GameState.defeated_enemy_ids.clear()
	GameState.story_completed = true
	GameState.last_completed_level = 4
	GameState.last_level_results = {"level": 4}
	var results_scene := (load("res://results.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(results_scene)
	await get_tree().process_frame
	assert(results_scene.get_node("Panel/Reunion").visible)
	assert(results_scene.get_node("Panel/Reunion/Mommy") is ColorRect)
	assert(results_scene.get_node("Panel/Reunion/Baby") is ColorRect)
	assert(results_scene.get_node("Panel/Reunion/Daddy") is ColorRect)
	results_scene.free()

	GameState.paused = true
	var enemy_scene := load("res://enemy.tscn") as PackedScene
	var armored = enemy_scene.instantiate()
	armored.enemy_archetype = load("res://archetypes/armored.tres") as EnemyArchetype
	armored.hp = 5
	armored.blockout_test_mode = true
	get_tree().root.add_child(armored)
	await get_tree().process_frame
	assert(armored.has_active_armor())
	armored.take_hit(1)
	assert(armored.armor_broken_time > 0.0)
	armored._update_armor_cooldowns(armored.armor_break_time)
	assert(is_equal_approx(armored.armor_reactivation_timer, 3.0))
	assert(not armored.has_active_armor())
	armored._update_armor_cooldowns(2.99)
	assert(not armored.has_active_armor())
	armored._update_armor_cooldowns(0.02)
	assert(armored.has_active_armor())
	armored.free()
	GameState.paused = false
	print("All six level and player movement smoke tests passed.")
	get_tree().quit()


func _assert_jump_binding() -> void:
	assert(int(InputSettings.DEFAULT_BINDINGS["jump"]) == KEY_SPACE)
	assert(int(InputSettings.DEFAULT_BINDINGS["aim_up"]) == KEY_UP)
	assert(
		str(InputSettings.DEFAULT_GAMEPAD_BINDINGS["aim_up"]["kind"]) == "axis"
	)
	assert(
		int(InputSettings.DEFAULT_GAMEPAD_BINDINGS["aim_up"]["index"])
		== JOY_AXIS_RIGHT_Y
	)
	assert(
		is_equal_approx(
			float(InputSettings.DEFAULT_GAMEPAD_BINDINGS["aim_up"]["value"]),
			-1.0
		)
	)
	assert(int(InputSettings.DEFAULT_BINDINGS["dash"]) == KEY_SHIFT)
	assert(int(InputSettings.DEFAULT_BINDINGS["run"]) == KEY_C)
	for event in InputMap.action_get_events("jump"):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			assert(key_event.keycode != KEY_UP)
			assert(key_event.physical_keycode != KEY_UP)
	var debug_up_is_bound := false
	for event in InputMap.action_get_events("debug_move_up"):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			debug_up_is_bound = (
				key_event.keycode == KEY_UP
				or key_event.physical_keycode == KEY_UP
			)
	assert(debug_up_is_bound)


func _assert_responsive_layout(gameplay_scene: Node2D) -> void:
	assert(bool(ProjectSettings.get_setting("display/window/size/resizable")))
	assert(
		str(ProjectSettings.get_setting("display/window/stretch/mode"))
		== "canvas_items"
	)
	assert(
		str(ProjectSettings.get_setting("display/window/stretch/aspect"))
		== "expand"
	)
	for path in [
		"HUD/StoryCard",
		"HUD/ShopPanel",
		"HUD/TutorialPanel",
		"HUD/PausePanel",
		"HUD/GameOver",
		"HUD/Rescue",
	]:
		var panel := gameplay_scene.get_node(path) as Control
		assert(is_equal_approx(panel.anchor_left, 0.5))
		assert(is_equal_approx(panel.anchor_top, 0.5))
		assert(is_equal_approx(panel.anchor_right, 0.5))
		assert(is_equal_approx(panel.anchor_bottom, 0.5))
	for path in ["HUD/Notice", "HUD/BossHealth"]:
		var centered_hud := gameplay_scene.get_node(path) as Control
		assert(is_equal_approx(centered_hud.anchor_left, 0.5))
		assert(is_equal_approx(centered_hud.anchor_right, 0.5))


func _test_gamepad_up_aim_and_charge(player) -> void:
	GameState.milk = 50
	player.attack_cooldown = 0.0
	var aim_event := InputEventJoypadMotion.new()
	aim_event.axis = JOY_AXIS_RIGHT_Y
	aim_event.axis_value = -1.0
	Input.parse_input_event(aim_event)
	var shoot_event := InputEventJoypadButton.new()
	shoot_event.button_index = JOY_BUTTON_X
	shoot_event.pressed = true
	Input.parse_input_event(shoot_event)
	for _frame in range(44):
		await get_tree().physics_frame
	assert(player.charging_shot)
	assert(player.get_attack_direction() == Vector2.UP)
	assert(not Input.is_action_pressed("jump"))
	Input.action_release("shoot")
	await get_tree().physics_frame
	assert(not player.charging_shot)
	assert(player.last_attack_direction == Vector2.UP)
	assert(GameState.milk == 47)
	Input.action_release("aim_up")
	await get_tree().physics_frame


func _test_touch_up_aim_and_charge(gameplay_scene) -> void:
	GameState.milk = 50
	gameplay_scene.player.attack_cooldown = 0.0
	var touch_controls: Node = gameplay_scene.get_node("TouchControls")
	var aim_button: Button = touch_controls._create_action_button(
		"aim_up",
		"Aim Up",
		Vector2.ZERO
	)
	var milk_button: Button = touch_controls._create_action_button(
		"shoot",
		"Milk",
		Vector2.ZERO
	)
	aim_button.button_down.emit()
	milk_button.button_down.emit()
	for _frame in range(44):
		await get_tree().physics_frame
	assert(gameplay_scene.player.charging_shot)
	assert(gameplay_scene.player.get_attack_direction() == Vector2.UP)
	assert(not Input.is_action_pressed("jump"))
	milk_button.button_up.emit()
	await get_tree().physics_frame
	aim_button.button_up.emit()
	assert(not gameplay_scene.player.charging_shot)
	assert(gameplay_scene.player.last_attack_direction == Vector2.UP)
	assert(GameState.milk == 47)


func _assert_effect_marker_alignment(player) -> void:
	player.facing = 1
	player._position_directional_marker(
		"MuzzleOrigin",
		Vector2.UP,
		player.MUZZLE_HORIZONTAL_OFFSET,
		player.MUZZLE_UP_OFFSET,
		player.MUZZLE_DOWN_OFFSET
	)
	var muzzle := player.effect_markers["MuzzleOrigin"] as Marker2D
	assert(muzzle.position == player.MUZZLE_UP_OFFSET)
	player._position_directional_marker(
		"MuzzleOrigin",
		Vector2.LEFT,
		player.MUZZLE_HORIZONTAL_OFFSET,
		player.MUZZLE_UP_OFFSET,
		player.MUZZLE_DOWN_OFFSET
	)
	assert(muzzle.position == Vector2(-48.0, -54.0))
	player._set_melee_hitbox(Vector2.UP)
	assert(
		(player.effect_markers["MeleeOrigin"] as Marker2D).position
		== player.MELEE_UP_OFFSET
	)
	assert(player.melee_area.position == player.MELEE_UP_OFFSET)
	assert(
		player.charge_particles.get_parent()
		== player.effect_markers["ChargeOrigin"]
	)
	player.charging_shot = true
	player._update_charge_particle_effect(0.016)
	assert(
		(player.effect_markers["ChargeOrigin"] as Marker2D).position
		== (player.effect_markers["MuzzleOrigin"] as Marker2D).position
	)
	player.charging_shot = false
	player.charging_melee = true
	player._update_charge_particle_effect(0.016)
	assert(
		(player.effect_markers["ChargeOrigin"] as Marker2D).position
		== (player.effect_markers["MeleeOrigin"] as Marker2D).position
	)
	player.charging_melee = false
	player._update_charge_particle_effect(0.016)
	assert(
		(player.effect_markers["HurtOrigin"] as Marker2D).position
		== player.HURT_EFFECT_OFFSET
	)
	assert(
		(player.effect_markers["FootOrigin"] as Marker2D).position
		== player.FOOT_ORIGIN_OFFSET
	)


func _polygon_bounds(points: PackedVector2Array) -> Rect2:
	assert(not points.is_empty())
	var minimum := points[0]
	var maximum := points[0]
	for point in points:
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	return Rect2(minimum, maximum - minimum)
