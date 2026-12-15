extends Node


func _ready() -> void:
	call_deferred("_start")


func _start() -> void:
	GameState.tutorial_seen = true
	for level_order in range(1, 7):
		GameState.level = level_order
		GameState.set_story_flag(StringName("level_%d_intro_seen" % level_order))
		var gameplay_scene := (load("res://gameplay.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(gameplay_scene)
		await get_tree().process_frame
		assert(gameplay_scene.level_data.level_order == level_order)
		assert(gameplay_scene.level_builder.get_child_count() > 0)
		var expected_hazard_count := (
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
			for _frame in range(90):
				await get_tree().physics_frame
			assert(gameplay_scene.player.is_on_floor())
			var start_x: float = gameplay_scene.player.global_position.x
			Input.action_press("move_right")
			for _frame in range(30):
				await get_tree().physics_frame
			Input.action_release("move_right")
			assert(gameplay_scene.player.global_position.x > start_x + 20.0)
			Input.action_press("jump")
			for _frame in range(2):
				await get_tree().physics_frame
			Input.action_release("jump")
			assert(gameplay_scene.player.velocity.y < 0.0)
		if gameplay_scene.level_data.has_boss:
			var boss_found := false
			for enemy in get_tree().get_nodes_in_group("enemies"):
				if bool(enemy.get("boss")):
					boss_found = true
					break
			assert(boss_found)
			assert(get_tree().get_nodes_in_group("boss_arena_platforms").size() == 2)
		gameplay_scene.free()
		await get_tree().process_frame
	print("All six level runtime smoke tests passed.")
	get_tree().quit()
