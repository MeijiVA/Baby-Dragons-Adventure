extends Node

const SETTINGS_PATH := "user://game_settings.cfg"
const SETTINGS_SECTION := "settings"

var volume := 0.80
var fullscreen := false
var touch_sensitivity := 1.0
var reduced_flash := false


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


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value(SETTINGS_SECTION, "volume", volume)
	config.set_value(SETTINGS_SECTION, "fullscreen", fullscreen)
	config.set_value(SETTINGS_SECTION, "touch_sensitivity", touch_sensitivity)
	config.set_value(SETTINGS_SECTION, "reduced_flash", reduced_flash)
	var save_error := config.save(SETTINGS_PATH)
	if save_error != OK:
		push_error("Could not save game settings: %s" % error_string(save_error))
