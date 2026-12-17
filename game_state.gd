extends Node

const SAVE_PATH := "user://save.cfg"
const SAVE_BACKUP_PATH := "user://save.cfg.bak"
const SAVE_SECTION := "progress"
const SAVE_VERSION := 5
const BOOTS_COST := 6
const WING_BOOST_COST := 10
const WALL_GRIPS_COST := 12
const FIRST_HEART_CONTAINER_COST := 10
const SECOND_HEART_CONTAINER_COST := 14
const SHOP_ITEM_UNLOCK_STAGES := {
	&"refill": 1,
	&"boots": 1,
	&"dash_boost": 1,
	&"wing_boost": 2,
	&"multi_shot": 2,
	&"heart_container": 2,
	&"wall_grips": 3,
	&"charged_melee": 3
}

var level := 1
var hearts := 3
var max_hearts := 3
var lives := 3
var milk := 50
var level_start_milk := 50
var coins := 0
var collected_coin_ids: Dictionary = {}
var defeated_enemy_ids: Dictionary = {}
var boots_purchased := false
var boots_cost := BOOTS_COST
var wing_boost_purchased := false
var wall_grips_purchased := false
# Gear: one equipment per slot, empty means nothing equipped. Strict slots --
# equipping one item in a slot stands the other down, though both stay owned.
var gear_boots := &""
var gear_body := &""
var gear_weapon := &""

## Every item that can go in each slot, in display order.
const GEAR_SLOTS := {
	&"boots": [&"boots", &"dash_boost"],
	&"body": [&"wing_boost", &"wall_grips"],
	&"weapon": [&"charged_melee", &"multi_shot"],
}
var current_area_purchases: Dictionary = {}
var purchase_area_level := 0
var tutorial_seen := false
## Tutorial sandbox: transient flags only, never written to the save file.
var tutorial_requested := false
var sandbox_active := false
var start_story_requested := false
var tutorial_completed := false
var checkpoint := 1
var checkpoint_position := 110.0
var paused := false
## Difficulty chosen for this run (0 Story, 1 Adventure, 2 Challenge). It is
## applied through GameSettings so the existing effects are reused, and saved
## with the run so Continue can restore it.
var difficulty := 1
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
var level_secret_collectibles_collected := 0
var active_stats_level := 0
var last_completed_level := 0
var pending_next_level := 0
var last_level_results: Dictionary = {}
var best_level_results: Dictionary = {}
var last_save_recovered := false

func reset_game() -> void:
	clear_save()
	level = 1
	hearts = 3
	max_hearts = 3
	lives = 3
	milk = 50
	level_start_milk = 50
	coins = 0
	collected_coin_ids.clear()
	defeated_enemy_ids.clear()
	boots_purchased = false
	boots_cost = BOOTS_COST
	wing_boost_purchased = false
	wall_grips_purchased = false
	current_area_purchases.clear()
	purchase_area_level = 1
	tutorial_seen = false
	tutorial_requested = false
	sandbox_active = false
	start_story_requested = false
	tutorial_completed = false
	checkpoint = 1
	checkpoint_position = 110.0
	paused = false
	# A fresh adventure starts on the difficulty currently in effect.
	difficulty = current_difficulty()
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
	level_secret_collectibles_collected = 0
	active_stats_level = 0
	last_completed_level = 0
	pending_next_level = 0
	last_level_results.clear()
	best_level_results.clear()
	last_save_recovered = false


## The difficulty currently in effect, read from the settings autoload. The
## autoload is found by node path so this script still compiles and loads saves
## in tests that run without autoloads, where the run keeps its own value.
func current_difficulty() -> int:
	var tree := Engine.get_main_loop() as SceneTree
	var settings := tree.root.get_node_or_null("GameSettings") if tree != null else null
	if settings == null:
		return clampi(difficulty, 0, 2)
	return clampi(int(settings.get("difficulty")), 0, 2)


func refill() -> bool:
	if coins < 2 or milk >= 50:
		return false
	coins -= 2
	milk = 50
	return true

func buy_boots() -> bool:
	if (
		not can_access_shop_item(&"boots")
		or boots_purchased
		or coins < boots_cost
	):
		return false
	coins -= boots_cost
	boots_purchased = true
	_auto_equip_if_slot_empty(&"boots")
	mark_area_purchase(&"boots")
	return true


func buy_wing_boost() -> bool:
	if (
		not can_access_shop_item(&"wing_boost")
		or wing_boost_purchased
		or coins < WING_BOOST_COST
	):
		return false
	coins -= WING_BOOST_COST
	wing_boost_purchased = true
	_auto_equip_if_slot_empty(&"wing_boost")
	mark_area_purchase(&"wing_boost")
	return true


func buy_wall_grips() -> bool:
	if (
		not can_access_shop_item(&"wall_grips")
		or wall_grips_purchased
		or coins < WALL_GRIPS_COST
	):
		return false
	coins -= WALL_GRIPS_COST
	wall_grips_purchased = true
	_auto_equip_if_slot_empty(&"wall_grips")
	mark_area_purchase(&"wall_grips")
	return true


func consume_life() -> bool:
	remove_current_area_purchases()
	if lives > 1:
		lives -= 1
		hearts = max_hearts
		restore_level_start_milk()
		return true
	lives = 0
	hearts = max_hearts
	return false


func prepare_checkpoint_retry() -> void:
	remove_current_area_purchases()
	lives = 3
	hearts = max_hearts
	restore_level_start_milk()
	level = checkpoint


func next_heart_container_cost() -> int:
	match max_hearts:
		3:
			return FIRST_HEART_CONTAINER_COST
		4:
			return SECOND_HEART_CONTAINER_COST
		_:
			return 0


func buy_heart_container() -> bool:
	var cost := next_heart_container_cost()
	if (
		not can_access_shop_item(&"heart_container")
		or cost <= 0
		or coins < cost
	):
		return false
	coins -= cost
	max_hearts += 1
	hearts = max_hearts
	mark_area_purchase(&"heart_container")
	return true


func can_access_level(level_order: int) -> bool:
	if level_order < 1 or level_order > 6:
		return false
	if level_order <= highest_level_unlocked:
		return true
	return bonus_levels_unlocked and level_order >= 5


func shop_item_unlock_stage(item_id: StringName) -> int:
	if item_id == &"heart_container" and max_hearts >= 4:
		return 3
	return int(SHOP_ITEM_UNLOCK_STAGES.get(item_id, -1))


func can_access_shop_item(item_id: StringName) -> bool:
	var unlock_stage := shop_item_unlock_stage(item_id)
	return unlock_stage > 0 and level >= unlock_stage


func collect_secret(secret_id: StringName) -> bool:
	var key := str(secret_id)
	if key.is_empty() or bool(secret_collectibles.get(key, false)):
		return false
	secret_collectibles[key] = true
	level_secret_collectibles_collected += 1
	return true


func begin_level_stats(level_order: int, force_reset: bool = false) -> void:
	level = level_order
	if purchase_area_level > 0 and purchase_area_level != level_order:
		commit_current_area_purchases()
	purchase_area_level = level_order
	if force_reset:
		_clear_collected_coins_for_level(level_order)
		defeated_enemy_ids.clear()
	if not force_reset and active_stats_level == level_order:
		return
	active_stats_level = level_order
	level_start_milk = clampi(milk, 0, 50)
	level_time_seconds = 0.0
	level_coins_collected = 0
	level_deaths = 0
	level_secret_collectibles_collected = 0


func _clear_collected_coins_for_level(level_order: int) -> void:
	var prefix := "level_%d_" % level_order
	for coin_id in collected_coin_ids.keys():
		if str(coin_id).begins_with(prefix):
			collected_coin_ids.erase(coin_id)


func restore_level_start_milk() -> void:
	milk = clampi(level_start_milk, 0, 50)


func advance_play_time(delta: float) -> void:
	if delta <= 0.0:
		return
	level_time_seconds += delta
	campaign_time_seconds += delta


func record_coin_pickup() -> void:
	level_coins_collected += 1


func has_collected_coin(coin_id: StringName) -> bool:
	return bool(collected_coin_ids.get(str(coin_id), false))


func claim_coin(coin_id: StringName) -> bool:
	var key := str(coin_id)
	if key.is_empty() or bool(collected_coin_ids.get(key, false)):
		return false
	collected_coin_ids[key] = true
	return true


func has_defeated_enemy(enemy_id: StringName) -> bool:
	return bool(defeated_enemy_ids.get(str(enemy_id), false))


func record_enemy_defeat(enemy_id: StringName) -> bool:
	var key := str(enemy_id)
	if key.is_empty() or bool(defeated_enemy_ids.get(key, false)):
		return false
	defeated_enemy_ids[key] = true
	return true


func record_death() -> void:
	deaths += 1
	level_deaths += 1


func record_level_completion(
	level_order: int,
	next_level: int,
	completes_story: bool = false,
	coin_total: int = 0,
	secret_total: int = 0
) -> void:
	last_completed_level = level_order
	pending_next_level = next_level
	var level_key := str(level_order)
	var previous: Dictionary = best_level_results.get(level_key, {})
	var completed_coins := level_coins_collected
	var completed_secrets := level_secret_collectibles_collected
	var total_coins := maxi(coin_total, completed_coins)
	var total_secrets := maxi(secret_total, completed_secrets)
	var current_rank := _calculate_collectible_rank(
		completed_coins,
		total_coins,
		completed_secrets,
		total_secrets
	)
	var best_time := level_time_seconds
	if previous.has("time_seconds"):
		best_time = minf(float(previous["time_seconds"]), best_time)
	var best_coins := maxi(int(previous.get("coins", 0)), completed_coins)
	var best_secrets := maxi(int(previous.get("secrets", 0)), completed_secrets)
	var best_coin_total := maxi(int(previous.get("coin_total", 0)), total_coins)
	var best_secret_total := maxi(int(previous.get("secret_total", 0)), total_secrets)
	var best_rank := _calculate_collectible_rank(
		best_coins,
		best_coin_total,
		best_secrets,
		best_secret_total
	)
	best_level_results[level_key] = {
		"time_seconds": best_time,
		"coins": best_coins,
		"coin_total": best_coin_total,
		"secrets": best_secrets,
		"secret_total": best_secret_total,
		"rank": best_rank
	}
	last_level_results = {
		"level": level_order,
		"time_seconds": level_time_seconds,
		"coins": completed_coins,
		"coin_total": total_coins,
		"secrets": completed_secrets,
		"secret_total": total_secrets,
		"deaths": level_deaths,
		"rank": current_rank,
		"best_time_seconds": best_time,
		"best_coins": best_coins,
		"best_secrets": best_secrets,
		"best_rank": best_rank
	}
	if next_level > 0:
		highest_level_unlocked = maxi(highest_level_unlocked, next_level)
	if completes_story:
		story_completed = true
		bonus_levels_unlocked = true
		highest_level_unlocked = maxi(highest_level_unlocked, 4)
	commit_current_area_purchases()


func _calculate_collectible_rank(
	coins_found: int,
	coins_available: int,
	secrets_found: int,
	secrets_available: int
) -> String:
	var coin_ratio := (
		float(coins_found) / float(coins_available)
		if coins_available > 0
		else 1.0
	)
	if coin_ratio >= 0.8 and secrets_found >= secrets_available:
		return "Gold"
	if coin_ratio >= 0.5 or secrets_found > 0:
		return "Silver"
	return "Bronze"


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
		or not can_access_shop_item(upgrade.id)
		or coins < upgrade.cost
	):
		return false
	coins -= upgrade.cost
	combat_upgrades[str(upgrade.id)] = true
	_auto_equip_if_slot_empty(upgrade.id)
	mark_area_purchase(StringName("combat:%s" % upgrade.id))
	return true


func mark_area_purchase(purchase_id: StringName, quantity: int = 1) -> void:
	if purchase_id == &"" or quantity <= 0:
		return
	var key := str(purchase_id)
	current_area_purchases[key] = int(current_area_purchases.get(key, 0)) + quantity


func commit_current_area_purchases() -> void:
	current_area_purchases.clear()


func remove_current_area_purchases() -> void:
	for key_variant in current_area_purchases.keys():
		var key := str(key_variant)
		var quantity := int(current_area_purchases[key_variant])
		match key:
			"boots":
				boots_purchased = false
				boots_cost = BOOTS_COST
				_clear_equipped_item(&"boots")
			"wing_boost":
				wing_boost_purchased = false
				_clear_equipped_item(&"wing_boost")
			"wall_grips":
				wall_grips_purchased = false
				_clear_equipped_item(&"wall_grips")
			"heart_container":
				max_hearts = maxi(3, max_hearts - quantity)
			_:
				if key.begins_with("combat:"):
					var upgrade_id := StringName(key.trim_prefix("combat:"))
					combat_upgrades.erase(String(upgrade_id))
					_clear_equipped_item(upgrade_id)
	current_area_purchases.clear()
	hearts = mini(hearts, max_hearts)


func save_progress(
	save_path: String = SAVE_PATH,
	backup_path: String = SAVE_BACKUP_PATH
) -> bool:
	# The tutorial runs on a sandboxed copy of the state; it must never write.
	if sandbox_active:
		return false
	var config := ConfigFile.new()
	config.set_value(SAVE_SECTION, "save_version", SAVE_VERSION)
	config.set_value(SAVE_SECTION, "difficulty", difficulty)
	config.set_value(SAVE_SECTION, "level", level)
	config.set_value(SAVE_SECTION, "checkpoint", checkpoint)
	config.set_value(SAVE_SECTION, "checkpoint_position", checkpoint_position)
	config.set_value(SAVE_SECTION, "hearts", hearts)
	config.set_value(SAVE_SECTION, "max_hearts", max_hearts)
	config.set_value(SAVE_SECTION, "milk", milk)
	config.set_value(SAVE_SECTION, "level_start_milk", level_start_milk)
	config.set_value(SAVE_SECTION, "coins", coins)
	config.set_value(SAVE_SECTION, "collected_coin_ids", collected_coin_ids)
	config.set_value(SAVE_SECTION, "defeated_enemy_ids", defeated_enemy_ids)
	config.set_value(SAVE_SECTION, "boots_purchased", boots_purchased)
	config.set_value(SAVE_SECTION, "boots_cost", boots_cost)
	config.set_value(SAVE_SECTION, "wing_boost_purchased", wing_boost_purchased)
	config.set_value(SAVE_SECTION, "wall_grips_purchased", wall_grips_purchased)
	config.set_value(SAVE_SECTION, "gear_boots", String(gear_boots))
	config.set_value(SAVE_SECTION, "gear_body", String(gear_body))
	config.set_value(SAVE_SECTION, "gear_weapon", String(gear_weapon))
	config.set_value(SAVE_SECTION, "current_area_purchases", current_area_purchases)
	config.set_value(SAVE_SECTION, "purchase_area_level", purchase_area_level)
	config.set_value(SAVE_SECTION, "lives", lives)
	config.set_value(SAVE_SECTION, "tutorial_seen", tutorial_seen)
	config.set_value(SAVE_SECTION, "tutorial_completed", tutorial_completed)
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
	config.set_value(
		SAVE_SECTION,
		"level_secret_collectibles_collected",
		level_secret_collectibles_collected
	)
	config.set_value(SAVE_SECTION, "active_stats_level", active_stats_level)
	config.set_value(SAVE_SECTION, "last_completed_level", last_completed_level)
	config.set_value(SAVE_SECTION, "pending_next_level", pending_next_level)
	config.set_value(SAVE_SECTION, "last_level_results", last_level_results)
	config.set_value(SAVE_SECTION, "best_level_results", best_level_results)
	var backup_error := _backup_valid_save(save_path, backup_path)
	if backup_error != OK:
		push_error("Could not back up saved progress: %s" % error_string(backup_error))
		return false
	var save_error := config.save(save_path)
	if save_error != OK:
		push_error("Could not save progress: %s" % error_string(save_error))
		return false
	return true

func load_progress() -> bool:
	return _load_progress_from_paths(SAVE_PATH, SAVE_BACKUP_PATH)


func _load_progress_from_paths(
	primary_path: String,
	backup_path: String,
	notify_recovery: bool = true
) -> bool:
	var config := _read_progress_config(primary_path)
	last_save_recovered = false
	if config == null:
		config = _read_progress_config(backup_path)
		if config == null:
			return false
		last_save_recovered = true
		if notify_recovery:
			push_warning("The main save could not be loaded; restored the previous valid save backup.")
	if config == null:
		return false
	level = clampi(int(config.get_value(SAVE_SECTION, "level")), 1, 6)
	# Saves written before the key existed keep the difficulty already in effect.
	difficulty = clampi(
		int(config.get_value(SAVE_SECTION, "difficulty", current_difficulty())),
		0,
		2
	)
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
	collected_coin_ids = config.get_value(
		SAVE_SECTION,
		"collected_coin_ids",
		{}
	) as Dictionary
	defeated_enemy_ids = config.get_value(
		SAVE_SECTION,
		"defeated_enemy_ids",
		{}
	) as Dictionary
	boots_purchased = bool(config.get_value(SAVE_SECTION, "boots_purchased", false))
	gear_boots = StringName(String(config.get_value(SAVE_SECTION, "gear_boots", "")))
	gear_body = StringName(String(config.get_value(SAVE_SECTION, "gear_body", "")))
	gear_weapon = StringName(String(config.get_value(SAVE_SECTION, "gear_weapon", "")))
	_migrate_gear_slots()
	boots_cost = BOOTS_COST
	wing_boost_purchased = bool(config.get_value(SAVE_SECTION, "wing_boost_purchased", false))
	wall_grips_purchased = bool(config.get_value(SAVE_SECTION, "wall_grips_purchased", false))
	current_area_purchases = config.get_value(
		SAVE_SECTION,
		"current_area_purchases",
		{}
	) as Dictionary
	lives = clampi(int(config.get_value(SAVE_SECTION, "lives", 3)), 0, 3)
	tutorial_seen = bool(config.get_value(SAVE_SECTION, "tutorial_seen", false))
	tutorial_completed = bool(config.get_value(SAVE_SECTION, "tutorial_completed", false))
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
	level_secret_collectibles_collected = maxi(
		int(config.get_value(SAVE_SECTION, "level_secret_collectibles_collected", 0)),
		0
	)
	active_stats_level = clampi(int(config.get_value(SAVE_SECTION, "active_stats_level", 0)), 0, 6)
	purchase_area_level = clampi(
		int(config.get_value(SAVE_SECTION, "purchase_area_level", active_stats_level)),
		0,
		6
	)
	if purchase_area_level == 0:
		purchase_area_level = level
	last_completed_level = clampi(int(config.get_value(SAVE_SECTION, "last_completed_level", 0)), 0, 6)
	pending_next_level = clampi(int(config.get_value(SAVE_SECTION, "pending_next_level", 0)), 0, 6)
	last_level_results = config.get_value(SAVE_SECTION, "last_level_results", {}) as Dictionary
	best_level_results = config.get_value(SAVE_SECTION, "best_level_results", {}) as Dictionary
	paused = false
	return true


func _read_progress_config(path: String) -> ConfigFile:
	var config := ConfigFile.new()
	if config.load(path) != OK or not config.has_section_key(SAVE_SECTION, "level"):
		return null
	var saved_version := int(config.get_value(SAVE_SECTION, "save_version", 1))
	if saved_version > SAVE_VERSION:
		return null
	return config


func _backup_valid_save(
	primary_path: String = SAVE_PATH,
	backup_path: String = SAVE_BACKUP_PATH
) -> Error:
	if not FileAccess.file_exists(primary_path) or _read_progress_config(primary_path) == null:
		return OK
	var backup_absolute_path := ProjectSettings.globalize_path(backup_path)
	if FileAccess.file_exists(backup_path):
		var remove_error := DirAccess.remove_absolute(backup_absolute_path)
		if remove_error != OK:
			return remove_error
	return DirAccess.copy_absolute(
		ProjectSettings.globalize_path(primary_path),
		backup_absolute_path
	)


func has_save() -> bool:
	return (
		_read_progress_config(SAVE_PATH) != null
		or _read_progress_config(SAVE_BACKUP_PATH) != null
	)

func clear_save() -> void:
	for save_path in [SAVE_PATH, SAVE_BACKUP_PATH]:
		var save_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		if save_error != OK and save_error != ERR_FILE_NOT_FOUND:
			push_error("Could not clear saved progress: %s" % error_string(save_error))


## The equipped item for a slot, or an empty name when nothing is equipped.
func equipped_in(slot: StringName) -> StringName:
	match slot:
		&"boots":
			return gear_boots
		&"body":
			return gear_body
		&"weapon":
			return gear_weapon
	return &""


## Strict slots: equipping an item stands the slot's other item down. Ownership
## is never touched, so the shop stays honest and swapping back is free.
func equip(slot: StringName, item_id: StringName) -> bool:
	if not GEAR_SLOTS.has(slot):
		return false
	if item_id != &"" and not (GEAR_SLOTS[slot] as Array).has(item_id):
		return false
	if item_id != &"" and not owns_gear_item(item_id):
		return false
	match slot:
		&"boots":
			gear_boots = item_id
		&"body":
			gear_body = item_id
		&"weapon":
			gear_weapon = item_id
	return true


## Newly purchased augments activate immediately when their slot is empty.
## Buying an alternative never silently replaces the player's current choice.
func _auto_equip_if_slot_empty(item_id: StringName) -> void:
	for slot_variant in GEAR_SLOTS:
		var slot := StringName(slot_variant)
		if (GEAR_SLOTS[slot] as Array).has(item_id) and equipped_in(slot) == &"":
			equip(slot, item_id)
			return


func _clear_equipped_item(item_id: StringName) -> void:
	for slot_variant in GEAR_SLOTS:
		var slot := StringName(slot_variant)
		if (GEAR_SLOTS[slot] as Array).has(item_id) and equipped_in(slot) == item_id:
			equip(slot, &"")


func is_equipped(item_id: StringName) -> bool:
	return (
		gear_boots == item_id or gear_body == item_id or gear_weapon == item_id
	)


## Whether the save owns an item. The three booleans are the older purchases;
## the rest are recorded in the purchase list beside them.
func owns_gear_item(item_id: StringName) -> bool:
	match item_id:
		&"boots":
			return boots_purchased
		&"wing_boost":
			return wing_boost_purchased
		&"wall_grips":
			return wall_grips_purchased
		&"":
			return true
	return bool(combat_upgrades.get(str(item_id), false))


## Old saves predate the slots. Fill an empty slot from what is already owned so
## nobody has to re-buy movement they had before Gear existed.
func _migrate_gear_slots() -> void:
	for slot in [&"boots", &"body", &"weapon"]:
		var current_item := equipped_in(slot)
		if current_item != &"" and not owns_gear_item(current_item):
			equip(slot, &"")
			current_item = &""
		if current_item != &"":
			continue
		for item_id in GEAR_SLOTS[slot]:
			if owns_gear_item(item_id):
				equip(slot, item_id)
				break


## Abilities are live only while owned AND equipped. Slots auto-fill on load,
## so an owned item stays active until the player deliberately swaps it out.
func boots_active() -> bool:
	return double_jump_active()


func double_jump_active() -> bool:
	return boots_purchased and is_equipped(&"boots")

func dash_active() -> bool:
	return has_combat_upgrade(&"dash_boost") and is_equipped(&"dash_boost")

func wings_active() -> bool:
	return wing_boost_purchased and is_equipped(&"wing_boost")

func wall_grips_active() -> bool:
	return wall_grips_purchased and is_equipped(&"wall_grips")

func claw_charge_active() -> bool:
	return has_combat_upgrade(&"charged_melee") and is_equipped(&"charged_melee")

func multi_shot_active() -> bool:
	return has_combat_upgrade(&"multi_shot") and is_equipped(&"multi_shot")
