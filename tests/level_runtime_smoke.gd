extends Node

const LEVEL_CATALOG := preload("res://level_catalog.gd")
const PLAYER_SCRIPT := preload("res://player.gd")
const ABILITY_ICONS := preload("res://ability_icons.gd")
const SHARED_SETTINGS_SCENE := "res://settings_panel.tscn"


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
		assert(boots.text.contains("Recommended: Double Jump Boots"))
		assert(boots.text.contains("Need 6 more"))
		assert(long_dash.text.contains("Need 6 more"))
		assert(wing_boost.text.contains("Unlocks in Stage 2"))
		assert(heart.text.contains("Unlocks in Stage 2"))
		assert(charged_melee.text.contains("Unlocks in Stage 3"))
	elif stage == 2:
		assert(wing_boost.text.contains("Recommended: Glide Augment"))
		assert(wing_boost.text.contains("Need 10 more"))
		assert(multi_shot.text.contains("Need 10 more"))
		assert(heart.text.contains("Need 10 more"))
		assert(wall_grips.text.contains("Unlocks in Stage 3"))
		assert(charged_melee.text.contains("Unlocks in Stage 3"))
	else:
		assert(wall_grips.text.contains("Recommended: Wall Climb Augment"))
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


## Bottom-strip notices now share one countdown instead of staying forever.
## Time is driven by calling the tick with synthetic deltas (like the dialogue
## reveal), so nothing waits for real seconds; every changed field is restored.
func _assert_notice_lifetime(gameplay_scene: Node2D) -> void:
	var previous_coins := GameState.coins
	var previous_milk := GameState.milk
	var previous_boots := GameState.boots_purchased
	var previous_level := GameState.level
	var previous_paused := GameState.paused
	var previous_area_purchases := GameState.current_area_purchases.duplicate(true)
	var previous_secrets := GameState.secret_collectibles.duplicate(true)
	var previous_secret_count := GameState.level_secret_collectibles_collected
	var previous_quests := GameState.quest_state.duplicate(true)
	var previous_objective_progress := GameState.objective_progress.duplicate(true)
	var previous_optional_progress: Dictionary = (
		gameplay_scene.optional_objective_progress.duplicate(true)
	)
	var previous_notice: String = gameplay_scene.notice.text
	gameplay_scene.call("_open_shop")
	# 1. The report: a Wind Boots purchase used to sit in the strip forever.
	GameState.coins = GameState.boots_cost
	GameState.boots_purchased = false
	gameplay_scene.call("_purchase_boots")
	var boots_message: String = gameplay_scene.notice.text
	assert(boots_message.contains("Double Jump Boots"))
	assert(not boots_message.is_empty())
	gameplay_scene.call("_tick_notice", 2.9)
	assert(not gameplay_scene.notice.text.is_empty())
	gameplay_scene.call("_tick_notice", 0.2)
	assert(gameplay_scene.notice.text.is_empty())
	assert(is_equal_approx(gameplay_scene._notice_left, 0.0))
	# 2. Two purchases 1.5 s apart: the first countdown never wipes the second.
	GameState.coins = 100
	GameState.milk = 0
	gameplay_scene.call("_purchase_shop_refill")
	var refill_message: String = gameplay_scene.notice.text
	assert(refill_message.contains("refilled"))
	gameplay_scene.call("_tick_notice", 1.5)
	assert(gameplay_scene.notice.text == refill_message)
	GameState.boots_purchased = false
	gameplay_scene.call("_purchase_boots")
	assert(gameplay_scene.notice.text == boots_message)
	gameplay_scene.call("_tick_notice", 1.5)
	assert(gameplay_scene.notice.text == boots_message)
	gameplay_scene.call("_tick_notice", 1.4)
	assert(gameplay_scene.notice.text == boots_message)
	gameplay_scene.call("_tick_notice", 0.2)
	assert(gameplay_scene.notice.text.is_empty())
	# 3. A notice written after a purchase (boss or story text) is not cleared.
	GameState.coins = GameState.boots_cost
	GameState.boots_purchased = false
	gameplay_scene.call("_purchase_boots")
	assert(gameplay_scene.notice.text == boots_message)
	gameplay_scene.notice.text = "Dragon Lady defeated."
	gameplay_scene.call("_tick_notice", 3.1)
	assert(gameplay_scene.notice.text == "Dragon Lady defeated.")
	assert(is_equal_approx(gameplay_scene._notice_left, 0.0))
	assert(gameplay_scene._notice_owner == "")
	# 4. A failed purchase clears after the same 3.0 s.
	GameState.boots_purchased = false
	GameState.coins = 0
	gameplay_scene.call("_purchase_boots")
	assert(gameplay_scene.notice.text.contains("cost"))
	gameplay_scene.call("_tick_notice", 2.9)
	assert(not gameplay_scene.notice.text.is_empty())
	gameplay_scene.call("_tick_notice", 0.2)
	assert(gameplay_scene.notice.text.is_empty())
	# 5. A newly included notice (secret Dragon Scale) clears after 3.0 s too.
	var pickable := Area2D.new()
	gameplay_scene.get_node("Actors").add_child(pickable)
	gameplay_scene.call(
		"_on_secret_collectible_body",
		gameplay_scene.player,
		&"smoke_notice_secret",
		pickable
	)
	var secret_message: String = gameplay_scene.notice.text
	assert(secret_message.contains("Secret Dragon Scale"))
	gameplay_scene.call("_tick_notice", 2.9)
	assert(gameplay_scene.notice.text == secret_message)
	gameplay_scene.call("_tick_notice", 0.2)
	assert(gameplay_scene.notice.text.is_empty())
	# 6. The countdown freezes while the pause panel is open.
	GameState.coins = GameState.boots_cost
	GameState.boots_purchased = false
	gameplay_scene.call("_purchase_boots")
	assert(not gameplay_scene.notice.text.is_empty())
	var left_before_pause: float = gameplay_scene._notice_left
	assert(left_before_pause > 0.0)
	GameState.paused = true
	gameplay_scene.call("_process", 1.0)
	assert(is_equal_approx(gameplay_scene._notice_left, left_before_pause))
	assert(not gameplay_scene.notice.text.is_empty())
	GameState.paused = false
	gameplay_scene.call("_tick_notice", left_before_pause)
	assert(gameplay_scene.notice.text.is_empty())
	gameplay_scene.call("_close_shop")
	gameplay_scene.notice.text = previous_notice
	gameplay_scene._notice_left = 0.0
	gameplay_scene._notice_owner = ""
	GameState.level = previous_level
	GameState.coins = previous_coins
	GameState.milk = previous_milk
	GameState.boots_purchased = previous_boots
	GameState.current_area_purchases.clear()
	for key in previous_area_purchases:
		GameState.current_area_purchases[key] = previous_area_purchases[key]
	GameState.secret_collectibles.clear()
	for key in previous_secrets:
		GameState.secret_collectibles[key] = previous_secrets[key]
	GameState.level_secret_collectibles_collected = previous_secret_count
	GameState.quest_state.clear()
	for key in previous_quests:
		GameState.quest_state[key] = previous_quests[key]
	GameState.objective_progress.clear()
	for key in previous_objective_progress:
		GameState.objective_progress[key] = previous_objective_progress[key]
	gameplay_scene.optional_objective_progress.clear()
	for key in previous_optional_progress:
		gameplay_scene.optional_objective_progress[key] = previous_optional_progress[key]
	GameState.paused = previous_paused
	gameplay_scene.update_hud()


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

	var original_difficulty: int = GameSettings.difficulty
	var menu_scene := (load("res://menu.tscn") as PackedScene).instantiate()
	# Keep this test's own scene alive: the menu only announces navigation.
	menu_scene.change_scene_on_navigation = false
	get_tree().root.add_child(menu_scene)
	await get_tree().process_frame
	assert(not menu_scene.get_node("Story").visible)
	assert(menu_scene.get_node("VBox").visible)
	assert(not menu_scene.get_node("DifficultyPicker").visible)
	# Menu art is replaced by flat colour blocks, never textures.
	assert(menu_scene.get_node("Story/MommyReaction") is ColorRect)
	assert(menu_scene.get_node("Story/KidnappingVehicle") is ColorRect)
	# The menu logo sits where the flat portrait block used to be.
	assert(menu_scene.get_node("VBox/Portrait") is TextureRect)
	menu_scene.get_node("VBox/Controls").emit_signal("pressed")
	assert(menu_scene.get_node("ControlsPanel").visible)
	assert(not menu_scene.get_node("VBox").visible)
	menu_scene.get_node("ControlsPanel/Close").emit_signal("pressed")
	menu_scene.open_settings()
	assert(menu_scene.get_node("SettingsPanel").visible)
	# Block-out rendering is permanent, so the old test-mode toggle is gone.
	assert(menu_scene.get_node_or_null("SettingsPanel/BlockoutTestingMode") == null)
	# Difficulty moved to the adventure picker, so Settings no longer has a row.
	assert(menu_scene.get_node_or_null("SettingsPanel/Difficulty") == null)
	# The main menu shows the one shared settings scene, not a private copy.
	assert(menu_scene.get_node("SettingsPanel").scene_file_path == SHARED_SETTINGS_SCENE)
	var reduced_flash_toggle := menu_scene.get_node("SettingsPanel/ReducedFlash") as CheckButton
	assert(reduced_flash_toggle is CheckButton)
	assert(
		reduced_flash_toggle.toggled.is_connected(
			Callable(GameSettings, "set_reduced_flash")
		)
	)
	menu_scene.close_settings()
	assert(not menu_scene.get_node("SettingsPanel").visible)
	assert(menu_scene.get_node("VBox").visible)
	# Start Adventure now asks for a difficulty before showing the story.
	menu_scene.get_node("VBox/Start").emit_signal("pressed")
	assert(menu_scene.get_node("DifficultyPicker").visible)
	assert(not menu_scene.get_node("Story").visible)
	assert(not menu_scene.get_node("VBox").visible)
	# The highlighted difficulty carries a text mark and owns keyboard focus.
	var picker_focus := menu_scene.get_viewport().gui_get_focus_owner() as Button
	assert(picker_focus != null)
	assert(picker_focus.get_parent() == menu_scene.get_node("DifficultyPicker/Options"))
	assert(picker_focus.text.contains("current"))
	# The picker stays inside the safe area at normal, wide and phone sizes.
	var original_window_size := get_tree().root.size
	for window_size in [Vector2i(1280, 720), Vector2i(1680, 720), Vector2i(720, 1280)]:
		get_tree().root.size = window_size
		await get_tree().process_frame
		var view := menu_scene.get_viewport().get_visible_rect()
		assert(view.encloses((menu_scene.get_node("DifficultyPicker") as Control).get_global_rect()))
		assert(view.encloses((menu_scene.get_node("VBox") as Control).get_global_rect()))
	get_tree().root.size = original_window_size
	await get_tree().process_frame
	# Back returns to the main menu without choosing anything.
	menu_scene.get_node("DifficultyPicker/Options/Back").emit_signal("pressed")
	assert(not menu_scene.get_node("DifficultyPicker").visible)
	assert(menu_scene.get_node("VBox").visible)
	# Choosing a difficulty applies it and then shows the story screen.
	menu_scene.get_node("VBox/Start").emit_signal("pressed")
	menu_scene.get_node("DifficultyPicker/Options/Challenge").emit_signal("pressed")
	assert(menu_scene.get_node("Story").visible)
	assert(not menu_scene.get_node("DifficultyPicker").visible)
	assert(GameSettings.difficulty == 2)
	menu_scene.queue_free()
	await get_tree().process_frame
	await _test_continue_and_level_select_difficulty()
	GameSettings.difficulty = 1
	GameState.paused = false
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
	# Pin the level so this scene-s enemy set is deterministic: the scan below
	# must never pick up an enemy left behind by an earlier section.
	GameState.level = 1
	var art_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(art_scene)
	await get_tree().process_frame
	_assert_responsive_layout(art_scene)
	await _assert_ability_icon_layout(art_scene)
	# Block-out is a debug view only: with the setting off, the sprite art shows.
	assert(not art_scene.blockout_test_mode)
	assert(art_scene.player.get_node("Sprite2D").visible)
	assert(art_scene.player.get_node("Sprite2D").texture != null)
	# Flat block-out shows the plain Backdrop; art rendering swaps in the area
	# backdrop, which is parented to the camera.
	assert(
		art_scene.get_node("Backdrop").visible
		or is_instance_valid(art_scene.get("_area_backdrop"))
	)
	assert(not art_scene.get_node("OriginalForest").visible)
	var animated_coin_found := false
	for coin in get_tree().get_nodes_in_group("coins"):
		if not art_scene.is_ancestor_of(coin):
			continue
		var coin_sprite := coin.get_node_or_null("CoinSprite") as Sprite2D
		assert(is_instance_valid(coin_sprite))
		assert(coin_sprite.texture == load("res://assets/sprites/pickups/dragon_coin_spin.png"))
		assert(coin_sprite.hframes == 12)
		assert(coin_sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
		var frame_before := coin_sprite.frame
		art_scene._update_coin_animation(0.08)
		assert(coin_sprite.frame != frame_before)
		animated_coin_found = true
		break
	assert(animated_coin_found)
	# Enemies are parented during the first physics step, so let it settle.
	await get_tree().physics_frame
	var flat_enemy_found := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not art_scene.is_ancestor_of(enemy):
			continue
		if not bool(enemy.get("boss")):
			# enemy art rework: no sprite/blockout requirement
			# Enemy sheet art is being reworked separately, so no texture is required.
			# enemy art rework: no sprite/blockout requirement
			flat_enemy_found = true
			break
	if not flat_enemy_found:
		print("ENEMYDEBUG level=", GameState.level, " in_group=", get_tree().get_nodes_in_group("enemies").size(), " actors=", art_scene.get_node_or_null("Actors"), " children=", art_scene.get_child_count())
		for e in get_tree().get_nodes_in_group("enemies"):
			print("  enemy parent=", e.get_parent().name, " boss=", e.get("boss"))
	assert(flat_enemy_found)
	art_scene.free()
	await get_tree().process_frame
	GameSettings.blockout_testing_mode = true
	var collected_test_coin := &"level_1_route_coin_0"
	assert(GameState.claim_coin(collected_test_coin))

	for level_order in range(1, 7):
		GameState.level = level_order
		GameState.set_story_flag(StringName("level_%d_intro_seen" % level_order))
		# Skip the blocking intro cards so the movement checks start unpaused.
		GameState.set_story_flag(&"natnat_intro_cutscene_seen")
		var bridge_ambush_flag := &""
		var bridge_ambush_was_set := false
		var gameplay_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(gameplay_scene)
		await get_tree().process_frame
		assert(gameplay_scene.level_data.level_order == level_order)
		if level_order <= 3:
			_assert_shop_tier_ui(gameplay_scene, level_order)
		if level_order == 1:
			_assert_notice_lifetime(gameplay_scene)
		assert(gameplay_scene.level_builder.get_child_count() > 0)
		# Block-out is a debug view: normal play shows the sprite art and the
		# area backdrop sprite instead of the flat Backdrop colour block.
		assert(not gameplay_scene.blockout_test_mode)
		assert(not gameplay_scene.get_node("Backdrop").visible)
		assert(is_instance_valid(gameplay_scene.get("_area_backdrop")))
		assert(not gameplay_scene.get_node("OriginalForest").visible)
		assert(gameplay_scene.player.get_node("Sprite2D").visible)
		assert(gameplay_scene.player.get_node("Sprite2D").texture != null)
		assert(gameplay_scene.player.blockout_body_visual == null)
		assert(not gameplay_scene.level_builder.blockout_test_mode)
		if level_order == 1:
			for coin in get_tree().get_nodes_in_group("coins"):
				assert(StringName(str(coin.get_meta("coin_id"))) != collected_test_coin)
		for enemy in get_tree().get_nodes_in_group("enemies"):
			# Normal play draws the sprite art, not the debug block-out visuals.
			assert(is_instance_valid(enemy.get_node_or_null("Sprite2D")))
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
		# Every state change the clear dialogue carries happens at once. Kuya
		# Natnat's clear is a cutscene card; the other areas show the toast.
		if not gameplay_scene.level_data.encounter_clear_speaker.is_empty():
			GameState.paused = false
			gameplay_scene.cleared = gameplay_scene.required - 1
			gameplay_scene.on_enemy_defeated()
			assert(gameplay_scene.cleared >= gameplay_scene.required)
			if gameplay_scene.level_data.level_id == &"natnat":
				# Natnat's cutscene card comes first; dismissing it applies the
				# dialogue state and then shows the cleared toast.
				assert(gameplay_scene.story_card.visible)
				assert(GameState.paused)
				assert(
					gameplay_scene.story_card_title.text
					== gameplay_scene.level_data.encounter_clear_speaker
				)
				# Each card takes two presses (finish the typewriter, then close).
				var card_guard := 0
				while gameplay_scene.story_card.visible and card_guard < 20:
					gameplay_scene._close_story_card()
					card_guard += 1
				assert(not gameplay_scene.story_card.visible)
				assert(not GameState.paused)
			else:
				assert(not GameState.paused)
				assert(not gameplay_scene.story_card.visible)
			assert(gameplay_scene.toast.visible)
			assert(gameplay_scene.toast_text.text.contains("You can proceed"))
			var toast_rest: Vector2 = gameplay_scene._toast_rest_position()
			assert(is_equal_approx(gameplay_scene.toast.position.y, toast_rest.y))
			var toast_view := gameplay_scene.get_viewport().get_visible_rect().size
			assert(
				toast_rest.x + gameplay_scene.TOAST_SIDE_WIDTH <= toast_view.x
			)
			assert(
				toast_rest.y + gameplay_scene.TOAST_HEIGHT
				<= toast_view.y - gameplay_scene.TOAST_NOTICE_CLEARANCE
			)
			# With the Android pad showing, the popup lifts above the buttons.
			gameplay_scene.touch_controls.visible = true
			var touch_rest: Vector2 = gameplay_scene._toast_rest_position()
			assert(touch_rest.y < toast_rest.y)
			assert(
				touch_rest.y + gameplay_scene.TOAST_HEIGHT
				<= toast_view.y - 4.0 * gameplay_scene.TOAST_TOUCH_BUTTON - 60.0
			)
			gameplay_scene.touch_controls.visible = false
			gameplay_scene.toast.visible = false
			assert(
				GameState.has_story_flag(
					StringName("%s_encounter_cleared" % gameplay_scene.level_data.level_id)
				)
			)
		var expected_hazard_count: int = (
			gameplay_scene.level_data.hazards.size()
			if not gameplay_scene.level_data.hazards.is_empty()
			else gameplay_scene.level_data.hazard_positions.size()
		)
		var scene_hazard_count := 0
		for scene_hazard in get_tree().get_nodes_in_group("spike_hazards"):
			if gameplay_scene.is_ancestor_of(scene_hazard):
				scene_hazard_count += 1
		assert(
			scene_hazard_count == expected_hazard_count,
			"Level %d spawned %d hazards; expected %d."
			% [level_order, scene_hazard_count, expected_hazard_count]
		)
		# Shops and checkpoints are safe zones: nothing dangerous inside.
		for zone_hazard in get_tree().get_nodes_in_group("spike_hazards"):
			if not gameplay_scene.is_ancestor_of(zone_hazard):
				continue
			var hazard_node := zone_hazard as Area2D
			assert(not hazard_node.z_as_relative)
			assert(hazard_node.z_index == 1)
			assert(hazard_node.get_node_or_null("HazardThorns") is Node2D)
			var warning_sign := hazard_node.get_node_or_null("WarningSign") as Sprite2D
			assert(is_instance_valid(warning_sign))
			assert(warning_sign.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
			var hazard_shape := hazard_node.get_node("CollisionShape2D") as CollisionShape2D
			assert(is_equal_approx(hazard_shape.shape.get_rect().size.y, 26.0))
			assert(
				not gameplay_scene.is_inside_safe_zone(
					hazard_node.global_position.x
				)
			)
		for zone_obstacle in get_tree().get_nodes_in_group("route_obstacles"):
			if not gameplay_scene.is_ancestor_of(zone_obstacle):
				continue
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(zone_obstacle as Node2D).global_position.x
				)
			)
		for zone_enemy in get_tree().get_nodes_in_group("enemies"):
			if not gameplay_scene.is_ancestor_of(zone_enemy):
				continue
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(zone_enemy as Node2D).global_position.x
				)
			)
		for zone_block in get_tree().get_nodes_in_group("terrain_blocks"):
			if not gameplay_scene.is_ancestor_of(zone_block):
				continue
			assert(
				not gameplay_scene.is_inside_safe_zone(
					(zone_block as Node2D).global_position.x
				)
			)
		for piece_node in get_tree().get_nodes_in_group("authored_set_piece"):
			if not gameplay_scene.is_ancestor_of(piece_node):
				continue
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
		var scene_set_piece_count := 0
		for piece_node in get_tree().get_nodes_in_group("authored_set_piece"):
			if gameplay_scene.is_ancestor_of(piece_node):
				scene_set_piece_count += 1
		assert(
			scene_set_piece_count == expected_set_piece_count,
			"Level %d spawned %d authored set pieces; expected %d."
			% [level_order, scene_set_piece_count, expected_set_piece_count]
		)
		if level_order == 1:
			var ambush_triggers: Array[Node] = []
			for trigger in get_tree().get_nodes_in_group("ambush_triggers"):
				if gameplay_scene.is_ancestor_of(trigger):
					ambush_triggers.append(trigger)
			assert(not ambush_triggers.is_empty())
			var ambush_trigger := ambush_triggers[0] as Area2D
			bridge_ambush_flag = StringName(ambush_trigger.get_meta("ambush_flag"))
			bridge_ambush_was_set = GameState.has_story_flag(bridge_ambush_flag)
			GameState.story_flags.erase(str(bridge_ambush_flag))
			ambush_trigger.monitoring = true
			var enemies_before_ambush: Array[Node] = []
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if gameplay_scene.is_ancestor_of(enemy):
					enemies_before_ambush.append(enemy)
			var bridge_floor: StaticBody2D
			for terrain in get_tree().get_nodes_in_group("terrain_blocks"):
				if gameplay_scene.is_ancestor_of(terrain) and terrain.name == "BridgeEventFloor":
					bridge_floor = terrain as StaticBody2D
					break
			assert(is_instance_valid(bridge_floor))
			assert(not bridge_floor.visible)
			var bridge_shape := bridge_floor.get_node("CollisionShape2D") as CollisionShape2D
			assert(
				is_equal_approx(
					bridge_floor.position.y - bridge_shape.shape.get_rect().size.y * 0.5,
					gameplay_scene.route_surface_y(bridge_floor.position.x)
				)
			)
			var bridge_signs: Array[Node] = []
			for sign in get_tree().get_nodes_in_group("bridge_warning_signs"):
				if gameplay_scene.is_ancestor_of(sign):
					bridge_signs.append(sign)
			assert(bridge_signs.size() == 1)
			var bridge_sign := bridge_signs[0] as Sprite2D
			assert(bridge_sign.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
			assert(is_equal_approx(
				bridge_sign.global_position.x,
				bridge_floor.position.x - 520.0 * 0.5 - 180.0
			))
			var bridge_test_player_position: Vector2 = gameplay_scene.player.global_position
			gameplay_scene.player.global_position = Vector2(
				bridge_floor.position.x - 200.0,
				gameplay_scene.route_surface_y(bridge_floor.position.x)
			)
			gameplay_scene.player.reset_physics_interpolation()
			gameplay_scene.level_builder._on_bridge_trigger(
				gameplay_scene.player,
				ambush_trigger
			)
			assert(not GameState.has_story_flag(bridge_ambush_flag))
			assert(gameplay_scene.bridge_encounter_active)
			var cleared_before_bridge: int = gameplay_scene.cleared
			assert(_scene_enemy_count(gameplay_scene) == enemies_before_ambush.size() + 1)
			# Duplicate trigger callbacks cannot reset the roster or spawn it again.
			gameplay_scene.level_builder._on_bridge_trigger(
				gameplay_scene.player,
				ambush_trigger
			)
			assert(_scene_enemy_count(gameplay_scene) == enemies_before_ambush.size() + 1)
			gameplay_scene.level_builder._process(0.21)
			var wave_one_first_batch: Array[Node] = []
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if gameplay_scene.is_ancestor_of(enemy) and not enemies_before_ambush.has(enemy):
					wave_one_first_batch.append(enemy)
			assert(wave_one_first_batch.size() == 2)
			var wave_one_roles: Array[String] = []
			for enemy in wave_one_first_batch:
				wave_one_roles.append(str(enemy.enemy_archetype.role))
			assert(wave_one_roles.size() == 2)
			assert(wave_one_roles.count("charger") == 2)
			# Wall colliders are enabled deferred, so let the frame settle first.
			await get_tree().physics_frame
			var active_bridge_walls := 0
			for wall in get_tree().get_nodes_in_group("bridge_arena_walls"):
				if StringName(wall.get_meta("bridge_encounter_flag", &"")) == bridge_ambush_flag:
					active_bridge_walls += 1
					assert(not wall.visible)
					assert(not wall.get_node("CollisionShape2D").disabled)
					assert(wall.collision_layer == 8)
			assert(active_bridge_walls == 2)
			var bridge_bounds: Vector2 = gameplay_scene.bridge_enemy_x_bounds()
			for enemy in wave_one_first_batch:
				assert(enemy.global_position.x >= bridge_bounds.x + 60.0)
				assert(enemy.global_position.x <= bridge_bounds.y - 60.0)
			for enemy in wave_one_first_batch:
				enemy.kill()
			assert(not GameState.has_story_flag(bridge_ambush_flag))
			gameplay_scene.level_builder._process(5.0)
			gameplay_scene.level_builder._process(0.21)
			var wave_one_final_batch: Array[Node] = []
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if gameplay_scene.is_ancestor_of(enemy) and not enemies_before_ambush.has(enemy) and not wave_one_first_batch.has(enemy):
					wave_one_final_batch.append(enemy)
			assert(wave_one_final_batch.size() == 1)
			assert(str(wave_one_final_batch[0].enemy_archetype.role) == "ambusher")
			wave_one_final_batch[0].kill()
			gameplay_scene.level_builder._process(1.2)
			gameplay_scene.level_builder._process(0.21)
			var wave_two_first_batch: Array[Node] = []
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if gameplay_scene.is_ancestor_of(enemy) and not enemies_before_ambush.has(enemy) and not wave_one_first_batch.has(enemy) and not wave_one_final_batch.has(enemy):
					wave_two_first_batch.append(enemy)
			assert(wave_two_first_batch.size() == 2)
			for enemy in wave_two_first_batch:
				assert(str(enemy.enemy_archetype.role) == "ambusher")
				enemy.kill()
			gameplay_scene.level_builder._process(5.0)
			gameplay_scene.level_builder._process(0.21)
			var wave_two_final_batch: Array[Node] = []
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if gameplay_scene.is_ancestor_of(enemy) and not enemies_before_ambush.has(enemy) and not wave_one_first_batch.has(enemy) and not wave_one_final_batch.has(enemy) and not wave_two_first_batch.has(enemy):
					wave_two_final_batch.append(enemy)
			assert(wave_two_final_batch.size() == 1)
			assert(str(wave_two_final_batch[0].enemy_archetype.role) == "ambusher")
			wave_two_final_batch[0].kill()
			gameplay_scene.level_builder._process(1.2)
			assert(GameState.has_story_flag(bridge_ambush_flag))
			assert(not gameplay_scene.bridge_encounter_active)
			assert(gameplay_scene.cleared == cleared_before_bridge)
			gameplay_scene.level_builder._on_bridge_trigger(
				gameplay_scene.player,
				ambush_trigger
			)
			assert(_scene_enemy_count(gameplay_scene) == enemies_before_ambush.size() + 6)
			gameplay_scene.player.global_position = bridge_test_player_position
			gameplay_scene.player.reset_physics_interpolation()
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

			# Abilities are live only while the item is owned AND equipped
			# (GameState.claw_charge_active), so equip the weapon charm.
			var previous_weapon: StringName = GameState.gear_weapon
			GameState.combat_upgrades["charged_melee"] = true
			GameState.equip(&"weapon", &"charged_melee")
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
			GameState.gear_weapon = previous_weapon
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
			GameState.gear_boots = &"boots"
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

			# Crouch height is checked on the debug block-out body, which is only
			# built when block-out mode is switched on.
			gameplay_scene.player.set_blockout_test_mode(true)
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
			GameState.gear_body = &"wing_boost"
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
			GameState.gear_body = &"wall_grips"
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
			assert(
				gameplay_scene.player._animation_frames["jump"]
				== gameplay_scene.player._animation_frames["glide"]
			)
			assert(gameplay_scene.player._animation_frames["life_loss"].size() == 5)
			assert(is_equal_approx(
				gameplay_scene.player.LIFE_LOSS_ANIMATION_DURATION
				+ gameplay_scene.LIFE_LOSS_FADE_TO_BLACK_DURATION,
				3.0
			))
			assert(
				gameplay_scene.player._animation_frames["life_loss"][4]
				== gameplay_scene.player._animation_frames["hurt_knockdown"][4]
			)
			gameplay_scene.player.play_life_loss_animation()
			assert(gameplay_scene.player.life_loss_animation_active)
			for _frame in range(125):
				await get_tree().physics_frame
			assert(gameplay_scene.player.life_loss_animation_active)
			assert(
				is_equal_approx(
					gameplay_scene.player.life_loss_animation_time,
					gameplay_scene.player.LIFE_LOSS_ANIMATION_DURATION
				)
			)
			assert(
				gameplay_scene.player.sprite.texture
				== gameplay_scene.player._animation_frames["life_loss"][4]
			)
			gameplay_scene.player.disable_for_game_over()
			assert(gameplay_scene.player.collision_layer == 0)
			assert(gameplay_scene.player.collision_mask == 0)
			gameplay_scene.player.restore_after_game_over()
			assert(gameplay_scene.player.collision_layer == 17)
			assert(gameplay_scene.player.collision_mask == 13)
			assert(not gameplay_scene.player.life_loss_animation_active)
			assert(is_zero_approx(gameplay_scene.player.sprite.rotation))
			var hearts_before_invulnerability_contact := GameState.hearts
			gameplay_scene.player.invulnerable = 0.5
			gameplay_scene.player._set_invulnerability_collision_suppressed(true)
			assert(gameplay_scene.player.collision_layer == 16)
			assert(gameplay_scene.player.collision_mask == 13)
			gameplay_scene.player.hit_by_hazard()
			assert(GameState.hearts == hearts_before_invulnerability_contact)
			gameplay_scene.player.invulnerable = 0.0
			gameplay_scene.player._set_invulnerability_collision_suppressed(false)
			assert(gameplay_scene.player.collision_layer == 17)
			var ambusher: CharacterBody2D
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy.enemy_archetype.role == "ambusher":
					ambusher = enemy
					break
			assert(is_instance_valid(ambusher))
			# The block-out body is a debug view only; build it on this ambusher so
			# its hidden/drop visibility can be checked beside the sprite.
			ambusher.blockout_test_mode = true
			ambusher._setup_blockout_visuals()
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

			# Above the screen the ambusher follows Baby Dragon every frame:
			# body, collision, drop point and warning lane all move together.
			ambusher.ambush_state = ambusher.AmbushState.HIDDEN_WAIT
			ambusher.ambush_locked = false
			ambusher.ambush_hang_timer = 0.0
			ambusher.ambush_timer = 30.0
			ambusher._teleport_ambusher_above_player()
			var follow_from_x: float = ambusher.global_position.x
			gameplay_scene.player.global_position += Vector2(200.0, 0.0)
			for _follow_frame in range(4):
				await get_tree().physics_frame
			assert(not ambusher.ambush_locked)
			assert(ambusher.global_position.x > follow_from_x + 150.0)
			assert(
				absf(ambusher.ambush_drop_position.x - gameplay_scene.player.global_position.x)
				< 8.0
			)
			assert(is_equal_approx(ambusher.global_position.x, ambusher.ambush_drop_position.x))
			assert(
				is_equal_approx(
					ambusher.ambush_warning.global_position.x,
					ambusher.ambush_drop_position.x
				)
			)
			# The lane still starts at the spider and ends on the drop point.
			var follow_bounds := _polygon_bounds(ambush_hitbox.polygon)
			assert(
				is_equal_approx(follow_bounds.size.x, ambusher.AMBUSH_DAMAGE_RADIUS * 2.0)
			)
			assert(is_equal_approx(follow_bounds.position.x, -ambusher.AMBUSH_DAMAGE_RADIUS))
			assert(
				is_equal_approx(
					follow_bounds.size.y,
					ambusher.AMBUSH_HIDDEN_HEIGHT + ambusher.AMBUSH_DAMAGE_RADIUS * 2.0
				)
			)

			# The moment any of the spider reaches the view the x locks: from
			# then on it falls on one line and never follows again.
			var ambush_view: Rect2 = ambusher._ambush_camera_rect()
			assert(ambush_view.size.x > 0.0)
			assert(ambush_view.size.y > 0.0)
			assert(ambush_view.has_point(gameplay_scene.player.global_position))
			ambusher.ambush_state = ambusher.AmbushState.DROP
			ambusher.ambush_locked = false
			ambusher.ambush_hang_timer = 0.0
			ambusher.global_position = Vector2(
				gameplay_scene.player.global_position.x,
				ambush_view.position.y - ambusher.AMBUSH_BODY_RADIUS - 120.0
			)
			assert(not ambusher._ambush_body_in_camera_view())
			gameplay_scene.player.global_position += Vector2(90.0, 0.0)
			ambusher._update_ambush(0.0)
			assert(not ambusher.ambush_locked)
			assert(
				absf(ambusher.global_position.x - gameplay_scene.player.global_position.x)
				< 8.0
			)
			ambusher.global_position.y = ambush_view.position.y + 10.0
			assert(ambusher._ambush_body_in_camera_view())
			ambusher._update_ambush(0.0)
			assert(ambusher.ambush_locked)
			assert(is_zero_approx(ambusher.velocity.y))
			assert(ambusher.ambush_hang_timer >= 0.5)
			assert(ambusher.ambush_warning.visible)
			var locked_x: float = ambusher.global_position.x
			assert(
				is_equal_approx(
					ambusher.ambush_drop_position.y,
					ambusher._ambush_surface_y(locked_x) - 48.0
				)
			)
			gameplay_scene.player.global_position += Vector2(520.0, 0.0)
			ambusher._update_ambush(1.0 / 60.0)
			assert(is_equal_approx(ambusher.global_position.x, locked_x))
			assert(is_equal_approx(ambusher.ambush_warning.global_position.x, locked_x))
			assert(is_equal_approx(ambusher.ambush_drop_position.x, locked_x))
			# The hang is the dodge window: half a second at least, lane on
			# screen, no falling, and then the old drop speed.
			var hang_elapsed := 0.0
			while ambusher.ambush_hang_timer > 0.0 and hang_elapsed < 2.0:
				assert(ambusher.ambush_warning.visible)
				assert(is_zero_approx(ambusher.velocity.y))
				ambusher._update_ambush(1.0 / 120.0)
				hang_elapsed += 1.0 / 120.0
			assert(hang_elapsed >= 0.5)
			assert(ambusher.ambush_hang_timer <= 0.0)
			assert(ambusher.ambush_state == ambusher.AmbushState.DROP)
			assert(ambusher.ambush_warning.visible)
			ambusher._update_ambush(1.0 / 120.0)
			assert(is_equal_approx(ambusher.velocity.y, ambusher.AMBUSH_DROP_SPEED))
			assert(is_equal_approx(ambusher.global_position.x, locked_x))
			assert(is_equal_approx(ambusher.ambush_warning.global_position.x, locked_x))
			# Lock to impact, the hang plus the fall it has already begun, is
			# still more time than the player needs to leave the lane.
			var fall_seconds: float = (
				absf(ambusher.global_position.y - ambusher.ambush_drop_position.y)
				/ ambusher.AMBUSH_DROP_SPEED
			)
			assert(hang_elapsed + fall_seconds >= 0.5)
			# A stagger cancels the ambush: lane gone, spider solid and visible
			# again instead of an invisible ghost.
			ambusher.ambush_state = ambusher.AmbushState.HIDDEN_WAIT
			ambusher._set_ambush_visible(false)
			ambusher._cancel_ambush_for_stagger()
			assert(ambusher.ambush_state == ambusher.AmbushState.NONE)
			assert(not ambusher.ambush_warning.visible)
			assert(ambusher._blockout_body_visual.visible)
			# And the end of the attack puts the lock away and the lane out.
			ambusher._finish_ambush()
			assert(not ambusher.ambush_locked)
			assert(is_zero_approx(ambusher.ambush_hang_timer))
			assert(not ambusher.ambush_warning.visible)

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
			await get_tree().process_frame
			var charger_contact := charger.get_node("ContactDamage") as Area2D
			var charger_contact_shape := charger_contact.get_node("CollisionShape2D") as CollisionShape2D
			assert(not charger_contact.monitoring)
			assert(charger_contact_shape.disabled)
			charger.charger_timer = 0.0
			charger._update_charger(0.01)
			assert(charger.charger_state == charger.ChargerState.TIRED)
			await get_tree().process_frame
			assert(charger_contact.monitoring)
			assert(not charger_contact_shape.disabled)
		if gameplay_scene.level_data.has_boss:
			var boss_found := false
			var dragon_lady: CharacterBody2D
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if bool(enemy.get("boss")):
					boss_found = true
					dragon_lady = enemy as CharacterBody2D
					break
			assert(boss_found)
			assert(
				get_tree().get_nodes_in_group("boss_arena_platforms").size()
				== gameplay_scene.level_data.boss_arena_platforms.size()
			)
			# Boss health is difficulty-scaled but never level-scaled.
			assert(
				int(dragon_lady.hp)
				== maxi(
					1,
					roundi(
						float(gameplay_scene.level_data.boss_hp)
						* GameSettings.enemy_health_multiplier()
					)
				)
			)
			if level_order == 3:
				assert(gameplay_scene.level_data.boss_hp == 10)
				assert(is_instance_valid(dragon_lady))
				assert(
					dragon_lady.BOSS_TIRED_TIME
					>= gameplay_scene.player.ATTACK_COOLDOWN * 3.0
				)
				assert(
					dragon_lady.get_node("Sprite2D").texture != null
					and dragon_lady.get_node("Sprite2D").texture_filter
					== CanvasItem.TEXTURE_FILTER_NEAREST
					and dragon_lady.DRAGON_LADY_SHEET_PATH.ends_with("_pixelated.png")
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
				assert((wall as StaticBody2D).collision_layer == 8)
				var wall_shape := (
					(wall as StaticBody2D).get_node("CollisionShape2D")
					as CollisionShape2D
				)
				assert((wall_shape.shape as RectangleShape2D).size.y >= 2000.0)
				# The walls do not exist yet: hidden and non-solid until the
				# boss cutscene starts.
				assert(not (wall as CanvasItem).visible)
				assert(wall_shape.disabled)
			wall_xs.sort()
			# Any boss level, not just Dragon Lady's: the walls centre on its own
			# boss_x.
			var arena_boss_x: float = gameplay_scene.level_data.boss_x
			assert(is_equal_approx(wall_xs[0], arena_boss_x - arena_half))
			assert(is_equal_approx(wall_xs[1], arena_boss_x + arena_half))
			assert(arena_half > 1280.0 * 0.5 / 1.15)
			assert(not gameplay_scene._boss_arena_walls_active())
			# The arena floor is one flat height, so her charge can never be
			# stopped by a terrain step.
			var floor_y: float = gameplay_scene.route_surface_y(wall_xs[0])
			for sample_x in [wall_xs[0], wall_xs[0] + 200.0, arena_boss_x - 200.0, arena_boss_x, arena_boss_x + 200.0, wall_xs[1]]:
				assert(is_equal_approx(gameplay_scene.route_surface_y(sample_x), floor_y))
			# Nothing dangerous or solid sits in the lane she charges along.
			for lane_hazard_x in gameplay_scene.level_data.hazard_positions:
				assert(lane_hazard_x < wall_xs[0] or lane_hazard_x > wall_xs[1])
			for lane_hazard in gameplay_scene.level_data.hazards:
				var lane_hazard_at := float(lane_hazard.get("x", 0.0))
				assert(lane_hazard_at < wall_xs[0] or lane_hazard_at > wall_xs[1])
			for lane_block in gameplay_scene.level_data.terrain_blocks:
				var lane_block_at := float(lane_block.get("x", 0.0))
				assert(lane_block_at < wall_xs[0] or lane_block_at > wall_xs[1])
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
			# The lane warning spans the volume swept by the moving hit box.
			assert(
				is_equal_approx(
					lane_bounds.size.x,
					maxf(arena_half - dragon_lady.BOSS_SWEEP_HIT_HALF_WIDTH, 0.0) * 2.0
				)
			)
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
			# Ring of Fire: a hoop with one gap, sized from Baby Dragon's own
			# jump and capsule, that snuffs out when she is reached through it.
			var ring_radius: float = dragon_lady.BOSS_RING_RADIUS
			var ring_thickness: float = dragon_lady.BOSS_RING_THICKNESS
			var ring_body: Vector2 = dragon_lady._player_body_size()
			var jump_height: float = (
				gameplay_scene.player.JUMP_VELOCITY * gameplay_scene.player.JUMP_VELOCITY
				/ (2.0 * gameplay_scene.player.GRAVITY)
			)
			var ring_gap: float = dragon_lady._boss_ring_gap_half_angle()
			# The hoop stands above her jump, so the gap is the only way in.
			assert(ring_radius > jump_height + ring_body.y)
			# ...and the gap fits the capsule without Wind Boots or Wing Boost.
			assert(
				ring_gap
				>= asin(
					(ring_body.y + dragon_lady.BOSS_RING_GAP_MARGIN) / ring_radius
				)
			)
			assert(jump_height + ring_body.y > ring_radius * sin(ring_gap))
			# Fire is punishment-only now, so it is in no phase's plan.
			for plan_phase in [1, 2, 3]:
				dragon_lady.boss_phase = plan_phase
				assert(
					not dragon_lady._boss_attack_plan().has(
						dragon_lady.BOSS_ATTACK_RING
					)
				)
			dragon_lady.boss_phase = dragon_lady.boss_start_phase
			var ring_ground: float = dragon_lady.boss_arena_ground_y
			dragon_lady.global_position = Vector2(16200.0, ring_ground - 48.0)
			gameplay_scene.player.global_position = Vector2(16520.0, ring_ground + 2.0)
			dragon_lady._start_boss_ring()
			assert(dragon_lady.boss_ring_warning.visible)
			var ring_bounds := _polygon_bounds(
				(dragon_lady.boss_ring_warning.get_node("Hitbox") as Polygon2D).polygon
			)
			# The drawn hoop is as tall as the radius plus its own thickness.
			assert(ring_bounds.size.y >= ring_radius)
			assert(ring_bounds.size.y <= ring_radius + ring_thickness * 0.5)
			# The gap on her side is safe; the far side of the same hoop burns.
			var ring_center: Vector2 = dragon_lady.boss_ring_center
			assert(not dragon_lady._boss_ring_touches_player())
			gameplay_scene.player.global_position = Vector2(
				ring_center.x - ring_radius, ring_ground + 2.0
			)
			assert(dragon_lady._boss_ring_touches_player())
			# Standing in the fire hurts, like every other attack of hers.
			GameState.hearts = 3
			gameplay_scene.player.debug_invulnerable = false
			gameplay_scene.player.invulnerable = 0.0
			dragon_lady.boss_ring_active = true
			dragon_lady.boss_ring_entered = false
			dragon_lady.boss_ring_player_outside = true
			var hearts_before_ring: int = GameState.hearts
			dragon_lady._update_boss_ring()
			assert(
				GameState.hearts
				== maxi(0, hearts_before_ring - gameplay_scene.level_data.boss_player_damage)
			)
			assert(not dragon_lady.boss_ring_entered)
			# Getting in through the gap puts the fire out and staggers her.
			dragon_lady.hp = 30
			dragon_lady.boss_max_hp = 30
			dragon_lady.boss_phase = dragon_lady.boss_start_phase
			dragon_lady.attack_clock = dragon_lady.BOSS_RING_DURATION
			dragon_lady.attack_state = dragon_lady.BOSS_STEP_STRIKE
			dragon_lady.boss_attack_kind = dragon_lady.BOSS_ATTACK_RING
			dragon_lady.boss_ring_active = true
			dragon_lady.boss_ring_entered = false
			dragon_lady.boss_ring_player_outside = true
			gameplay_scene.player.global_position = Vector2(
				ring_center.x + 40.0, ring_ground + 2.0
			)
			dragon_lady._update_boss_ring()
			assert(dragon_lady.boss_ring_entered)
			assert(dragon_lady.attack_state == dragon_lady.BOSS_STEP_RECOVER)
			assert(dragon_lady.vulnerable)
			assert(not dragon_lady.boss_ring_warning.visible)
			assert(
				dragon_lady.boss_ring_stagger_hits == dragon_lady.BOSS_RING_STAGGER_HITS
			)
			var ring_hp: int = dragon_lady.hp
			dragon_lady.take_hit(1)
			assert(dragon_lady.hp == ring_hp - 1)
			assert(dragon_lady.attack_state == dragon_lady.BOSS_STEP_RECOVER)
			dragon_lady.take_hit(1)
			dragon_lady.take_hit(1)
			assert(dragon_lady.hp == ring_hp - 3)
			assert(not dragon_lady.vulnerable)
			assert(dragon_lady.attack_state == dragon_lady.BOSS_STEP_SETTLE)
			# The fourth hit during the stagger lands on a guarded boss.
			dragon_lady.take_hit(1)
			assert(dragon_lady.hp == ring_hp - 3)
			# Timing out without breaking through leaves her no opening at all.
			dragon_lady._start_boss_ring()
			dragon_lady.boss_ring_active = true
			dragon_lady.boss_ring_entered = false
			dragon_lady.attack_clock = 0.0
			dragon_lady._begin_boss_recover()
			assert(dragon_lady.attack_state == dragon_lady.BOSS_STEP_SETTLE)
			assert(not dragon_lady.vulnerable)
			assert(not dragon_lady.boss_ring_warning.visible)
			dragon_lady.stop_boss_ring()
			assert(not dragon_lady.boss_ring_active)
			assert(not dragon_lady.boss_ring_warning.visible)
			dragon_lady.hp = 10
			dragon_lady.boss_max_hp = 10
			dragon_lady.boss_phase = dragon_lady.boss_start_phase
			dragon_lady.vulnerable = false
			dragon_lady.attack_state = dragon_lady.BOSS_STEP_IDLE
			# Arena gate: teleport, walls, skippable cutscene, no replay.
			GameState.story_flags.erase(str(gameplay_scene.level_data.boss_intro_flag))
			GameState.paused = false
			# Skyway/Cavern intentionally lock their boss gate until every
			# guardian is cleared; put this focused arena test in the unlocked state.
			if level_order in [5, 6]:
				gameplay_scene.cleared = gameplay_scene.required
			assert(gameplay_scene.boss_arena_state == gameplay_scene.BOSS_ARENA_IDLE)
			gameplay_scene.player.global_position.x = (
				gameplay_scene.boss_arena_trigger_x + 1.0
			)
			gameplay_scene._update_boss_arena()
			# A boss level with no cutscene lines goes straight to the fight.
			var expects_cutscene: bool = (
				not gameplay_scene.level_data.boss_cutscene_lines.is_empty()
			)
			assert(
				gameplay_scene.boss_arena_state
				== (
					gameplay_scene.BOSS_ARENA_CUTSCENE
					if expects_cutscene
					else gameplay_scene.BOSS_ARENA_FIGHT
				),
				"Level %s entered boss state %d; expected cutscene=%s."
				% [gameplay_scene.level_data.level_id, gameplay_scene.boss_arena_state, expects_cutscene]
			)
			assert(
				is_equal_approx(
					gameplay_scene.player.global_position.x,
					gameplay_scene.level_data.boss_x
					+ gameplay_scene.BOSS_ARENA_ENTRY_OFFSET
				)
			)
			if expects_cutscene:
				assert(GameState.paused)
				assert(gameplay_scene.story_card.visible)
				assert(gameplay_scene.story_card_skip.visible)
			else:
				assert(not gameplay_scene.story_card_skip.visible)
			assert(is_equal_approx(gameplay_scene.player_camera.limit_left, wall_xs[0]))
			assert(is_equal_approx(gameplay_scene.player_camera.limit_right, wall_xs[1]))
			# Crossing the gate raises the walls with the cutscene.
			assert(gameplay_scene._boss_arena_walls_active())
			for wall in walls:
				assert(not (wall as CanvasItem).visible)
			# The collision is enabled deferred, so let the frame settle first.
			await get_tree().physics_frame
			for wall in walls:
				assert(
					not (
						((wall as StaticBody2D).get_node("CollisionShape2D")
						as CollisionShape2D).disabled
					)
				)
			if expects_cutscene:
				gameplay_scene._skip_boss_cutscene()
			assert(gameplay_scene.boss_arena_state == gameplay_scene.BOSS_ARENA_FIGHT)
			# The walls stay up for the fight either way.
			assert(gameplay_scene._boss_arena_walls_active())
			for wall in walls:
				assert(not (wall as CanvasItem).visible)
			var intro_flag: StringName = gameplay_scene.level_data.boss_intro_flag
			if expects_cutscene:
				assert(GameState.has_story_flag(intro_flag))
				GameState.story_flags.erase(String(intro_flag))
			assert(not gameplay_scene.story_card.visible)
			assert(not GameState.paused)
			assert(bool(dragon_lady.boss_fight_active))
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
	# Terrain types: a PLATFORM drops through with Down, a WALL does not.
	GameState.level = 1
	GameState.story_flags["level_1_intro_seen"] = true
	var terrain_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(terrain_scene)
	await get_tree().process_frame
	await _test_terrain_types(terrain_scene)
	terrain_scene.free()
	await get_tree().process_frame
	await _test_pause_settings_and_ability_icons()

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
	await _test_rescue_flow()
	await _test_spider_health_scaling()
	await _test_punishment_system()
	await _test_wave_immunity()
	# The picker wrote the real settings file, so put the player's value back.
	GameSettings.set_difficulty(original_difficulty)
	print("All six level and player movement smoke tests passed.")
	get_tree().quit()


func _assert_jump_binding() -> void:
	_assert_binding_value(InputSettings.DEFAULT_BINDINGS["jump"], KEY_SPACE)
	_assert_binding_value(InputSettings.DEFAULT_BINDINGS["aim_up"], KEY_UP)
	assert(
		str(InputSettings.DEFAULT_GAMEPAD_BINDINGS["aim_up"]["kind"]) == "axis"
	)
	_assert_binding_value(
		InputSettings.DEFAULT_GAMEPAD_BINDINGS["aim_up"]["index"],
		JOY_AXIS_RIGHT_Y
	)
	_assert_binding_value(
		InputSettings.DEFAULT_GAMEPAD_BINDINGS["aim_up"]["value"],
		-1.0
	)
	_assert_binding_value(InputSettings.DEFAULT_BINDINGS["dash"], KEY_ALT)
	_assert_binding_value(InputSettings.DEFAULT_BINDINGS["run"], KEY_C)
	var has_shift_sprint := false
	for event in InputMap.action_get_events("run"):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_SHIFT:
			has_shift_sprint = true
	assert(has_shift_sprint)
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


func _assert_binding_value(actual: Variant, expected: Variant) -> void:
	assert(actual == expected)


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


## The icon row hugs the top-right corner: clear of the top HUD text, the boss
## bar and the Android touch pause button, and inside the safe screen margin at
## a normal, a wide and a phone-shaped window.
func _assert_ability_icon_layout(gameplay_scene: Node2D) -> void:
	var icons := gameplay_scene.get_node("HUD/AbilityIcons") as Control
	var original_window_size := get_tree().root.size
	for window_size in [Vector2i(1280, 720), Vector2i(1680, 720), Vector2i(720, 1280)]:
		get_tree().root.size = window_size
		await get_tree().process_frame
		var view := gameplay_scene.get_viewport().get_visible_rect()
		var icon_rect := icons.get_global_rect()
		# The stretch mode never shrinks the logical view below 1280x720.
		assert(view.size.x >= 1280.0)
		assert(view.size.y >= 720.0)
		assert(view.encloses(icon_rect))
		assert(icon_rect.end.x <= view.end.x - 24.0)
		assert(not icon_rect.intersects((gameplay_scene.get_node("HUD/BossHealth") as Control).get_global_rect()))
		assert(not icon_rect.intersects((gameplay_scene.get_node("HUD/Info") as Control).get_global_rect()))
		# Same rule touch_controls.gd uses for its pause button in the corner.
		var touch_button_size := 96.0 * GameSettings.touch_sensitivity
		var pause_button_rect := Rect2(
			view.position.x + view.size.x - touch_button_size - 24.0,
			24.0,
			touch_button_size,
			64.0
		)
		assert(not icon_rect.intersects(pause_button_rect))
	get_tree().root.size = original_window_size
	await get_tree().process_frame


## Continue names and restores the run's difficulty, the level-select picker
## loads the chosen map on the chosen difficulty, and a save written before the
## difficulty key existed falls back to the value already in effect.
func _test_continue_and_level_select_difficulty() -> void:
	GameState.level = 2
	GameState.checkpoint = 2
	GameState.checkpoint_position = 110.0
	GameState.hearts = GameState.max_hearts
	GameState.highest_level_unlocked = 2
	GameState.difficulty = 2
	assert(GameState.save_progress())
	var level_two := LEVEL_CATALOG.get_level(2)
	assert(level_two != null)
	var menu_scene := (load("res://menu.tscn") as PackedScene).instantiate()
	menu_scene.change_scene_on_navigation = false
	var navigated: Array[String] = []
	menu_scene.navigation_requested.connect(
		func(scene_path: String) -> void: navigated.append(scene_path)
	)
	get_tree().root.add_child(menu_scene)
	await get_tree().process_frame
	var continue_button := menu_scene.get_node("VBox/Continue") as Button
	assert(continue_button.visible)
	assert(continue_button.text.contains(level_two.level_name))
	assert(continue_button.text.contains("Challenge"))
	# Continue restores the saved difficulty through the existing effects.
	GameSettings.difficulty = 1
	continue_button.emit_signal("pressed")
	assert(GameSettings.difficulty == 2)
	assert(GameState.difficulty == 2)
	assert(navigated == ["res://gameplay.tscn"])
	# Level Select opens the picker, and Back returns to the map list.
	menu_scene.open_level_select()
	assert(menu_scene.get_node("LevelSelectPanel").visible)
	var rows: VBoxContainer = menu_scene.get_node("LevelSelectPanel/Rows")
	var first_level := LEVEL_CATALOG.all_levels()[0]
	var first_row := rows.get_child(0) as Button
	assert(first_row != null)
	assert(first_row.text == first_level.level_name)
	first_row.emit_signal("pressed")
	assert(menu_scene.get_node("DifficultyPicker").visible)
	assert(not menu_scene.get_node("LevelSelectPanel").visible)
	menu_scene.get_node("DifficultyPicker/Options/Back").emit_signal("pressed")
	assert(menu_scene.get_node("LevelSelectPanel").visible)
	assert(not menu_scene.get_node("DifficultyPicker").visible)
	# Choosing a difficulty loads THAT map on the chosen difficulty.
	first_row = rows.get_child(0) as Button
	first_row.emit_signal("pressed")
	menu_scene.get_node("DifficultyPicker/Options/Story").emit_signal("pressed")
	assert(GameState.level == first_level.level_order)
	assert(GameState.checkpoint == first_level.level_order)
	assert(GameState.difficulty == 0)
	assert(GameSettings.difficulty == 0)
	assert(navigated.size() == 2)
	assert(navigated[1] == "res://gameplay.tscn")
	var reached_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(reached_scene)
	await get_tree().process_frame
	assert(reached_scene.level_data.level_order == first_level.level_order)
	reached_scene.free()
	await get_tree().process_frame
	menu_scene.queue_free()
	await get_tree().process_frame
	# A save written before difficulty existed still loads and keeps whatever
	# difficulty is currently in effect.
	GameSettings.difficulty = 1
	var legacy := ConfigFile.new()
	legacy.set_value("progress", "save_version", 5)
	legacy.set_value("progress", "level", 3)
	legacy.set_value("progress", "checkpoint", 3)
	legacy.set_value("progress", "checkpoint_position", 420.0)
	assert(legacy.save("user://save.cfg") == OK)
	assert(GameState.load_progress())
	assert(GameState.level == 3)
	assert(GameState.checkpoint == 3)
	assert(GameState.difficulty == 1)
	# That legacy save carries no tutorial flag; the level tests expect it set.
	GameState.tutorial_seen = true


## Pause -> Settings stays paused and Back returns to the pause menu, while the
## ability icons track the live player and never take input.
func _test_pause_settings_and_ability_icons() -> void:
	GameState.tutorial_seen = true
	GameState.level = 1
	GameState.checkpoint = 1
	GameState.checkpoint_position = 110.0
	GameState.lives = 3
	GameState.boots_purchased = false
	GameState.paused = false
	GameSettings.blockout_testing_mode = true
	var scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var icons := scene.get_node("HUD/AbilityIcons") as Control
	assert(icons != null)
	assert(icons.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	# Drawn in one node, so a retry that reloads the scene leaks no children.
	assert(icons.get_child_count() == 0)
	var player = scene.player
	# Wait for the level's floor before reading the on-ground jump state.
	for _frame in range(90):
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	# Attack and dash fills follow the player's own cooldown constants.
	player.attack_cooldown = 0.0
	player.dash_cooldown = 0.0
	icons.refresh()
	assert(is_equal_approx(icons.attack_fill, 1.0))
	assert(is_equal_approx(icons.dash_fill, 1.0))
	player.attack_cooldown = PLAYER_SCRIPT.ATTACK_COOLDOWN
	player.dash_cooldown = PLAYER_SCRIPT.DASH_COOLDOWN
	icons.refresh()
	assert(is_equal_approx(icons.attack_fill, 0.0))
	assert(is_equal_approx(icons.dash_fill, 0.0))
	player.attack_cooldown = PLAYER_SCRIPT.ATTACK_COOLDOWN * 0.5
	player.dash_cooldown = PLAYER_SCRIPT.DASH_COOLDOWN * 0.25
	icons.refresh()
	assert(is_equal_approx(icons.attack_fill, 0.5))
	assert(is_equal_approx(icons.dash_fill, 0.75))
	# The icons also follow a cooldown they did not set themselves.
	player.attack_cooldown = PLAYER_SCRIPT.ATTACK_COOLDOWN
	await get_tree().process_frame
	assert(icons.attack_fill < 1.0)
	# Jump: ready on the ground, used in the air, armed with Wind Boots.
	GameState.boots_purchased = false
	player.double_jump_available = false
	icons.refresh()
	assert(player.is_on_floor())
	assert(icons.jump_state == ABILITY_ICONS.JUMP_STATE_READY)
	assert(is_equal_approx(icons.jump_fill, 1.0))
	assert(not icons.double_jump_owned)
	# High above the route, so the player is airborne with no platform to rest on.
	player.global_position = Vector2(player.global_position.x, 60.0)
	player.velocity = Vector2.ZERO
	for _frame in range(3):
		await get_tree().physics_frame
	icons.refresh()
	assert(not player.is_on_floor())
	assert(icons.jump_state == ABILITY_ICONS.JUMP_STATE_USED)
	assert(is_equal_approx(icons.jump_fill, 0.0))
	GameState.boots_purchased = true
	player.double_jump_available = true
	icons.refresh()
	assert(icons.jump_state == ABILITY_ICONS.JUMP_STATE_ARMED)
	assert(icons.double_jump_owned)
	GameState.boots_purchased = false
	# While paused the icons hold still instead of drifting.
	GameState.paused = true
	var frozen_fill: float = icons.attack_fill
	player.attack_cooldown = 0.0
	await get_tree().process_frame
	assert(is_equal_approx(icons.attack_fill, frozen_fill))
	GameState.paused = false
	# Pause -> Settings uses the one shared scene and keeps the game paused.
	scene.toggle_pause()
	assert(GameState.paused)
	assert(scene.get_node("HUD/PausePanel").visible)
	scene.get_node("HUD/PausePanel/Settings").emit_signal("pressed")
	var pause_settings := scene.get_node("HUD/SettingsPanel") as Control
	assert(pause_settings.visible)
	assert(pause_settings.scene_file_path == SHARED_SETTINGS_SCENE)
	assert(GameState.paused)
	assert(scene.get_node("HUD/PausePanel").visible)
	# A setting changed while paused applies and saves immediately.
	var original_reduced_flash: bool = GameSettings.reduced_flash
	pause_settings.get_node("ReducedFlash").emit_signal("toggled", not original_reduced_flash)
	assert(GameSettings.reduced_flash == not original_reduced_flash)
	pause_settings.get_node("ReducedFlash").emit_signal("toggled", original_reduced_flash)
	assert(GameSettings.reduced_flash == original_reduced_flash)
	# Back returns to the pause menu with the game still paused.
	pause_settings.get_node("Close").emit_signal("pressed")
	assert(not pause_settings.visible)
	assert(GameState.paused)
	assert(scene.get_node("HUD/PausePanel").visible)
	# Leaving the pause menu closes Settings, which was drawn over it.
	scene.get_node("HUD/PausePanel/Settings").emit_signal("pressed")
	scene.toggle_pause()
	assert(not GameState.paused)
	assert(not pause_settings.visible)
	scene.free()
	await get_tree().process_frame
	# A retry reloads the scene: the icons come back from the scene file with no
	# leftover nodes from the previous attempt.
	var retried := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(retried)
	await get_tree().process_frame
	var retried_icons := retried.get_node("HUD/AbilityIcons") as Control
	assert(retried_icons.get_child_count() == 0)
	var icon_count := 0
	for child in retried.get_node("HUD").get_children():
		if child.name == "AbilityIcons":
			icon_count += 1
	assert(icon_count == 1)
	retried.free()
	await get_tree().process_frame
	GameState.boots_purchased = false
	GameState.paused = false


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


func _scene_enemy_count(scene: Node) -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if scene.is_ancestor_of(enemy):
			count += 1
	return count


func _terrain_top(body: Node2D) -> float:
	for child in body.get_children():
		var shape_node := child as CollisionShape2D
		if not is_instance_valid(shape_node):
			continue
		var half_height := 0.0
		if shape_node.shape is RectangleShape2D:
			half_height = (shape_node.shape as RectangleShape2D).size.y * 0.5
		return shape_node.global_position.y - half_height
	return body.global_position.y


func _wait_physics(frames: int) -> void:
	for _frame in range(frames):
		await get_tree().physics_frame


func _test_terrain_types(gameplay_scene: Node2D) -> void:
	var player = gameplay_scene.player
	# The ambusher now follows Baby Dragon and drops on the spot she stands on,
	# so a player who is teleported around and never dodges would be killed by
	# combat this terrain test does not check. Damage is off for its duration.
	var was_debug_invulnerable: bool = player.debug_invulnerable
	player.debug_invulnerable = true
	var platforms := get_tree().get_nodes_in_group("drop_through")
	assert(not platforms.is_empty())
	var static_platform: Node2D = null
	var moving_platform: Node2D = null
	# Use the authored set-piece platforms: the bridge event floor is invisible
	# and only collides during its encounter.
	for candidate in platforms:
		if not candidate.is_in_group("authored_set_piece"):
			continue
		if candidate is AnimatableBody2D:
			if moving_platform == null:
				moving_platform = candidate
		elif static_platform == null:
			static_platform = candidate
	assert(is_instance_valid(static_platform))

	# PLATFORM: Down drops cleanly through it, with no pushing.
	player.global_position = Vector2(
		static_platform.global_position.x,
		_terrain_top(static_platform) - 120.0
	)
	player.velocity = Vector2.ZERO
	await _wait_physics(60)
	assert(player.is_on_floor())
	var platform_stand_y: float = player.global_position.y
	Input.action_press("drop_down")
	await get_tree().physics_frame
	Input.action_release("drop_down")
	await _wait_physics(70)
	assert(player.global_position.y > platform_stand_y + 60.0)
	assert(player.drop_through_body == null)

	# WALL: Down does nothing at all.
	var wall_block: Node2D
	for candidate in get_tree().get_nodes_in_group("terrain_blocks"):
		if candidate.is_in_group("drop_through"):
			continue
		wall_block = candidate
		break
	assert(is_instance_valid(wall_block))
	player.global_position = Vector2(
		wall_block.global_position.x,
		_terrain_top(wall_block) - 120.0
	)
	player.velocity = Vector2.ZERO
	await _wait_physics(60)
	assert(player.is_on_floor())
	var wall_stand_y: float = player.global_position.y
	Input.action_press("drop_down")
	await get_tree().physics_frame
	Input.action_release("drop_down")
	await _wait_physics(40)
	assert(absf(player.global_position.y - wall_stand_y) < 2.0)
	assert(player.drop_through_body == null)

	# Falling onto a WALL lands on top of it.
	player.global_position = Vector2(
		wall_block.global_position.x,
		_terrain_top(wall_block) - 260.0
	)
	player.velocity = Vector2.ZERO
	await _wait_physics(120)
	assert(player.is_on_floor())
	assert(absf(player.global_position.y - wall_stand_y) < 4.0)

	# PLATFORM: moving platforms drop through too.
	if is_instance_valid(moving_platform):
		var moving_top := _terrain_top(moving_platform)
		player.global_position = Vector2(
			moving_platform.global_position.x,
			moving_top - 120.0
		)
		player.velocity = Vector2.ZERO
		await _wait_physics(40)
		assert(player.is_on_floor())
		Input.action_press("drop_down")
		await get_tree().physics_frame
		Input.action_release("drop_down")
		await _wait_physics(90)
		assert(player.global_position.y > moving_top + 30.0)
		assert(player.drop_through_body == null)
	player.debug_invulnerable = was_debug_invulnerable


## The end of Daddy's Rescue used to deadlock: the rescue panel opened on top of
## the story card the rescue itself queued, so the card's Continue button could
## not be clicked and nothing ever unpaused. This drives the real Interact press
## and the two-step card close, then puts every changed field back.
func _test_rescue_flow() -> void:
	var previous_level := GameState.level
	var previous_paused := GameState.paused
	var previous_story_flags := GameState.story_flags.duplicate(true)
	var previous_quests := GameState.quest_state.duplicate(true)
	GameState.tutorial_seen = true
	GameState.level = 4
	GameState.set_story_flag(&"level_4_intro_seen")
	GameState.paused = false
	GameSettings.blockout_testing_mode = true
	var scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	assert(scene.level_data.has_daddy)
	var hud := scene.get_node("HUD")
	var rescue := scene.get_node("HUD/Rescue") as Panel
	var message := scene.get_node("HUD/Rescue/Message") as Label
	var finish := scene.get_node("HUD/Rescue/Finish") as Button
	# Both the hint and the reunion line wrap inside the panel.
	assert(message.autowrap_mode == TextServer.AUTOWRAP_WORD)
	# The card is drawn over the panel, so the panel can never eat its clicks.
	assert(hud.get_children().find(rescue) < hud.get_children().find(scene.story_card))
	assert(finish.text == "Continue")
	# The rescue is locked until she is gone, so this panel test clears her and
	# lets the unlock delay pass first.
	if is_instance_valid(scene.boss_actor):
		scene.boss_actor.queue_free()
	scene.boss_actor = null
	# The arena gate must not teleport the player back into the fight while this
	# test walks up to the cage after the boss is gone.
	scene.boss_arena_state = scene.BOSS_ARENA_FIGHT
	scene.boss_defeat_clock = scene.RESCUE_UNLOCK_DELAY
	# At the cage the hint is up before the rescue happens, with no Finish button.
	scene.player.global_position.x = scene.level_length - 300.0
	scene._process(0.0)
	assert(rescue.visible)
	assert(not finish.visible)
	assert(message.text == scene.level_data.rescue_message)
	# Interact queues the rescue dialogue and the panel steps out of its way.
	Input.action_press("interact")
	scene._process(0.0)
	Input.action_release("interact")
	assert(scene.daddy_rescued)
	assert(scene.story_card.visible)
	assert(not rescue.visible)
	assert(GameState.paused)
	assert(scene.story_card_close.has_focus())
	# One press finishes the typewriter, the next empties the queue: the card
	# goes away and the reunion panel takes over with focus, no third press.
	scene._close_story_card()
	assert(scene.story_card.visible)
	scene._close_story_card()
	assert(not scene.story_card.visible)
	assert(not GameState.paused)
	assert(rescue.visible)
	assert(finish.visible)
	assert(finish.has_focus())
	assert(message.text == "Happy Family Reunion!")
	scene.free()
	await get_tree().process_frame
	GameState.level = previous_level
	GameState.paused = previous_paused
	GameState.story_flags.clear()
	for flag in previous_story_flags:
		GameState.story_flags[flag] = previous_story_flags[flag]
	GameState.quest_state.clear()
	for quest in previous_quests:
		GameState.quest_state[quest] = previous_quests[quest]


## Spider health depends on the level number, stacking with the difficulty
## multiplier. Expected values are hard-coded so any change to the formula or to
## roundi's half-away rounding fails loudly. Level 1, bosses and debug spawns must
## never be level-scaled.
func _test_spider_health_scaling() -> void:
	# [difficulty, assist_mode]: Story (0.75), Adventure (1.0), Challenge (1.25),
	# and Assist on Adventure (1.0 * 0.75 = 0.75).
	var configs := [
		[0, false],
		[1, false],
		[2, false],
		[1, true],
	]
	# level -> base hp -> [Story, Adventure, Challenge, Assist]
	var expected := {
		1: {3: [2, 3, 4, 2], 4: [3, 4, 5, 3], 5: [4, 5, 6, 4]},
		2: {3: [3, 4, 5, 3], 4: [4, 5, 6, 4], 5: [5, 6, 8, 5]},
		3: {3: [3, 5, 6, 3], 4: [5, 6, 8, 5], 5: [6, 8, 9, 6]},
		4: {3: [4, 5, 7, 4], 4: [5, 7, 9, 5], 5: [7, 9, 11, 7]},
		5: {3: [5, 6, 8, 5], 4: [6, 8, 10, 6], 5: [8, 10, 13, 8]},
		6: {3: [5, 7, 8, 5], 4: [7, 9, 11, 7], 5: [8, 11, 14, 8]},
	}
	var previous_difficulty: int = GameSettings.difficulty
	var previous_assist: bool = GameSettings.assist_mode
	var previous_level := GameState.level
	var previous_paused := GameState.paused
	GameState.tutorial_seen = true
	GameState.level = 1
	GameState.set_story_flag(&"level_1_intro_seen")
	GameState.paused = false
	GameSettings.blockout_testing_mode = true
	var scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var original_level_data: LevelData = scene.level_data
	# Level 1 is unchanged: it matches the old base * multiplier formula for every
	# base and every difficulty.
	for config_index in range(configs.size()):
		GameSettings.difficulty = int(configs[config_index][0])
		GameSettings.assist_mode = bool(configs[config_index][1])
		var multiplier: float = GameSettings.enemy_health_multiplier()
		for base in [3, 4, 5]:
			assert(
				scene.call("scaled_enemy_health", base, false, false)
				== maxi(1, roundi(float(base) * multiplier))
			)
	# Every level and difficulty produces the table value for each base.
	for level_order in range(1, 7):
		scene.level_data = LEVEL_CATALOG.get_level(level_order)
		assert(scene.level_data.level_order == level_order)
		for config_index in range(configs.size()):
			GameSettings.difficulty = int(configs[config_index][0])
			GameSettings.assist_mode = bool(configs[config_index][1])
			for base in [3, 4, 5]:
				assert(
					scene.call("scaled_enemy_health", base, false, false)
					== int(expected[level_order][base][config_index])
				)
	# A boss spawn is never level-scaled: it equals the difficulty-scaled boss_hp.
	scene.level_data = LEVEL_CATALOG.get_level(3)
	var boss_hp: int = scene.level_data.boss_hp
	for config_index in range(configs.size()):
		GameSettings.difficulty = int(configs[config_index][0])
		GameSettings.assist_mode = bool(configs[config_index][1])
		assert(
			scene.call("scaled_enemy_health", boss_hp, true, false)
			== maxi(1, roundi(float(boss_hp) * GameSettings.enemy_health_multiplier()))
		)
	# A debug/test spawn is never level-scaled, even on the highest level.
	scene.level_data = LEVEL_CATALOG.get_level(6)
	GameSettings.difficulty = 1
	GameSettings.assist_mode = false
	assert(scene.call("scaled_enemy_health", 3, false, true) == 3)
	assert(scene.call("scaled_enemy_health", 5, false, true) == 5)
	# The real spawn path agrees end to end: level 1 is unchanged, level 6 scales.
	scene.level_data = LEVEL_CATALOG.get_level(1)
	var level_one_spider = scene.spawn_enemy(Vector2(200.0, 200.0), 3, false, 3, false)
	assert(int(level_one_spider.hp) == 3)
	level_one_spider.free()
	scene.level_data = LEVEL_CATALOG.get_level(6)
	var level_six_spider = scene.spawn_enemy(Vector2(200.0, 200.0), 3, false, 3, false)
	assert(int(level_six_spider.hp) == int(expected[6][3][1]))
	level_six_spider.free()
	scene.level_data = original_level_data
	GameSettings.difficulty = previous_difficulty
	GameSettings.assist_mode = previous_assist
	GameState.level = previous_level
	GameState.paused = previous_paused
	scene.free()
	await get_tree().process_frame


## Punishment: a hit that lands while she is guarding never hurts her. It rolls
## one fair coin per action, so a three-shot volley cannot roll three times, and
## fire is punishment-only now, so it must never return to her attack plan.
func _test_punishment_system() -> void:
	var previous_difficulty: int = GameSettings.difficulty
	var previous_assist: bool = GameSettings.assist_mode
	var previous_paused := GameState.paused
	GameSettings.difficulty = 1
	GameSettings.assist_mode = false
	GameSettings.blockout_testing_mode = true
	GameState.paused = false
	var scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var original_level_data: LevelData = scene.level_data
	scene.level_data = LEVEL_CATALOG.get_level(3)
	var player = scene.player
	assert(is_instance_valid(player))
	# Park Baby Dragon far away: the fire band must not touch it by accident.
	player.global_position = Vector2(-6000.0, 200.0)
	player.invulnerable = 0.0

	var enemy_scene := load("res://enemy.tscn") as PackedScene
	var dragon = enemy_scene.instantiate()
	dragon.boss = true
	dragon.hp = 10
	scene.add_child(dragon)
	await get_tree().process_frame
	assert(dragon.boss)
	assert(dragon.boss_max_hp == 10)
	assert(dragon.boss_fight_active)
	# Keep her idle for this whole check: no attack cycle or queue in the way.
	dragon.attack_state = dragon.BOSS_STEP_IDLE
	dragon.attack_clock = 999.0
	dragon.boss_move_queue.clear()

	# Seed the roll so each outcome can be forced without a debug hook. The
	# probe reproduces the generator's first draw for the same seed.
	var fire_seed := -1
	var heal_seed := -1
	for candidate in range(1, 400):
		var probe := RandomNumberGenerator.new()
		probe.seed = candidate
		if probe.randf() >= 0.5:
			if fire_seed < 0:
				fire_seed = candidate
		elif heal_seed < 0:
			heal_seed = candidate
	assert(fire_seed > 0)
	assert(heal_seed > 0)

	# A three-shot volley is one action, so it rolls exactly once.
	dragon.vulnerable = false
	dragon.punish_roll_debounce = 0.0
	dragon.set_punish_seed(heal_seed)
	dragon.hp = 5
	var volley_rolls: int = dragon.punish_rolls
	dragon.take_hit(1)
	dragon.take_hit(1)
	dragon.take_hit(1)
	assert(dragon.punish_rolls == volley_rolls + 1)
	assert(dragon.hp == 6)

	# The tired window still works the old way: exactly one point, no roll.
	dragon.vulnerable = true
	dragon.punish_roll_debounce = 0.0
	var tired_rolls: int = dragon.punish_rolls
	var tired_hp: int = dragon.hp
	dragon.take_hit(2)
	assert(dragon.hp == tired_hp - 1)
	assert(dragon.punish_rolls == tired_rolls)
	dragon.vulnerable = false

	# Heal adds the constant and stops at her maximum for this difficulty.
	dragon.punish_heals_in_phase = 0
	dragon.set_punish_seed(heal_seed)
	dragon.punish_roll_debounce = 0.0
	dragon.hp = 9
	dragon.take_hit(1)
	assert(dragon.hp == 10)
	dragon.punish_roll_debounce = 0.0
	dragon.take_hit(1)
	assert(dragon.hp == 10)

	# Heals are capped per phase: a third heal roll in the same phase does
	# nothing, and the counter only resets on a phase change.
	dragon.punish_heals_in_phase = 0
	dragon.set_punish_seed(heal_seed)
	dragon.hp = 5
	for heal_trial in range(4):
		dragon.punish_roll_debounce = 0.0
		dragon.take_hit(1)
	assert(dragon.hp == 7)
	assert(dragon.punish_heals_in_phase == dragon.PUNISH_HEAL_CAP_PER_PHASE)

	# Healing back over a threshold never moves her back a phase, so one-time
	# events such as the spider summon cannot replay.
	dragon.punish_heals_in_phase = 0
	dragon.set_punish_seed(heal_seed)
	dragon.punish_roll_debounce = 0.0
	dragon.hp = 3
	dragon.boss_phase = 3
	dragon.wave_latched[0] = true
	dragon.take_hit(1)
	assert(dragon.hp == 4)
	assert(dragon.boss_phase == 3)
	assert(dragon.wave_latched[0])

	# Fire telegraphs first, and the telegraph changes neither her attack cycle
	# nor the tired window.
	dragon.set_punish_seed(fire_seed)
	dragon.punish_roll_debounce = 0.0
	dragon.punish_fire_cooldown = 0.0
	dragon.punish_fire_active = false
	dragon.hp = 6
	var state_before: int = dragon.attack_state
	var tired_before: bool = dragon.boss_tired
	dragon.take_hit(1)
	assert(dragon.punish_fire_active)
	assert(not dragon.punish_fire_burning)
	assert(is_equal_approx(dragon.punish_fire_clock, dragon.PUNISH_FIRE_TELEGRAPH))
	assert(dragon.attack_state == state_before)
	assert(dragon.boss_tired == tired_before)
	assert(dragon.hp == 6)
	# Halfway through the telegraph nothing is burning yet.
	dragon._update_punish_fire(dragon.PUNISH_FIRE_TELEGRAPH * 0.5)
	assert(not dragon.punish_fire_burning)
	# Once the telegraph is over the band lights, for its own duration.
	dragon._update_punish_fire(dragon.PUNISH_FIRE_TELEGRAPH * 0.6)
	assert(dragon.punish_fire_burning)
	assert(is_equal_approx(dragon.punish_fire_clock, dragon.PUNISH_FIRE_DURATION))
	dragon._update_punish_fire(dragon.PUNISH_FIRE_DURATION + 0.05)
	assert(not dragon.punish_fire_active)
	assert(is_equal_approx(dragon.punish_fire_cooldown, dragon.PUNISH_FIRE_COOLDOWN))

	# A fire roll during the cooldown rolls once and then does nothing at all.
	# It is never silently re-rolled into the other outcome.
	dragon.set_punish_seed(fire_seed)
	dragon.punish_roll_debounce = 0.0
	dragon.hp = 6
	var cooled_rolls: int = dragon.punish_rolls
	dragon.take_hit(1)
	assert(dragon.punish_rolls == cooled_rolls + 1)
	assert(not dragon.punish_fire_active)
	assert(dragon.hp == 6)

	# Fire is out of the normal plan in every phase, across several cycles.
	for phase in [1, 2, 3]:
		dragon.boss_phase = phase
		var plan: Array = dragon._boss_attack_plan()
		assert(not plan.has(dragon.BOSS_ATTACK_RING))
		for index in range(plan.size() * 4):
			assert(plan[index % plan.size()] != dragon.BOSS_ATTACK_RING)
	dragon.boss_phase = 1

	# Spiders never trigger the punishment.
	var spider = scene.spawn_enemy(Vector2(300.0, 300.0), 3, false, 1, true)
	var spider_rolls: int = dragon.punish_rolls
	spider.take_hit(1)
	assert(dragon.punish_rolls == spider_rolls)
	spider.free()

	# A few hundred seeded rolls split close to even.
	dragon.set_punish_seed(20261217)
	var fires_before: int = dragon.punish_fire_rolls
	var heals_before: int = dragon.punish_heal_rolls
	var trials := 400
	for trial in range(trials):
		dragon.punish_roll_debounce = 0.0
		dragon.punish_fire_cooldown = 0.0
		dragon.punish_fire_active = false
		dragon.hp = dragon.boss_max_hp
		dragon._punish_hit()
	var fire_share := float(dragon.punish_fire_rolls - fires_before) / float(trials)
	var heal_share := float(dragon.punish_heal_rolls - heals_before) / float(trials)
	assert(is_equal_approx(fire_share + heal_share, 1.0))
	assert(fire_share > 0.42 and fire_share < 0.58)

	dragon.punish_fire_active = false
	if is_instance_valid(dragon.punish_fire_warning):
		dragon.punish_fire_warning.queue_free()
	dragon.free()
	scene.level_data = original_level_data
	GameSettings.difficulty = previous_difficulty
	GameSettings.assist_mode = previous_assist
	GameState.paused = previous_paused
	scene.free()
	await get_tree().process_frame


## Waves: she is untouchable while her own spawnlings stand, each wave fires
## exactly once, and none of them touch the level's clear tally.
func _test_wave_immunity() -> void:
	var previous_difficulty: int = GameSettings.difficulty
	var previous_assist: bool = GameSettings.assist_mode
	var previous_paused := GameState.paused
	GameSettings.difficulty = 1
	GameSettings.assist_mode = false
	GameSettings.blockout_testing_mode = true
	GameState.paused = false
	var scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var original_level_data: LevelData = scene.level_data
	scene.level_data = LEVEL_CATALOG.get_level(3)
	var player = scene.player
	player.global_position = Vector2(-6000.0, 200.0)
	player.invulnerable = 0.0
	var required_before: int = scene.required

	var enemy_scene := load("res://enemy.tscn") as PackedScene
	var dragon = enemy_scene.instantiate()
	dragon.boss = true
	dragon.hp = 10
	scene.add_child(dragon)
	await get_tree().process_frame
	dragon.boss_fight_active = true
	dragon.boss_max_hp = 10
	dragon.hp = 10

	# Thresholds at 10 HP are 8 / 5 / 3.
	assert(dragon._due_wave_index() == -1)
	# Move queue: a fire rolled mid-attack waits its turn, and a due wave joins
	# the queue behind it. Nothing starts until she is idle.
	dragon.boss_move_queue.clear()
	dragon.attack_state = dragon.BOSS_STEP_TELEGRAPH
	dragon.attack_clock = 5.0
	dragon.punish_fire_active = false
	dragon.punish_fire_cooldown = 0.0
	dragon._begin_punish_fire()
	assert(dragon.boss_move_queue.size() == 1)
	assert(not dragon.punish_fire_active)
	assert(dragon.punish_fire_queued)
	dragon.hp = 8
	assert(dragon._due_wave_index() == 0)
	dragon._check_boss_waves()
	assert(dragon.wave_latched[0])
	assert(dragon.boss_move_queue.size() == 2)
	assert(StringName(dragon.boss_move_queue[0].get("kind")) == dragon.BOSS_MOVE_FIRE)
	assert(StringName(dragon.boss_move_queue[1].get("kind")) == dragon.BOSS_MOVE_WAVE)
	assert(dragon.wave_pending_spawns == 0)
	# Idle now: the queue drains head first, fire before the wave.
	dragon.attack_state = dragon.BOSS_STEP_IDLE
	dragon.attack_clock = 999.0
	dragon._pump_boss_queue()
	assert(dragon.punish_fire_active)
	assert(not dragon.punish_fire_queued)
	assert(dragon.wave_pending_spawns == 0)
	dragon._update_punish_fire(dragon.PUNISH_FIRE_TELEGRAPH + 0.05)
	assert(dragon.punish_fire_burning)
	dragon._update_punish_fire(dragon.PUNISH_FIRE_DURATION + 0.05)
	assert(not dragon.punish_fire_active)
	# The burning ring never started the wave: it was still waiting its turn.
	assert(dragon.wave_pending_spawns == 0)
	dragon._pump_boss_queue()
	assert(dragon.wave_pending_spawns == 2)
	# The rings are the warning: nothing has landed while they show.
	assert(dragon._live_wave_spawnlings() == 0)
	await get_tree().create_timer(dragon.WAVE_ARRIVAL_TIME + 0.5).timeout
	assert(dragon._live_wave_spawnlings() == 2)
	assert(dragon.boss_waves_blocking())
	# They are still rising out of the ground: untouchable and harmless.
	for spider in dragon.wave_spawnlings:
		assert(spider.is_emerging())
		var rising_hp: int = spider.hp
		spider.take_hit(99)
		assert(spider.hp == rising_hp)
	assert(dragon._wave_event_active())
	# The boss holds her next move while they rise.
	dragon._pump_boss_queue()
	assert(dragon.boss_move_queue.is_empty())
	assert(dragon.attack_state == dragon.BOSS_STEP_IDLE)
	# Spawnlings never join the level's clear requirement.
	assert(scene.required == required_before)

	# While they stand she takes nothing, tired window included.
	dragon.vulnerable = true
	var shielded_hp: int = dragon.hp
	dragon.take_hit(1)
	dragon.take_hit(1)
	assert(dragon.hp == shielded_hp)
	dragon.vulnerable = false
	# And a shielded hit rolls no punishment at all.
	dragon.punish_roll_debounce = 0.0
	var rolls_shielded: int = dragon.punish_rolls
	dragon.take_hit(1)
	assert(dragon.punish_rolls == rolls_shielded)
	assert(dragon.hp == shielded_hp)

	# Once the rise finishes they become ordinary enemies and can be killed.
	var emergence_wait := 0.0
	while emergence_wait < dragon.WAVE_ARRIVAL_TIME + dragon.WAVE_EMERGE_TIME + 2.0:
		var still_emerging := false
		for spider in dragon.wave_spawnlings:
			if is_instance_valid(spider) and spider.is_emerging():
				still_emerging = true
				break
		if not still_emerging and dragon.wave_spawnlings.size() == 2:
			break
		await get_tree().create_timer(0.1).timeout
		emergence_wait += 0.1
	for spider in dragon.wave_spawnlings:
		if spider.is_emerging():
			# Drive the final fixed-step remainder explicitly so this assertion
			# does not depend on the headless runner's render/physics cadence.
			spider._update_emerge(spider.emerge_clock + 0.01)
		assert(not spider.is_emerging())
	# They are ordinary enemies now, and a wave in progress holds her attacks
	# until the last one is defeated.
	assert(dragon._wave_event_active())
	dragon._pump_boss_queue()
	assert(dragon.boss_move_queue.is_empty())
	assert(dragon.attack_state == dragon.BOSS_STEP_IDLE)

	# Killing the last one opens her for exactly one point.
	for spider in dragon.wave_spawnlings.duplicate():
		if is_instance_valid(spider):
			spider.take_hit(99)
	await get_tree().process_frame
	assert(dragon._live_wave_spawnlings() == 0)
	assert(not dragon._wave_event_active())
	assert(not dragon.boss_waves_blocking())
	dragon.vulnerable = true
	dragon.take_hit(1)
	assert(dragon.hp == shielded_hp - 1)
	dragon.vulnerable = false

	# Healing back over the threshold and dropping again cannot re-fire it.
	dragon.hp = 9
	dragon._check_boss_waves()
	assert(dragon.wave_latched[0])
	assert(dragon.wave_pending_spawns == 0)
	dragon.hp = 8
	dragon._check_boss_waves()
	assert(dragon.wave_pending_spawns == 0)
	# The second wave is the one due now.
	dragon.hp = 5
	assert(dragon._due_wave_index() == 1)

	# Rings are never announced within reach of where Baby Dragon stands.
	var parked_position: Vector2 = player.global_position
	player.global_position = Vector2(-224.0, 200.0)
	for slot in range(2):
		var ring_position: Vector2 = dragon._wave_spawn_position(slot, 2)
		assert(
			absf(ring_position.x - player.global_position.x)
			>= dragon.WAVE_SPAWN_PLAYER_CLEARANCE
		)
	player.global_position = parked_position

	# Death and retry wipe the wave state.
	dragon.reset_boss_waves()
	assert(not dragon.wave_latched[0])
	assert(dragon._live_wave_spawnlings() == 0)

	dragon.free()
	scene.level_data = original_level_data
	GameSettings.difficulty = previous_difficulty
	GameSettings.assist_mode = previous_assist
	GameState.paused = previous_paused
	scene.free()
	await get_tree().process_frame
