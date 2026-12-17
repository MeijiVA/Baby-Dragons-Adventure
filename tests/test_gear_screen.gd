extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var gameplay_packed := load("res://gameplay.tscn") as PackedScene
	var gameplay_scene := gameplay_packed.instantiate() as Node2D
	root.add_child(gameplay_scene)
	await process_frame
	var game_state := root.get_node("GameState")
	game_state.set("paused", false)
	var previous_pause := bool(game_state.get("paused"))
	(gameplay_scene.get_node("HUD/StoryCard") as Control).visible = false

	var gear_press := InputEventAction.new()
	gear_press.action = "gear"
	gear_press.pressed = true
	gameplay_scene.call("_input", gear_press)
	await process_frame
	var gear_screen := gameplay_scene.get("gear_screen") as Control
	assert(is_instance_valid(gear_screen))
	assert(gear_screen.get_parent() == gameplay_scene.get_node("HUD"))
	assert(bool(game_state.get("paused")))
	assert(gear_screen.get_child_count() >= 2)

	gameplay_scene.call("_input", gear_press)
	await process_frame
	assert(not is_instance_valid(gameplay_scene.get("gear_screen")))
	assert(bool(game_state.get("paused")) == previous_pause)

	var previous_combat_upgrades: Dictionary = game_state.get("combat_upgrades").duplicate(true)
	var previous_weapon: StringName = game_state.get("gear_weapon")
	var previous_milk := int(game_state.get("milk"))
	game_state.set("combat_upgrades", {"multi_shot": true})
	game_state.set("gear_weapon", &"multi_shot")
	game_state.set("milk", 50)
	current_scene = gameplay_scene
	var player = gameplay_scene.get("player")
	player.attack_cooldown = 0.0
	player.fire(false, Vector2.RIGHT)
	assert(is_equal_approx(player.attack_cooldown, player.ATTACK_COOLDOWN * 0.9))
	assert(int(game_state.get("milk")) == 49)
	await process_frame
	var volley := get_nodes_in_group("player_projectiles")
	assert(volley.size() == 3)
	var volley_directions: Array[float] = []
	var shared_hits: Dictionary = volley[0].volley_hit_targets
	for projectile in volley:
		assert(projectile.damage == 1)
		assert(is_equal_approx(projectile.speed, 704.0))
		assert(is_same(projectile.volley_hit_targets, shared_hits))
		volley_directions.append(rad_to_deg(projectile.direction.angle()))
	volley_directions.sort()
	assert(is_equal_approx(volley_directions[0], -18.0))
	assert(is_equal_approx(volley_directions[1], 0.0))
	assert(is_equal_approx(volley_directions[2], 18.0))
	for projectile in volley:
		projectile.queue_free()
	game_state.set("combat_upgrades", previous_combat_upgrades)
	game_state.set("gear_weapon", previous_weapon)
	game_state.set("milk", previous_milk)

	gameplay_scene.queue_free()
	await process_frame
	print("Gear screen Tab open/close smoke test passed.")
	quit()
