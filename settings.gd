extends Node

const SETTINGS_PATH := "user://game_settings.cfg"
const SETTINGS_SECTION := "settings"

var volume := 0.80
var music_volume := 0.80
var sfx_volume := 0.80
var fullscreen := false
var touch_sensitivity := 1.0
var dialogue_text_speed := 1.0
var dialogue_text_scale := 1.0
var reduced_flash := false
var screen_shake_enabled := true
var difficulty := 1
var assist_mode := false
var colorblind_mode := 0
var blockout_testing_mode := false


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	var load_error := config.load(SETTINGS_PATH)
	if load_error == OK:
		volume = clampf(float(config.get_value(SETTINGS_SECTION, "volume", volume)), 0.0, 1.0)
		music_volume = clampf(
			float(config.get_value(SETTINGS_SECTION, "music_volume", music_volume)),
			0.0,
			1.0
		)
		sfx_volume = clampf(
			float(config.get_value(SETTINGS_SECTION, "sfx_volume", sfx_volume)),
			0.0,
			1.0
		)
		fullscreen = bool(config.get_value(SETTINGS_SECTION, "fullscreen", fullscreen))
		touch_sensitivity = clampf(
			float(config.get_value(SETTINGS_SECTION, "touch_sensitivity", touch_sensitivity)),
			0.75,
			1.25
		)
		dialogue_text_speed = clampf(
			float(config.get_value(SETTINGS_SECTION, "dialogue_text_speed", dialogue_text_speed)),
			0.5,
			2.0
		)
		dialogue_text_scale = clampf(
			float(config.get_value(SETTINGS_SECTION, "dialogue_text_scale", dialogue_text_scale)),
			0.8,
			1.4
		)
		reduced_flash = bool(config.get_value(SETTINGS_SECTION, "reduced_flash", reduced_flash))
		screen_shake_enabled = bool(
			config.get_value(SETTINGS_SECTION, "screen_shake_enabled", screen_shake_enabled)
		)
		difficulty = clampi(int(config.get_value(SETTINGS_SECTION, "difficulty", difficulty)), 0, 2)
		assist_mode = bool(config.get_value(SETTINGS_SECTION, "assist_mode", assist_mode))
		colorblind_mode = clampi(
			int(config.get_value(SETTINGS_SECTION, "colorblind_mode", colorblind_mode)),
			0,
			3
		)
		blockout_testing_mode = bool(
			config.get_value(SETTINGS_SECTION, "blockout_testing_mode", blockout_testing_mode)
		)
	apply_settings()


func apply_settings() -> void:
	_set_bus_volume("Master", volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)


func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_error("Audio bus is missing from default_bus_layout.tres: %s" % bus_name)
		return
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(clampf(value, 0.0, 1.0)))


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	_set_bus_volume("Master", volume)
	save_settings()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume("Music", music_volume)
	save_settings()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume("SFX", sfx_volume)
	save_settings()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply_settings()
	save_settings()


func set_touch_sensitivity(value: float) -> void:
	touch_sensitivity = clampf(value, 0.75, 1.25)
	save_settings()


func set_dialogue_text_speed(value: float) -> void:
	dialogue_text_speed = clampf(value, 0.5, 2.0)
	save_settings()


func set_dialogue_text_scale(value: float) -> void:
	dialogue_text_scale = clampf(value, 0.8, 1.4)
	save_settings()


func set_reduced_flash(enabled: bool) -> void:
	reduced_flash = enabled
	save_settings()


func set_screen_shake_enabled(enabled: bool) -> void:
	screen_shake_enabled = enabled
	save_settings()


func set_difficulty(value: int) -> void:
	difficulty = clampi(value, 0, 2)
	save_settings()


func set_assist_mode(enabled: bool) -> void:
	assist_mode = enabled
	save_settings()


func set_colorblind_mode(value: int) -> void:
	colorblind_mode = clampi(value, 0, 3)
	var overlay := get_node_or_null("/root/AccessibilityOverlay")
	if is_instance_valid(overlay):
		overlay.apply_colorblind_mode(colorblind_mode)
	save_settings()


func set_blockout_testing_mode(enabled: bool) -> void:
	blockout_testing_mode = enabled
	save_settings()


func enemy_health_multiplier() -> float:
	var multiplier := 1.0
	match difficulty:
		0:
			multiplier = 0.75
		2:
			multiplier = 1.25
	return multiplier * (0.75 if assist_mode else 1.0)


func hit_invulnerability_duration() -> float:
	return 2.2 if assist_mode else 1.25


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value(SETTINGS_SECTION, "volume", volume)
	config.set_value(SETTINGS_SECTION, "music_volume", music_volume)
	config.set_value(SETTINGS_SECTION, "sfx_volume", sfx_volume)
	config.set_value(SETTINGS_SECTION, "fullscreen", fullscreen)
	config.set_value(SETTINGS_SECTION, "touch_sensitivity", touch_sensitivity)
	config.set_value(SETTINGS_SECTION, "dialogue_text_speed", dialogue_text_speed)
	config.set_value(SETTINGS_SECTION, "dialogue_text_scale", dialogue_text_scale)
	config.set_value(SETTINGS_SECTION, "reduced_flash", reduced_flash)
	config.set_value(SETTINGS_SECTION, "screen_shake_enabled", screen_shake_enabled)
	config.set_value(SETTINGS_SECTION, "difficulty", difficulty)
	config.set_value(SETTINGS_SECTION, "assist_mode", assist_mode)
	config.set_value(SETTINGS_SECTION, "colorblind_mode", colorblind_mode)
	config.set_value(SETTINGS_SECTION, "blockout_testing_mode", blockout_testing_mode)
	var save_error := config.save(SETTINGS_PATH)
	if save_error != OK:
		push_error("Could not save game settings: %s" % error_string(save_error))
