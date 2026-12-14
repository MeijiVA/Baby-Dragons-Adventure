extends Control

const ACTION_LABELS := [
	["move_left", "Move Left"],
	["move_right", "Move Right"],
	["jump", "Jump (Hold Higher)"],
	["run", "Run (Boots)"],
	["shoot", "Fire Milk"],
	["dash", "Dash"],
	["melee", "Melee"],
	["interact", "Interact"],
	["pause", "Pause"]
]

@onready var controls_panel: Panel = $ControlsPanel
@onready var binding_rows: GridContainer = $ControlsPanel/Rows
@onready var controls_status: Label = $ControlsPanel/Status
@onready var settings_panel: Panel = $SettingsPanel
@onready var settings_volume: HSlider = $SettingsPanel/Volume
@onready var settings_fullscreen: CheckButton = $SettingsPanel/Fullscreen
@onready var settings_touch: HSlider = $SettingsPanel/TouchSensitivity
@onready var settings_reduced_flash: CheckButton = $SettingsPanel/ReducedFlash
var _binding_buttons: Dictionary = {}
var _rebinding_action := ""

func _ready() -> void:
	AudioManager.stop_music()
	$VBox/Start.pressed.connect(start_story)
	$VBox/Continue.pressed.connect(continue_adventure)
	$VBox/Controls.pressed.connect(open_controls)
	$VBox/Settings.pressed.connect(open_settings)
	$Story/Begin.pressed.connect(begin_adventure)
	$Story.visible = false
	controls_panel.visible = false
	settings_panel.visible = false
	$VBox/Continue.visible = GameState.has_save()
	$ControlsPanel/Close.pressed.connect(close_controls)
	$ControlsPanel/Reset.pressed.connect(reset_bindings)
	$SettingsPanel/Close.pressed.connect(close_settings)
	settings_volume.value_changed.connect(GameSettings.set_volume)
	settings_fullscreen.toggled.connect(GameSettings.set_fullscreen)
	settings_touch.value_changed.connect(GameSettings.set_touch_sensitivity)
	settings_reduced_flash.toggled.connect(GameSettings.set_reduced_flash)
	_update_settings_values()
	_build_binding_rows()

func start_story() -> void:
	$VBox.visible = false
	controls_panel.visible = false
	settings_panel.visible = false
	$Story.visible = true

func open_controls() -> void:
	_rebinding_action = ""
	$VBox.visible = false
	$Story.visible = false
	controls_panel.visible = true
	settings_panel.visible = false
	controls_status.text = "Select a binding to change it. Backspace cancels."
	_update_binding_buttons()

func open_settings() -> void:
	$VBox.visible = false
	$Story.visible = false
	settings_panel.visible = true
	controls_panel.visible = false
	_update_settings_values()

func close_settings() -> void:
	settings_panel.visible = false
	$VBox.visible = true

func _update_settings_values() -> void:
	settings_volume.value = GameSettings.volume
	settings_fullscreen.button_pressed = GameSettings.fullscreen
	settings_touch.value = GameSettings.touch_sensitivity
	settings_reduced_flash.button_pressed = GameSettings.reduced_flash

func close_controls() -> void:
	_rebinding_action = ""
	controls_panel.visible = false
	$VBox.visible = true

func reset_bindings() -> void:
	if InputSettings.reset_bindings():
		_rebinding_action = ""
		controls_status.text = "Default key bindings restored."
		_update_binding_buttons()

func _build_binding_rows() -> void:
	for binding in ACTION_LABELS:
		var action: String = binding[0]
		var label := Label.new()
		label.text = binding[1]
		label.custom_minimum_size = Vector2(260.0, 40.0)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		binding_rows.add_child(label)
		var button := Button.new()
		button.custom_minimum_size = Vector2(200.0, 40.0)
		button.pressed.connect(_begin_rebinding.bind(action))
		binding_rows.add_child(button)
		_binding_buttons[action] = button
	_update_binding_buttons()

func _begin_rebinding(action: String) -> void:
	_rebinding_action = action
	controls_status.text = "Press a key for %s. Backspace cancels." % action.replace("_", " ").capitalize()
	_update_binding_buttons()

func _update_binding_buttons() -> void:
	for action in _binding_buttons:
		var button: Button = _binding_buttons[action]
		button.text = "Press a key..." if action == _rebinding_action else InputSettings.binding_label(action)

func _input(event: InputEvent) -> void:
	if _rebinding_action.is_empty() or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var keycode := key_event.physical_keycode if key_event.physical_keycode > 0 else key_event.keycode
	if keycode == KEY_BACKSPACE:
		_rebinding_action = ""
		controls_status.text = "Key binding cancelled."
		_update_binding_buttons()
		get_viewport().set_input_as_handled()
		return
	if keycode <= 0:
		return
	if not InputSettings.is_key_available(keycode, _rebinding_action):
		controls_status.text = "That key is already assigned. Choose another or press Backspace."
		get_viewport().set_input_as_handled()
		return
	var action := _rebinding_action
	if InputSettings.set_binding(action, keycode):
		_rebinding_action = ""
		controls_status.text = "%s is now %s." % [action.replace("_", " ").capitalize(), InputSettings.binding_label(action)]
	else:
		controls_status.text = "Could not save that key binding."
	_update_binding_buttons()
	get_viewport().set_input_as_handled()

func begin_adventure() -> void:
	GameState.reset_game()
	get_tree().change_scene_to_file("res://gameplay.tscn")

func continue_adventure() -> void:
	if GameState.load_progress():
		get_tree().change_scene_to_file("res://gameplay.tscn")
