extends Node

const SAVE_PATH := "user://save.cfg"
const SAVE_SECTION := "progress"

var level := 1
var hearts := 3
var milk := 50
var coins := 0
var checkpoint := 1
var checkpoint_position := 110.0
var paused := false

func reset_game() -> void:
	clear_save()
	level = 1
	hearts = 3
	milk = 50
	coins = 0
	checkpoint = 1
	checkpoint_position = 110.0
	paused = false

func refill() -> bool:
	if coins < 2 or milk >= 50:
		return false
	coins -= 2
	milk = 50
	return true

func save_progress() -> bool:
	var config := ConfigFile.new()
	config.set_value(SAVE_SECTION, "level", level)
	config.set_value(SAVE_SECTION, "checkpoint", checkpoint)
	config.set_value(SAVE_SECTION, "checkpoint_position", checkpoint_position)
	config.set_value(SAVE_SECTION, "milk", milk)
	config.set_value(SAVE_SECTION, "coins", coins)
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
	level = clampi(int(config.get_value(SAVE_SECTION, "level")), 1, 4)
	checkpoint = clampi(int(config.get_value(SAVE_SECTION, "checkpoint", level)), 1, 4)
	checkpoint_position = maxf(float(config.get_value(SAVE_SECTION, "checkpoint_position", 110.0)), 110.0)
	milk = clampi(int(config.get_value(SAVE_SECTION, "milk", 50)), 0, 50)
	coins = maxi(int(config.get_value(SAVE_SECTION, "coins", 0)), 0)
	hearts = 3
	paused = false
	return true

func has_save() -> bool:
	var config := ConfigFile.new()
	return config.load(SAVE_PATH) == OK and config.has_section_key(SAVE_SECTION, "level")

func clear_save() -> void:
	var save_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if save_error != OK and save_error != ERR_FILE_NOT_FOUND:
		push_error("Could not clear saved progress: %s" % error_string(save_error))
