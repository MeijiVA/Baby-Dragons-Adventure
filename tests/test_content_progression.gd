extends SceneTree


func _init() -> void:
	assert(AudioServer.get_bus_index("Master") == 0)
	assert(AudioServer.get_bus_index("Music") >= 0)
	assert(AudioServer.get_bus_index("SFX") >= 0)
	var game_state_script := load("res://game_state.gd") as Script
	var state = game_state_script.new()
	assert(not state.wing_boost_purchased)
	assert(not state.wall_grips_purchased)
	assert(state.can_access_level(1))
	assert(not state.can_access_level(2))
	state.highest_level_unlocked = 3
	assert(state.can_access_level(3))
	assert(not state.can_access_level(4))
	state.bonus_levels_unlocked = true
	assert(state.can_access_level(5))
	assert(state.can_access_level(6))
	assert(not state.can_access_level(7))

	state.coins = 12
	assert(state.buy_heart_container())
	assert(state.max_hearts == 4)
	assert(state.hearts == 4)
	assert(state.coins == 0)
	assert(not state.buy_heart_container())
	state.coins = 12
	assert(state.buy_heart_container())
	assert(state.max_hearts == 5)
	assert(not state.buy_heart_container())

	state.coins = 10
	assert(state.buy_wing_boost())
	assert(state.wing_boost_purchased)
	assert(state.coins == 0)
	assert(not state.buy_wing_boost())
	state.coins = 12
	assert(state.buy_wall_grips())
	assert(state.wall_grips_purchased)
	assert(state.coins == 0)
	assert(not state.buy_wall_grips())

	var retention_state = game_state_script.new()
	retention_state.coins = 100
	retention_state.begin_level_stats(1)
	assert(retention_state.buy_boots())
	assert(retention_state.buy_heart_container())
	var charged_melee := load("res://combat_upgrades/charged_melee.tres") as CombatUpgrade
	assert(retention_state.buy_combat_upgrade(charged_melee))
	retention_state.begin_level_stats(2)
	assert(retention_state.current_area_purchases.is_empty())
	assert(retention_state.boots_purchased)
	assert(retention_state.max_hearts == 4)
	assert(retention_state.has_combat_upgrade(&"charged_melee"))
	retention_state.coins = 100
	assert(retention_state.buy_wing_boost())
	assert(retention_state.buy_wall_grips())
	assert(retention_state.buy_heart_container())
	assert(retention_state.max_hearts == 5)
	assert(retention_state.consume_life())
	assert(retention_state.lives == 2)
	assert(retention_state.boots_purchased)
	assert(not retention_state.wing_boost_purchased)
	assert(not retention_state.wall_grips_purchased)
	assert(retention_state.max_hearts == 4)
	assert(retention_state.has_combat_upgrade(&"charged_melee"))
	retention_state.free()

	var retry_state = game_state_script.new()
	retry_state.level = 4
	retry_state.checkpoint = 4
	retry_state.checkpoint_position = 4820.0
	retry_state.lives = 0
	retry_state.max_hearts = 4
	retry_state.hearts = 1
	retry_state.milk = 3
	retry_state.level_start_milk = 29
	retry_state.coins = 37
	retry_state.boots_purchased = true
	retry_state.wing_boost_purchased = true
	retry_state.current_area_purchases = {"wing_boost": 1}
	assert(retry_state.claim_coin(&"level_4_route_coin_2"))
	assert(not retry_state.claim_coin(&"level_4_route_coin_2"))
	retry_state.prepare_checkpoint_retry()
	assert(retry_state.lives == 3)
	assert(retry_state.hearts == 4)
	assert(retry_state.milk == 29)
	assert(retry_state.level == 4)
	assert(retry_state.checkpoint_position == 4820.0)
	assert(retry_state.coins == 37)
	assert(retry_state.boots_purchased)
	assert(not retry_state.wing_boost_purchased)
	assert(retry_state.current_area_purchases.is_empty())
	assert(retry_state.has_collected_coin(&"level_4_route_coin_2"))
	retry_state.begin_level_stats(4, true)
	assert(not retry_state.has_collected_coin(&"level_4_route_coin_2"))
	retry_state.free()

	state.milk = 28
	state.begin_level_stats(2, true)
	assert(state.level_start_milk == 28)
	state.milk = 7
	state.begin_level_stats(2)
	assert(state.level_start_milk == 28)
	state.restore_level_start_milk()
	assert(state.milk == 28)
	state.lives = 3
	state.milk = 4
	assert(state.consume_life())
	assert(state.milk == 28)

	assert(state.collect_secret(&"test_scale"))
	assert(not state.collect_secret(&"test_scale"))
	state.begin_level_stats(1, true)
	assert(state.collect_secret(&"level_1_scale"))
	state.advance_play_time(61.5)
	state.record_coin_pickup()
	state.record_death()
	state.record_level_completion(1, 2, false, 4, 1)
	assert(int(state.last_level_results["coins"]) == 1)
	assert(int(state.last_level_results["deaths"]) == 1)
	assert(is_equal_approx(float(state.last_level_results["time_seconds"]), 61.5))
	assert(str(state.last_level_results["rank"]) == "Silver")
	assert(int(state.best_level_results["1"]["coins"]) == 1)
	assert(int(state.best_level_results["1"]["secrets"]) == 1)
	assert(state.highest_level_unlocked == 3)
	state.begin_level_stats(1, true)
	state.level_time_seconds = 55.0
	state.level_coins_collected = 4
	state.record_level_completion(1, 2, false, 4, 1)
	assert(is_equal_approx(float(state.best_level_results["1"]["time_seconds"]), 55.0))
	assert(str(state.best_level_results["1"]["rank"]) == "Gold")
	state.free()

	var backup_state = game_state_script.new()
	var primary_path := "user://bda_recovery_primary.cfg"
	var backup_path := "user://bda_recovery_backup.cfg"
	var previous_save := ConfigFile.new()
	previous_save.set_value("progress", "level", 3)
	assert(previous_save.save(primary_path) == OK)
	assert(backup_state._backup_valid_save(primary_path, backup_path) == OK)
	var incomplete_save := ConfigFile.new()
	incomplete_save.set_value("unrelated", "value", 1)
	assert(incomplete_save.save(primary_path) == OK)
	assert(backup_state._load_progress_from_paths(primary_path, backup_path, false))
	assert(backup_state.last_save_recovered)
	assert(backup_state.level == 3)
	assert(backup_state.best_level_results.is_empty())
	assert(backup_state.collected_coin_ids.is_empty())
	backup_state.best_level_results["3"] = {
		"time_seconds": 45.0,
		"coins": 5,
		"coin_total": 5,
		"secrets": 1,
		"secret_total": 1,
		"rank": "Gold"
	}
	backup_state.current_area_purchases = {"wall_grips": 1}
	backup_state.purchase_area_level = 3
	backup_state.collected_coin_ids = {"level_3_route_coin_4": true}
	assert(backup_state.save_progress(primary_path, backup_path))
	backup_state.free()
	var loaded_state = game_state_script.new()
	assert(loaded_state._load_progress_from_paths(primary_path, backup_path, false))
	assert(not loaded_state.last_save_recovered)
	assert(str(loaded_state.best_level_results["3"]["rank"]) == "Gold")
	assert(loaded_state.current_area_purchases == {"wall_grips": 1})
	assert(loaded_state.purchase_area_level == 3)
	assert(loaded_state.has_collected_coin(&"level_3_route_coin_4"))
	loaded_state.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(primary_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))

	var settings_script := load("res://settings.gd") as Script
	var settings = settings_script.new()
	settings.difficulty = 0
	assert(is_equal_approx(settings.enemy_health_multiplier(), 0.75))
	settings.difficulty = 2
	assert(is_equal_approx(settings.enemy_health_multiplier(), 1.25))
	settings.assist_mode = true
	assert(is_equal_approx(settings.enemy_health_multiplier(), 0.9375))
	assert(is_equal_approx(settings.hit_invulnerability_duration(), 2.2))
	settings.free()

	print("Content progression checks passed.")
	quit()
