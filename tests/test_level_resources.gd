extends SceneTree


func _init() -> void:
	var levels := LevelCatalog.all_levels()
	assert(levels.size() == 6)
	var level_ids: Dictionary = {}
	for level in levels:
		assert(level != null)
		assert(not level_ids.has(level.level_id))
		level_ids[level.level_id] = true
		assert(level.route_length > 0.0)
		assert(level.terrain_profile.size() > 0)
		assert(
			(level.hazards.size() if not level.hazards.is_empty() else level.hazard_positions.size())
			== level.hazard_count
		)
		assert(level.coin_caches.size() > 0)
		assert(level.set_pieces.size() > 0)
		assert(level.background_paths.size() == 6)
		assert(level.secret_collectibles.size() == 1)
		assert(ResourceLoader.exists(level.area_backdrop_path))
		assert(ResourceLoader.exists(level.ground_art_path))
		assert(ResourceLoader.exists(level.platform_art_path))
		assert(level.ground_art_row >= 0 and level.ground_art_row <= 4)
		assert(level.platform_art_row >= 0 and level.platform_art_row <= 4)
		assert(level.next_level == 0 or level.next_level == level.level_order + 1)
		for hazard in level.hazards:
			assert(str(hazard.get("type", "")) in ["moving", "timed"])

	var boss_level := levels[2]
	assert(boss_level.boss_hp == 10)
	assert(boss_level.boss_arena_platforms.size() == 2)
	assert(levels[0].optional_objectives.size() > 0)
	assert(levels[1].optional_objectives.size() > 0)

	var archetype_paths := [
		"res://archetypes/charger.tres",
		"res://archetypes/ambusher.tres",
		"res://archetypes/armored.tres",
		"res://archetypes/lunger.tres",
		"res://archetypes/flyer.tres"
	]
	for path in archetype_paths:
		var archetype := load(path) as EnemyArchetype
		assert(archetype != null)
		assert(archetype.default_hp > 0)
		assert(archetype.aggro_range > 0.0)
		assert(archetype.special_cooldown > 0.0)
	assert((load("res://archetypes/armored.tres") as EnemyArchetype).armor_points > 0)
	assert((load("res://archetypes/lunger.tres") as EnemyArchetype).armor_points == 0)

	print("Level and enemy resource smoke test passed.")
	quit()
