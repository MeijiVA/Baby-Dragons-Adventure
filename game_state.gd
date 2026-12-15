extends Node

const SAVE_PATH := "user://save.cfg"
const SAVE_SECTION := "progress"
const WING_BOOST_COST := 10
const WALL_GRIPS_COST := 12

var level := 1
var hearts := 3
var max_hearts := 3
var lives := 3
var milk := 50
var level_start_milk := 50
var coins := 0
var boots_purchased := false
var boots_cost := 8
var wing_boost_purchased := false
var wall_grips_purchased := false
var tutorial_seen := false
var checkpoint := 1
var checkpoint_position := 110.0
var paused := false
var story_flags: Dictionary = {}
var quest_state: Dictionary = {}
var objective_progress: Dictionary = {}
var combat_upgrades: Dictionary = {}
var highest_level_unlocked := 1
var bonus_levels_unlocked := false
var story_completed := false
var secret_collectibles: Dictionary = {}
var deaths := 0
var campaign_time_seconds := 0.0
var level_time_seconds := 0.0
var level_coins_collected := 0
var level_deaths := 0
var active_stats_level := 0
var last_completed_level := 0
var pending_next_level := 0
var last_level_results: Dictionary = {}

func reset_game() -> void:
	clear_save()
	level = 1
	hearts = 3
	max_hearts = 3
	lives = 3
	milk = 50
	level_start_milk = 50
	coins = 0
	boots_purchased = false
	boots_cost = 8
	wing_boost_purchased = false
	wall_grips_purchased = false
	tutorial_seen = false
	checkpoint = 1
	checkpoint_position = 110.0
	paused = false
	story_flags.clear()
	quest_state.clear()
	objective_progress.clear()
	combat_upgrades.clear()
	highest_level_unlocked = 1
	bonus_levels_unlocked = false
	story_completed = false
	secret_collectibles.clear()
	deaths = 0
	campaign_time_seconds = 0.0
	level_time_seconds = 0.0
	level_coins_collected = 0
	level_deaths = 0
	active_stats_level = 0
	last_completed_level = 0
	pending_next_level = 0
	last_level_results.clear()

func refill() -> bool:
	if coins < 2 or milk >= 50:
		return false
	coins -= 2
	milk = 50
	return true

func buy_boots() -> bool:
	if boots_purchased or coins < boots_cost:
		return false
	coins -= boots_cost
	boots_purchased = true
	return true


func buy_wing_boost() -> bool:
	if wing_boost_purchased or coins < WING_BOOST_COST:
		return false
	coins -= WING_BOOST_COST
	wing_boost_purchased = true
	return true


func buy_wall_grips() -> bool:
	if wall_grips_purchased or coins < WALL_GRIPS_COST:
		return false
	coins -= WALL_GRIPS_COST
	wall_grips_purchased = true
	return true


func consume_life() -> bool:
	if lives > 1:
		lives -= 1
		hearts = max_hearts
		restore_level_start_milk()
		return true
	lives = 0
	hearts = max_hearts
	boots_purchased = false
	boots_cost = 4
	wing_boost_purchased = false
	wall_grips_purchased = false
	return false


func buy_heart_container(cost: int = 12) -> bool:
	if max_hearts >= 5 or coins < cost:
		return false
	coins -= cost
	max_hearts += 1
	hearts = max_hearts
	return true


func can_access_level(level_order: int) -> bool:
	if level_order < 1 or level_order > 6:
		return false
	if level_order <= highest_level_unlocked:
		return true
	return bonus_levels_unlocked and level_order >= 5


func collect_secret(secret_id: StringName) -> bool:
	var key := str(secret_id)
	if key.is_empty() or bool(secret_collectibles.get(key, false)):
		return false
	secret_collectibles[key] = true
	return true


func begin_level_stats(level_order: int, force_reset: bool = false) -> void:
	if not force_reset and active_stats_level == level_order:
		return
	active_stats_level = level_order
	level_start_milk = clampi(milk, 0, 50)
	level_time_seconds = 0.0
	level_coins_collected = 0
	level_deaths = 0


func restore_level_start_milk() -> void:
	milk = clampi(level_start_milk, 0, 50)


func advance_play_time(delta: float) -> void:
	if delta <= 0.0:
		return
	level_time_seconds += delta
	campaign_time_seconds += delta


func record_coin_pickup() -> void:
	level_coins_collected += 1


func record_death() -> void:
	deaths += 1
	level_deaths += 1


func record_level_completion(
	level_order: int,
	next_level: int,
	completes_story: bool = false
) -> void:
	last_completed_level = level_order
	pending_next_level = next_level
	last_level_results = {
		"level": level_order,
		"time_seconds": level_time_seconds,
		"coins": level_coins_collected,
		"deaths": level_deaths
	}
	if next_level > 0:
		highest_level_unlocked = maxi(highest_level_unlocked, next_level)
	if completes_story:
		story_completed = true
		bonus_levels_unlocked = true
		highest_level_unlocked = maxi(highest_level_unlocked, 4)


func set_story_flag(flag: StringName) -> void:
	story_flags[str(flag)] = true


func has_story_flag(flag: StringName) -> bool:
	return bool(story_flags.get(str(flag), false))


func complete_quest(quest_id: StringName) -> void:
	quest_state[str(quest_id)] = true


func is_quest_complete(quest_id: StringName) -> bool:
	return bool(quest_state.get(str(quest_id), false))

func get_objective_progress(objective_id: StringName) -> int:
	return int(objective_progress.get(str(objective_id), 0))

func set_objective_progress(objective_id: StringName, progress: int) -> void:
	objective_progress[str(objective_id)] = maxi(progress, 0)


func has_combat_upgrade(upgrade_id: StringName) -> bool:
	return bool(combat_upgrades.get(str(upgrade_id), false))


func buy_combat_upgrade(upgrade: CombatUpgrade) -> bool:
	if (
		upgrade == null
		or upgrade.id == &""
		or has_combat_upgrade(upgrade.id)
		or coins < upgrade.cost
	):
		return false
	coins -= upgrade.cost
	combat_upgrades[str(upgrade.id)] = true
	return true

func save_progress() -> bool:
	var config := ConfigFile.new()
	config.set_value(SAVE_SECTION, "level", level)
	config.set_value(SAVE_SECTION, "checkpoint", checkpoint)
	config.set_value(SAVE_SECTION, "checkpoint_position", checkpoint_position)
	config.set_value(SAVE_SECTION, "hearts", hearts)
	config.set_value(SAVE_SECTION, "max_hearts", max_hearts)
	config.set_value(SAVE_SECTION, "milk", milk)
	config.set_value(SAVE_SECTION, "level_start_milk", level_start_milk)
	config.set_value(SAVE_SECTION, "coins", coins)
	config.set_value(SAVE_SECTION, "boots_purchased", boots_purchased)
	config.set_value(SAVE_SECTION, "boots_cost", boots_cost)
	config.set_value(SAVE_SECTION, "wing_boost_purchased", wing_boost_purchased)
	config.set_value(SAVE_SECTION, "wall_grips_purchased", wall_grips_purchased)
	config.set_value(SAVE_SECTION, "lives", lives)
	config.set_value(SAVE_SECTION, "tutorial_seen", tutorial_seen)
	config.set_value(SAVE_SECTION, "story_flags", story_flags)
	config.set_value(SAVE_SECTION, "quest_state", quest_state)
	config.set_value(SAVE_SECTION, "objective_progress", objective_progress)
	config.set_value(SAVE_SECTION, "combat_upgrades", combat_upgrades)
	config.set_value(SAVE_SECTION, "highest_level_unlocked", highest_level_unlocked)
	config.set_value(SAVE_SECTION, "bonus_levels_unlocked", bonus_levels_unlocked)
	config.set_value(SAVE_SECTION, "story_completed", story_completed)
	config.set_value(SAVE_SECTION, "secret_collectibles", secret_collectibles)
	config.set_value(SAVE_SECTION, "deaths", deaths)
	config.set_value(SAVE_SECTION, "campaign_time_seconds", campaign_time_seconds)
	config.set_value(SAVE_SECTION, "level_time_seconds", level_time_seconds)
	config.set_value(SAVE_SECTION, "level_coins_collected", level_coins_collected)
	config.set_value(SAVE_SECTION, "level_deaths", level_deaths)
	config.set_value(SAVE_SECTION, "active_stats_level", active_stats_level)
	config.set_value(SAVE_SECTION, "last_completed_level", last_completed_level)
	config.set_value(SAVE_SECTION, "pending_next_level", pending_next_level)
	config.set_value(SAVE_SECTION, "last_level_results", last_level_results)
	var save_error := config.save(SAVE_PATH)
	if save_error != OK:
		push_error("Could not save progress: %s" % error_string(save_error))
		return false
	return true

func load_progress() -> bool:
	var config := ConfigFile.new()
	var load_error := config.load(SAVE_PATH)
	if load_error != OK:
		return false
	if not config.has_section_key(SAVE_SECTION, "level"):
		return false
	level = clampi(int(config.get_value(SAVE_SECTION, "level")), 1, 6)
	checkpoint = clampi(int(config.get_value(SAVE_SECTION, "checkpoint", level)), 1, 6)
	checkpoint_position = maxf(float(config.get_value(SAVE_SECTION, "checkpoint_position", 110.0)), 110.0)
	max_hearts = clampi(int(config.get_value(SAVE_SECTION, "max_hearts", 3)), 3, 5)
	hearts = clampi(int(config.get_value(SAVE_SECTION, "hearts", max_hearts)), 0, max_hearts)
	milk = clampi(int(config.get_value(SAVE_SECTION, "milk", 50)), 0, 50)
	level_start_milk = clampi(
		int(config.get_value(SAVE_SECTION, "level_start_milk", milk)),
		0,
		50
	)
	coins = maxi(int(config.get_value(SAVE_SECTION, "coins", 0)), 0)
	boots_purchased = bool(config.get_value(SAVE_SECTION, "boots_purchased", false))
	boots_cost = clampi(int(config.get_value(SAVE_SECTION, "boots_cost", 8)), 4, 8)
	wing_boost_purchased = bool(config.get_value(SAVE_SECTION, "wing_boost_purchased", false))
	wall_grips_purchased = bool(config.get_value(SAVE_SECTION, "wall_grips_purchased", false))
	lives = clampi(int(config.get_value(SAVE_SECTION, "lives", 3)), 0, 3)
	tutorial_seen = bool(config.get_value(SAVE_SECTION, "tutorial_seen", false))
	story_flags = config.get_value(SAVE_SECTION, "story_flags", {}) as Dictionary
	quest_state = config.get_value(SAVE_SECTION, "quest_state", {}) as Dictionary
	objective_progress = config.get_value(SAVE_SECTION, "objective_progress", {}) as Dictionary
	combat_upgrades = config.get_value(SAVE_SECTION, "combat_upgrades", {}) as Dictionary
	highest_level_unlocked = clampi(
		int(config.get_value(SAVE_SECTION, "highest_level_unlocked", maxi(level, 1))),
		1,
		6
	)
	bonus_levels_unlocked = bool(config.get_value(SAVE_SECTION, "bonus_levels_unlocked", false))
	story_completed = bool(config.get_value(SAVE_SECTION, "story_completed", false))
	if story_completed:
		bonus_levels_unlocked = true
	highest_level_unlocked = maxi(highest_level_unlocked, mini(level, 4))
	secret_collectibles = config.get_value(SAVE_SECTION, "secret_collectibles", {}) as Dictionary
	deaths = maxi(int(config.get_value(SAVE_SECTION, "deaths", 0)), 0)
	campaign_time_seconds = maxf(float(config.get_value(SAVE_SECTION, "campaign_time_seconds", 0.0)), 0.0)
	level_time_seconds = maxf(float(config.get_value(SAVE_SECTION, "level_time_seconds", 0.0)), 0.0)
	level_coins_collected = maxi(int(config.get_value(SAVE_SECTION, "level_coins_collected", 0)), 0)
	level_deaths = maxi(int(config.get_value(SAVE_SECTION, "level_deaths", 0)), 0)
	active_stats_level = clampi(int(config.get_value(SAVE_SECTION, "active_stats_level", 0)), 0, 6)
	last_completed_level = clampi(int(config.get_value(SAVE_SECTION, "last_completed_level", 0)), 0, 6)
	pending_next_level = clampi(int(config.get_value(SAVE_SECTION, "pending_next_level", 0)), 0, 6)
	last_level_results = config.get_value(SAVE_SECTION, "last_level_results", {}) as Dictionary
	paused = false
	return true

func has_save() -> bool:
	var config := ConfigFile.new()
	return config.load(SAVE_PATH) == OK and config.has_section_key(SAVE_SECTION, "level")

func clear_save() -> void:
	var save_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if save_error != OK and save_error != ERR_FILE_NOT_FOUND:
		push_error("Could not clear saved progress: %s" % error_string(save_error))
