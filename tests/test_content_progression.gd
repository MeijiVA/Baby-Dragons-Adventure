extends SceneTree


func _init() -> void:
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
	state.advance_play_time(61.5)
	state.record_coin_pickup()
	state.record_death()
	state.record_level_completion(1, 2)
	assert(int(state.last_level_results["coins"]) == 1)
	assert(int(state.last_level_results["deaths"]) == 1)
	assert(is_equal_approx(float(state.last_level_results["time_seconds"]), 61.5))
	assert(state.highest_level_unlocked == 3)
	state.free()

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
