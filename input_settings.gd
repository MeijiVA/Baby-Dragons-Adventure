extends Node

const SETTINGS_PATH := "user://input_settings.cfg"
const BINDINGS_SECTION := "bindings"
const LAYOUT_SECTION := "layout"
const CONTROL_LAYOUT_VERSION := 3
const DEFAULT_BINDINGS := {
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"jump": KEY_UP,
	"shoot": KEY_X,
	"dash": KEY_C,
	"run": KEY_SHIFT,
	"melee": KEY_Z,
	"interact": KEY_E,
	"pause": KEY_ESCAPE
}

var _bindings: Dictionary = {}
var _config := ConfigFile.new()

func _ready() -> void:
	_bindings = DEFAULT_BINDINGS.duplicate()
	var load_error := _config.load(SETTINGS_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Could not load key bindings: %s" % error_string(load_error))
		_apply_default_bindings()
		return
	if int(_config.get_value(LAYOUT_SECTION, "version", 0)) != CONTROL_LAYOUT_VERSION:
		reset_bindings()
		return
	for action in DEFAULT_BINDINGS:
		if _config.has_section_key(BINDINGS_SECTION, action):
			_bindings[action] = int(_config.get_value(BINDINGS_SECTION, action))
	if not _bindings_are_valid(_bindings):
		push_warning("Saved key bindings were invalid or duplicated; using defaults.")
		reset_bindings()
		return
	for action in DEFAULT_BINDINGS:
		_apply_binding(action, int(_bindings[action]))

func binding_label(action: String) -> String:
	var keycode := int(_bindings.get(action, 0))
	return OS.get_keycode_string(keycode) if keycode > 0 else "Unassigned"

func is_key_available(keycode: int, except_action: String) -> bool:
	for action in _bindings:
		if action != except_action and int(_bindings[action]) == keycode:
			return false
	return true

func set_binding(action: String, keycode: int) -> bool:
	if not DEFAULT_BINDINGS.has(action) or keycode <= 0 or not is_key_available(keycode, action):
		return false
	_config.set_value(BINDINGS_SECTION, action, keycode)
	var save_error := _config.save(SETTINGS_PATH)
	if save_error != OK:
		_config.set_value(BINDINGS_SECTION, action, int(_bindings[action]))
		push_error("Could not save key bindings: %s" % error_string(save_error))
		return false
	_bindings[action] = keycode
	_apply_binding(action, keycode)
	return true

func reset_bindings() -> bool:
	_config.set_value(LAYOUT_SECTION, "version", CONTROL_LAYOUT_VERSION)
	for action in DEFAULT_BINDINGS:
		_config.set_value(BINDINGS_SECTION, action, DEFAULT_BINDINGS[action])
	var save_error := _config.save(SETTINGS_PATH)
	if save_error != OK:
		for action in DEFAULT_BINDINGS:
			_config.set_value(BINDINGS_SECTION, action, _bindings[action])
		push_error("Could not save default key bindings: %s" % error_string(save_error))
		return false
	_bindings = DEFAULT_BINDINGS.duplicate()
	for action in DEFAULT_BINDINGS:
		_apply_binding(action, int(_bindings[action]))
	return true

func _bindings_are_valid(bindings: Dictionary) -> bool:
	var used_keys: Dictionary = {}
	for action in DEFAULT_BINDINGS:
		var keycode := int(bindings.get(action, 0))
		if keycode <= 0 or used_keys.has(keycode):
			return false
		used_keys[keycode] = action
	return true

func _apply_binding(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		push_error("Missing InputMap action: %s" % action)
		return
	var preserved_events: Array = []
	for event in InputMap.action_get_events(action):
		if (
			not (event is InputEventKey)
			or (action == "jump" and event.physical_keycode == KEY_SPACE)
		):
			preserved_events.append(event)
	InputMap.action_erase_events(action)
	for event in preserved_events:
		InputMap.action_add_event(action, event)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	InputMap.action_add_event(action, key_event)

func _apply_default_bindings() -> void:
	for action in DEFAULT_BINDINGS:
		_apply_binding(action, int(DEFAULT_BINDINGS[action]))
