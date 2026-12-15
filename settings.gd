extends Node

const SETTINGS_PATH := "user://game_settings.cfg"
const SETTINGS_SECTION := "settings"

var volume := 0.80
var fullscreen := false
var touch_sensitivity := 1.0
var reduced_flash := false
var screen_shake_enabled := true
var difficulty := 1
var assist_mode := false
var colorblind_mode := 0


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	var load_error := config.load(SETTINGS_PATH)
	if load_error == OK:
		volume = clampf(float(config.get_value(SETTINGS_SECTION, "volume", volume)), 0.0, 1.0)
		fullscreen = bool(config.get_value(SETTINGS_SECTION, "fullscreen", fullscreen))
		touch_sensitivity = clampf(
			float(config.get_value(SETTINGS_SECTION, "touch_sensitivity", touch_sensitivity)),
			0.75,
			1.25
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
	apply_settings()


func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(volume))
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(volume))
	save_settings()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	apply_settings()
	save_settings()


func set_touch_sensitivity(value: float) -> void:
	touch_sensitivity = clampf(value, 0.75, 1.25)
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
	config.set_value(SETTINGS_SECTION, "fullscreen", fullscreen)
	config.set_value(SETTINGS_SECTION, "touch_sensitivity", touch_sensitivity)
	config.set_value(SETTINGS_SECTION, "reduced_flash", reduced_flash)
	config.set_value(SETTINGS_SECTION, "screen_shake_enabled", screen_shake_enabled)
	config.set_value(SETTINGS_SECTION, "difficulty", difficulty)
	config.set_value(SETTINGS_SECTION, "assist_mode", assist_mode)
	config.set_value(SETTINGS_SECTION, "colorblind_mode", colorblind_mode)
	var save_error := config.save(SETTINGS_PATH)
	if save_error != OK:
		push_error("Could not save game settings: %s" % error_string(save_error))
