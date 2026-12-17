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
		if level.level_id in [&"natnat", &"dion"]:
			assert(is_equal_approx(level.route_length - level.npc_x, 600.0))
		for dialogue in level.intro_story_lines + level.encounter_clear_lines + level.boss_cutscene_lines:
			assert(str(dialogue.get("speaker", "")) != "Baby Dragon")
		for hazard in level.hazards:
			assert(str(hazard.get("type", "")) in ["moving", "timed"])

	var boss_level := levels[2]
	assert(boss_level.boss_hp == 10)
	assert(boss_level.boss_arena_platforms.size() == 2)
	assert(levels[0].enemy_spawns.size() == 7)
	assert(levels[0].required == levels[0].enemy_spawns.size())
	var natnat_late_spawns := 0
	for spawn in levels[0].enemy_spawns:
		if float(spawn.get("x", 0.0)) >= levels[0].route_length * 0.5:
			natnat_late_spawns += 1
	assert(natnat_late_spawns >= 4)
	assert(not levels[1].hazard_positions.has(4421.0))
	assert(levels[4].has_boss and levels[4].boss_start_phase == 2)
	assert(is_equal_approx(levels[4].boss_break_floor_at_hp_fraction, 0.5))
	assert(levels[5].has_boss and levels[5].boss_hp == 30)
	assert(is_equal_approx(levels[5].boss_speed_scale, 1.3))
	assert(is_equal_approx(levels[5].boss_heal_chance, 0.2))
	assert(levels[5].enemy_spawns.size() == levels[5].required)
	var cavern_variants: Dictionary = {}
	for spawn in levels[5].enemy_spawns:
		cavern_variants[int(spawn.get("variant", 0))] = true
	for variant in range(1, 7):
		assert(cavern_variants.has(variant))
	var expected_bridge_waves := [
		[
			["charger", "charger", "ambusher"],
			["ambusher", "ambusher", "ambusher"]
		],
		[
			["armored", "armored"],
			["lunger", "ambusher", "ambusher"]
		],
		[
			["charger", "charger", "charger", "charger", "ambusher", "ambusher"],
			["armored", "armored", "charger", "charger"]
		],
		[
			["charger", "ambusher", "armored", "lunger"],
			["charger", "charger", "ambusher", "ambusher", "armored", "armored", "lunger", "lunger"]
		]
	]
	var expected_bridge_totals := [6, 5, 10, 12]
	for level_index in range(4):
		assert(levels[level_index].bridge_waves == expected_bridge_waves[level_index])
		var bridge_total := 0
		for wave in levels[level_index].bridge_waves:
			bridge_total += wave.size()
		assert(bridge_total == expected_bridge_totals[level_index])
	assert(levels[0].optional_objectives.size() > 0)
	assert(levels[1].optional_objectives.size() > 0)

	var archetype_paths := [
		"res://archetypes/charger.tres",
		"res://archetypes/ambusher.tres",
		"res://archetypes/armored.tres",
		"res://archetypes/lunger.tres",
		"res://archetypes/flyer.tres",
		"res://archetypes/flyer_slam.tres"
	]
	for path in archetype_paths:
		var archetype := load(path) as EnemyArchetype
		assert(archetype != null)
		assert(archetype.default_hp > 0)
		assert(archetype.aggro_range > 0.0)
		assert(archetype.special_cooldown > 0.0)
	assert((load("res://archetypes/flyer_slam.tres") as EnemyArchetype).role == "flyer_slam")
	assert((load("res://archetypes/armored.tres") as EnemyArchetype).armor_points > 0)
	assert((load("res://archetypes/lunger.tres") as EnemyArchetype).armor_points == 0)

	print("Level and enemy resource smoke test passed.")
	quit()
