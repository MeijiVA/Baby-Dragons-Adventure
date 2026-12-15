extends Node

const SETTINGS_PATH := "user://input_settings.cfg"
const BINDINGS_SECTION := "bindings"
const LAYOUT_SECTION := "layout"
const CONTROL_LAYOUT_VERSION := 8
const DEFAULT_BINDINGS := {
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"aim_up": KEY_UP,
	"jump": KEY_SPACE,
	"drop_down": KEY_DOWN,
	"crouch": KEY_S,
	"shoot": KEY_X,
	"dash": KEY_SHIFT,
	"run": KEY_C,
	"melee": KEY_Z,
	"interact": KEY_E,
	"pause": KEY_ESCAPE
}
const DEFAULT_GAMEPAD_BINDINGS := {
	"move_left": {"kind": "axis", "index": JOY_AXIS_LEFT_X, "value": -1.0},
	"move_right": {"kind": "axis", "index": JOY_AXIS_LEFT_X, "value": 1.0},
	"aim_up": {"kind": "axis", "index": JOY_AXIS_RIGHT_Y, "value": -1.0},
	"jump": {"kind": "button", "index": JOY_BUTTON_A, "value": 0.0},
	"drop_down": {"kind": "button", "index": JOY_BUTTON_DPAD_DOWN, "value": 0.0},
	"crouch": {"kind": "button", "index": JOY_BUTTON_LEFT_STICK, "value": 0.0},
	"shoot": {"kind": "button", "index": JOY_BUTTON_X, "value": 0.0},
	"dash": {"kind": "button", "index": JOY_BUTTON_RIGHT_SHOULDER, "value": 0.0},
	"run": {"kind": "button", "index": JOY_BUTTON_LEFT_SHOULDER, "value": 0.0},
	"melee": {"kind": "button", "index": JOY_BUTTON_B, "value": 0.0},
	"interact": {"kind": "button", "index": JOY_BUTTON_Y, "value": 0.0},
	"pause": {"kind": "button", "index": JOY_BUTTON_START, "value": 0.0}
}

var _bindings: Dictionary = {}
var _gamepad_bindings: Dictionary = {}
var _config := ConfigFile.new()


func _ready() -> void:
	_bindings = DEFAULT_BINDINGS.duplicate()
	_gamepad_bindings = DEFAULT_GAMEPAD_BINDINGS.duplicate(true)
	var load_error := _config.load(SETTINGS_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Could not load input bindings: %s" % error_string(load_error))
		_apply_all_bindings()
		return
	if load_error == ERR_FILE_NOT_FOUND:
		_apply_all_bindings()
		return
	var saved_version := int(_config.get_value(LAYOUT_SECTION, "version", 0))
	if saved_version != CONTROL_LAYOUT_VERSION:
		push_warning("Saved input bindings use an outdated layout; restoring defaults.")
		reset_bindings()
		return
	for action in DEFAULT_BINDINGS:
		if _config.has_section_key(BINDINGS_SECTION, action):
			_bindings[action] = int(_config.get_value(BINDINGS_SECTION, action))
		var gamepad_key := "%s_gamepad" % action
		if _config.has_section_key(BINDINGS_SECTION, gamepad_key):
			var saved_gamepad: Variant = _config.get_value(BINDINGS_SECTION, gamepad_key)
			if saved_gamepad is Dictionary:
				_gamepad_bindings[action] = saved_gamepad
	if not _bindings_are_valid(_bindings) or not _gamepad_bindings_are_valid(_gamepad_bindings):
		push_warning("Saved input bindings were invalid or duplicated; using defaults.")
		reset_bindings()
		return
	_apply_all_bindings()
	if saved_version < CONTROL_LAYOUT_VERSION:
		_save_bindings()


func binding_label(action: String) -> String:
	var keycode := int(_bindings.get(action, 0))
	return OS.get_keycode_string(keycode) if keycode > 0 else "Unassigned"


func gamepad_binding_label(action: String) -> String:
	var binding: Dictionary = _gamepad_bindings.get(action, {})
	var event := _event_from_gamepad_binding(binding)
	return event.as_text() if event != null else "Unassigned"


func is_key_available(keycode: int, except_action: String) -> bool:
	for action in _bindings:
		if action != except_action and int(_bindings[action]) == keycode:
			return false
	return true


func set_binding(action: String, keycode: int) -> bool:
	if not DEFAULT_BINDINGS.has(action) or keycode <= 0 or not is_key_available(keycode, action):
		return false
	var previous_keycode := int(_bindings[action])
	_bindings[action] = keycode
	if not _save_bindings():
		_bindings[action] = previous_keycode
		return false
	_apply_binding(action)
	return true


func set_gamepad_binding(action: String, event: InputEvent) -> bool:
	if not DEFAULT_GAMEPAD_BINDINGS.has(action):
		return false
	var binding := _gamepad_binding_from_event(event)
	if binding.is_empty() or not _gamepad_binding_available(binding, action):
		return false
	var previous_binding: Dictionary = _gamepad_bindings[action]
	_gamepad_bindings[action] = binding
	if not _save_bindings():
		_gamepad_bindings[action] = previous_binding
		return false
	_apply_binding(action)
	return true


func reset_bindings() -> bool:
	var previous_bindings := _bindings.duplicate()
	var previous_gamepad := _gamepad_bindings.duplicate(true)
	_bindings = DEFAULT_BINDINGS.duplicate()
	_gamepad_bindings = DEFAULT_GAMEPAD_BINDINGS.duplicate(true)
	if not _save_bindings():
		_bindings = previous_bindings
		_gamepad_bindings = previous_gamepad
		return false
	_apply_all_bindings()
	return true


func _save_bindings() -> bool:
	_config.set_value(LAYOUT_SECTION, "version", CONTROL_LAYOUT_VERSION)
	for action in DEFAULT_BINDINGS:
		_config.set_value(BINDINGS_SECTION, action, int(_bindings[action]))
		_config.set_value(BINDINGS_SECTION, "%s_gamepad" % action, _gamepad_bindings[action])
	var save_error := _config.save(SETTINGS_PATH)
	if save_error != OK:
		push_error("Could not save input bindings: %s" % error_string(save_error))
		return false
	return true


func _bindings_are_valid(bindings: Dictionary) -> bool:
	var used_keys: Dictionary = {}
	for action in DEFAULT_BINDINGS:
		var keycode := int(bindings.get(action, 0))
		if keycode <= 0 or used_keys.has(keycode):
			return false
		used_keys[keycode] = action
	return true


func _gamepad_bindings_are_valid(bindings: Dictionary) -> bool:
	var used_bindings: Dictionary = {}
	for action in DEFAULT_GAMEPAD_BINDINGS:
		var binding: Dictionary = bindings.get(action, {})
		if binding.is_empty() or not binding.has("kind") or not binding.has("index"):
			return false
		var key := "%s:%d:%s" % [
			str(binding["kind"]),
			int(binding["index"]),
			str(binding.get("value", 0.0))
		]
		if used_bindings.has(key):
			return false
		used_bindings[key] = action
	return true


func _gamepad_binding_available(binding: Dictionary, except_action: String) -> bool:
	for action in _gamepad_bindings:
		if action == except_action:
			continue
		var other: Dictionary = _gamepad_bindings[action]
		if (
			str(binding.get("kind", "")) == str(other.get("kind", ""))
			and int(binding.get("index", -1)) == int(other.get("index", -2))
			and is_equal_approx(float(binding.get("value", 0.0)), float(other.get("value", 0.0)))
		):
			return false
	return true


func _gamepad_binding_from_event(event: InputEvent) -> Dictionary:
	if event is InputEventJoypadButton:
		var button_event := event as InputEventJoypadButton
		return {"kind": "button", "index": button_event.button_index, "value": 0.0}
	if event is InputEventJoypadMotion:
		var motion_event := event as InputEventJoypadMotion
		if absf(motion_event.axis_value) < 0.6:
			return {}
		return {
			"kind": "axis",
			"index": motion_event.axis,
			"value": -1.0 if motion_event.axis_value < 0.0 else 1.0
		}
	return {}


func _event_from_gamepad_binding(binding: Dictionary) -> InputEvent:
	match str(binding.get("kind", "")):
		"button":
			var button_event := InputEventJoypadButton.new()
			button_event.button_index = int(binding.get("index", 0))
			return button_event
		"axis":
			var motion_event := InputEventJoypadMotion.new()
			motion_event.axis = int(binding.get("index", 0))
			motion_event.axis_value = float(binding.get("value", 1.0))
			return motion_event
	return null


func _apply_all_bindings() -> void:
	for action in DEFAULT_BINDINGS:
		_apply_binding(action)


func _apply_binding(action: String) -> void:
	if not InputMap.has_action(action):
		push_error("Missing InputMap action: %s" % action)
		return
	var preserved_events: Array[InputEvent] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			if (
				action == "jump"
				and int(_bindings[action]) != KEY_SPACE
				and key_event.physical_keycode == KEY_SPACE
			):
				preserved_events.append(event)
		elif not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
			preserved_events.append(event)
	InputMap.action_erase_events(action)
	for event in preserved_events:
		InputMap.action_add_event(action, event)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = int(_bindings[action])
	InputMap.action_add_event(action, key_event)
	var gamepad_event := _event_from_gamepad_binding(_gamepad_bindings[action])
	if gamepad_event != null:
		InputMap.action_add_event(action, gamepad_event)
