extends SceneTree


func _init() -> void:
	var levels: Array[LevelData] = [
		load("res://levels/level_1.tres") as LevelData,
		load("res://levels/level_2.tres") as LevelData,
		load("res://levels/level_3.tres") as LevelData,
		load("res://levels/level_4.tres") as LevelData
	]
	for level in levels:
		assert(level != null)
		assert(level.route_length > 0.0)
		assert(level.terrain_profile.size() > 0)
		assert(level.hazard_positions.size() == level.hazard_count)
		assert(level.coin_caches.size() > 0)
		assert(level.set_pieces.size() > 0)
		assert(level.background_paths.size() == 6)
		assert(ResourceLoader.exists(level.platform_art_path))
		assert(level.next_level == 0 or level.next_level == level.level_order + 1)

	var boss_level := levels[2]
	assert(boss_level.boss_hp == 20)
	assert(boss_level.boss_arena_platforms.size() == 2)
	assert(levels[0].optional_objectives.size() > 0)
	assert(levels[1].optional_objectives.size() > 0)

	var archetype_paths := [
		"res://archetypes/charger.tres",
		"res://archetypes/ambusher.tres",
		"res://archetypes/armored.tres",
		"res://archetypes/lunger.tres"
	]
	for path in archetype_paths:
		var archetype := load(path) as EnemyArchetype
		assert(archetype != null)
		assert(archetype.default_hp > 0)
		assert(archetype.aggro_range > 0.0)
		assert(archetype.special_cooldown > 0.0)

	print("Level and enemy resource smoke test passed.")
	quit()
