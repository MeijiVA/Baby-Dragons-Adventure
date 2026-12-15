extends Node


func _ready() -> void:
	call_deferred("_start")


func _start() -> void:
	GameState.tutorial_seen = true
	GameState.boots_purchased = false
	GameState.wing_boost_purchased = false
	GameState.wall_grips_purchased = false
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
	assert(menu_scene.get_node("Story/MommyReaction").texture is AtlasTexture)
	menu_scene.get_node("VBox/Controls").emit_signal("pressed")
	assert(menu_scene.get_node("ControlsPanel").visible)
	assert(not menu_scene.get_node("VBox").visible)
	menu_scene.get_node("ControlsPanel/Close").emit_signal("pressed")
	menu_scene.get_node("VBox/Start").emit_signal("pressed")
	assert(menu_scene.get_node("Story").visible)
	assert(not menu_scene.get_node("VBox").visible)
	menu_scene.queue_free()
	await get_tree().process_frame

	for level_order in range(1, 7):
		GameState.level = level_order
		GameState.set_story_flag(StringName("level_%d_intro_seen" % level_order))
		var bridge_ambush_flag := &""
		var bridge_ambush_was_set := false
		var gameplay_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(gameplay_scene)
		await get_tree().process_frame
		assert(gameplay_scene.level_data.level_order == level_order)
		assert(gameplay_scene.level_builder.get_child_count() > 0)
		var expected_hazard_count: int = (
			gameplay_scene.level_data.hazards.size()
			if not gameplay_scene.level_data.hazards.is_empty()
			else gameplay_scene.level_data.hazard_positions.size()
		)
		assert(
			get_tree().get_nodes_in_group("spike_hazards").size()
			== expected_hazard_count
		)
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
			gameplay_scene.player.perform_melee(false, Vector2.RIGHT)
			for _frame in range(5):
				await get_tree().physics_frame
			assert(gameplay_scene.player.melee_area.monitoring)
			for _frame in range(15):
				await get_tree().physics_frame
			assert(not gameplay_scene.player.melee_area.monitoring)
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
			Input.action_release("crouch")
			await get_tree().physics_frame
			assert(not gameplay_scene.player.is_crouching)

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
			Input.action_press("jump")
			assert(gameplay_scene.player.get_attack_direction() == Vector2.UP)
			gameplay_scene.player._set_melee_hitbox(Vector2.UP)
			assert(gameplay_scene.player._melee_shape.size.y > gameplay_scene.player._melee_shape.size.x)
			Input.action_release("jump")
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
			ambusher.ambush_timer = ambusher.special_telegraph_time / 2.0
			ambusher._update_ambush(0.0)
			var ambush_path: Vector2 = ambusher.ambush_drop_position - ambush_start_position
			var ambush_sweep := ambusher.ambush_warning.get_node("Sweep") as Line2D
			assert(ambush_sweep.points[1].distance_to(ambush_path * 0.5) < 0.01)
			ambusher.ambush_timer = 0.0
			ambusher._update_ambush(0.01)
			assert(ambusher.ambush_state == ambusher.AmbushState.LEAP)
			assert(ambusher.velocity.y < 0.0)
			assert(ambusher.global_position == ambush_start_position)
			ambusher.ambush_timer = 0.0
			ambusher._update_ambush(0.01)
			assert(ambusher.ambush_state == ambusher.AmbushState.HIDDEN_WAIT)
			assert(not ambusher.get_node("Sprite2D").visible)
			assert(ambusher.ambush_timer >= 2.0)
			assert(ambusher.global_position == ambusher.ambush_hidden_position)
			ambusher.ambush_timer = 0.0
			ambusher._update_ambush(0.01)
			assert(ambusher.ambush_state == ambusher.AmbushState.DROP)
			assert(ambusher.get_node("Sprite2D").visible)

			var charger: CharacterBody2D
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if enemy.enemy_archetype.role == "charger":
					charger = enemy
					break
			assert(is_instance_valid(charger))
			charger._start_charger(1.0)
			assert(charger.charger_warning.visible)
			charger.charger_timer = charger.special_telegraph_time / 2.0
			charger._update_charger(0.0)
			var charger_path: Vector2 = charger.charger_warning.get_node("Track").points[1]
			var charger_sweep := charger.charger_warning.get_node("Sweep") as Line2D
			assert(charger_sweep.points[1].distance_to(charger_path * 0.5) < 0.01)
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
	GameState.story_completed = true
	GameState.last_completed_level = 4
	GameState.last_level_results = {"level": 4}
	var results_scene := (load("res://results.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(results_scene)
	await get_tree().process_frame
	assert(results_scene.get_node("Panel/Reunion").visible)
	assert(results_scene.get_node("Panel/Reunion/Mommy").texture is AtlasTexture)
	results_scene.free()
	print("All six level and player movement smoke tests passed.")
	get_tree().quit()


func _assert_jump_binding() -> void:
	assert(int(InputSettings.DEFAULT_BINDINGS["jump"]) == KEY_SPACE)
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
