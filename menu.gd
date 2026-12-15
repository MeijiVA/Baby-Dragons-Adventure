extends Control

const LEVEL_CATALOG := preload("res://level_catalog.gd")
const MOMMY_DRAGON_SHEET: Texture2D = preload(
	"res://assets/characters/mommy_dragon_animation_strip.svg"
)

const ACTION_LABELS := [
	["move_left", "Move Left"],
	["move_right", "Move Right"],
	["aim_up", "Aim Up"],
	["jump", "Jump / Glide (Hold)"],
	["drop_down", "Drop Through"],
	["crouch", "Crouch"],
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
@onready var settings_music: HSlider = $SettingsPanel/MusicVolume
@onready var settings_sfx: HSlider = $SettingsPanel/SfxVolume
@onready var settings_fullscreen: CheckButton = $SettingsPanel/Fullscreen
@onready var settings_touch: HSlider = $SettingsPanel/TouchSensitivity
@onready var settings_dialogue_speed: HSlider = $SettingsPanel/DialogueSpeed
@onready var settings_dialogue_size: HSlider = $SettingsPanel/DialogueSize
@onready var settings_reduced_flash: CheckButton = $SettingsPanel/ReducedFlash
@onready var settings_screen_shake: CheckButton = $SettingsPanel/ScreenShake
@onready var settings_assist_mode: CheckButton = $SettingsPanel/AssistMode
@onready var settings_difficulty: OptionButton = $SettingsPanel/Difficulty
@onready var settings_colorblind: OptionButton = $SettingsPanel/ColorblindMode
@onready var settings_blockout: CheckButton = $SettingsPanel/BlockoutTestingMode
@onready var level_select_panel: Panel = $LevelSelectPanel
@onready var level_select_rows: VBoxContainer = $LevelSelectPanel/Rows
@onready var story_car: TextureRect = $Story/KidnappingVehicle
@onready var mommy_reaction: TextureRect = $Story/MommyReaction
var _binding_buttons: Dictionary = {}
var _rebinding_action := ""
var _rebinding_device := ""
var _story_animation_time := 0.0
var _mommy_intro_frames: Array[Texture2D] = []

func _ready() -> void:
	AudioManager.play_menu_music()
	for frame_index in [0, 2]:
		_mommy_intro_frames.append(
			_make_atlas_frame(MOMMY_DRAGON_SHEET, Rect2(float(frame_index) * 256.0, 0.0, 256.0, 320.0))
		)
	mommy_reaction.texture = _mommy_intro_frames[0]
	$VBox/Start.pressed.connect(start_story)
	$VBox/Continue.pressed.connect(continue_adventure)
	$VBox/Controls.pressed.connect(open_controls)
	$VBox/Settings.pressed.connect(open_settings)
	$VBox/LevelSelect.pressed.connect(open_level_select)
	$Story/Begin.pressed.connect(begin_adventure)
	$Story.visible = false
	controls_panel.visible = false
	settings_panel.visible = false
	level_select_panel.visible = false
	$VBox/Continue.visible = GameState.has_save()
	$VBox/LevelSelect.disabled = not GameState.has_save()
	if GameState.has_save():
		GameState.load_progress()
	$ControlsPanel/Close.pressed.connect(close_controls)
	$ControlsPanel/Reset.pressed.connect(reset_bindings)
	$SettingsPanel/Close.pressed.connect(close_settings)
	$LevelSelectPanel/Close.pressed.connect(close_level_select)
	settings_volume.value_changed.connect(GameSettings.set_volume)
	settings_music.value_changed.connect(GameSettings.set_music_volume)
	settings_sfx.value_changed.connect(GameSettings.set_sfx_volume)
	settings_fullscreen.toggled.connect(GameSettings.set_fullscreen)
	settings_touch.value_changed.connect(GameSettings.set_touch_sensitivity)
	settings_dialogue_speed.value_changed.connect(GameSettings.set_dialogue_text_speed)
	settings_dialogue_size.value_changed.connect(GameSettings.set_dialogue_text_scale)
	settings_reduced_flash.toggled.connect(GameSettings.set_reduced_flash)
	settings_screen_shake.toggled.connect(GameSettings.set_screen_shake_enabled)
	settings_assist_mode.toggled.connect(GameSettings.set_assist_mode)
	settings_difficulty.item_selected.connect(GameSettings.set_difficulty)
	settings_colorblind.item_selected.connect(GameSettings.set_colorblind_mode)
	settings_blockout.toggled.connect(GameSettings.set_blockout_testing_mode)
	settings_difficulty.clear()
	settings_difficulty.add_item("Story")
	settings_difficulty.add_item("Adventure")
	settings_difficulty.add_item("Challenge")
	settings_colorblind.clear()
	settings_colorblind.add_item("Off")
	settings_colorblind.add_item("Protanopia")
	settings_colorblind.add_item("Deuteranopia")
	settings_colorblind.add_item("Tritanopia")
	_update_settings_values()
	_build_binding_rows()

func _process(delta: float) -> void:
	if not $Story.visible:
		return
	_story_animation_time += delta
	var frame_index := 1 if _story_animation_time > 0.65 else 0
	mommy_reaction.texture = _mommy_intro_frames[frame_index]
	story_car.position.x = 430.0 + clampf((_story_animation_time - 0.8) * 120.0, 0.0, 400.0)
	story_car.visible = story_car.position.x < 820.0

func start_story() -> void:
	$VBox.visible = false
	controls_panel.visible = false
	settings_panel.visible = false
	_story_animation_time = 0.0
	story_car.position.x = 430.0
	story_car.visible = true
	$Story.visible = true

func _make_atlas_frame(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = texture
	frame.region = region
	frame.filter_clip = true
	return frame

func open_controls() -> void:
	_rebinding_action = ""
	_rebinding_device = ""
	$VBox.visible = false
	$Story.visible = false
	controls_panel.visible = true
	level_select_panel.visible = false
	settings_panel.visible = false
	controls_status.text = "Choose a keyboard or gamepad binding. Backspace cancels."
	_update_binding_buttons()

func open_settings() -> void:
	$VBox.visible = false
	$Story.visible = false
	settings_panel.visible = true
	controls_panel.visible = false
	level_select_panel.visible = false
	_update_settings_values()

func close_settings() -> void:
	settings_panel.visible = false
	$VBox.visible = true

func _update_settings_values() -> void:
	settings_volume.value = GameSettings.volume
	settings_music.value = GameSettings.music_volume
	settings_sfx.value = GameSettings.sfx_volume
	settings_fullscreen.button_pressed = GameSettings.fullscreen
	settings_touch.value = GameSettings.touch_sensitivity
	settings_dialogue_speed.value = GameSettings.dialogue_text_speed
	settings_dialogue_size.value = GameSettings.dialogue_text_scale
	settings_reduced_flash.button_pressed = GameSettings.reduced_flash
	settings_screen_shake.button_pressed = GameSettings.screen_shake_enabled
	settings_assist_mode.button_pressed = GameSettings.assist_mode
	settings_difficulty.select(GameSettings.difficulty)
	settings_colorblind.select(GameSettings.colorblind_mode)
	settings_blockout.button_pressed = GameSettings.blockout_testing_mode

func close_controls() -> void:
	_rebinding_action = ""
	_rebinding_device = ""
	controls_panel.visible = false
	$VBox.visible = true

func reset_bindings() -> void:
	if InputSettings.reset_bindings():
		_rebinding_action = ""
		controls_status.text = "Default key bindings restored."
		_update_binding_buttons()
	else:
		controls_status.text = "Could not save default bindings."

func _build_binding_rows() -> void:
	for binding in ACTION_LABELS:
		var action: String = binding[0]
		var label := Label.new()
		label.text = binding[1]
		label.custom_minimum_size = Vector2(175.0, 36.0)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		binding_rows.add_child(label)
		var keyboard_button := Button.new()
		keyboard_button.custom_minimum_size = Vector2(220.0, 36.0)
		keyboard_button.pressed.connect(_begin_rebinding.bind(action, "keyboard"))
		binding_rows.add_child(keyboard_button)
		var gamepad_button := Button.new()
		gamepad_button.custom_minimum_size = Vector2(250.0, 36.0)
		gamepad_button.pressed.connect(_begin_rebinding.bind(action, "gamepad"))
		binding_rows.add_child(gamepad_button)
		_binding_buttons[action] = {
			"keyboard": keyboard_button,
			"gamepad": gamepad_button
		}
	_update_binding_buttons()

func _begin_rebinding(action: String, device: String) -> void:
	_rebinding_action = action
	_rebinding_device = device
	controls_status.text = (
		"Press a %s input for %s. Backspace cancels."
		% [device, action.replace("_", " ").capitalize()]
	)
	_update_binding_buttons()

func _update_binding_buttons() -> void:
	for action in _binding_buttons:
		var buttons: Dictionary = _binding_buttons[action]
		var keyboard_button := buttons["keyboard"] as Button
		var gamepad_button := buttons["gamepad"] as Button
		keyboard_button.text = (
			"Press a key..."
			if action == _rebinding_action and _rebinding_device == "keyboard"
			else InputSettings.binding_label(action)
		)
		gamepad_button.text = (
			"Press a button/axis..."
			if action == _rebinding_action and _rebinding_device == "gamepad"
			else InputSettings.gamepad_binding_label(action)
		)

func _input(event: InputEvent) -> void:
	if _rebinding_action.is_empty():
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		var keycode := key_event.physical_keycode if key_event.physical_keycode > 0 else key_event.keycode
		if keycode == KEY_BACKSPACE:
			_cancel_rebinding()
			return
		if _rebinding_device != "keyboard" or keycode <= 0:
			return
		if not InputSettings.is_key_available(keycode, _rebinding_action):
			controls_status.text = "That key is already assigned. Choose another or press Backspace."
			get_viewport().set_input_as_handled()
			return
		var action := _rebinding_action
		if InputSettings.set_binding(action, keycode):
			_finish_rebinding("%s is now %s." % [action.replace("_", " ").capitalize(), InputSettings.binding_label(action)])
		else:
			controls_status.text = "Could not save that key binding."
		get_viewport().set_input_as_handled()
		return
	if _rebinding_device != "gamepad":
		return
	if event is InputEventJoypadButton:
		if not (event as InputEventJoypadButton).pressed:
			return
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) < 0.6:
			return
	else:
		return
	var pad_action := _rebinding_action
	if InputSettings.set_gamepad_binding(pad_action, event):
		_finish_rebinding("%s gamepad input is now %s." % [
			pad_action.replace("_", " ").capitalize(),
			InputSettings.gamepad_binding_label(pad_action)
		])
	else:
		controls_status.text = "That gamepad input is already assigned or unsupported."
	_update_binding_buttons()
	get_viewport().set_input_as_handled()


func _cancel_rebinding() -> void:
	_rebinding_action = ""
	_rebinding_device = ""
	controls_status.text = "Binding capture cancelled."
	_update_binding_buttons()
	get_viewport().set_input_as_handled()


func _finish_rebinding(message: String) -> void:
	_rebinding_action = ""
	_rebinding_device = ""
	controls_status.text = message
	_update_binding_buttons()


func open_level_select() -> void:
	if not GameState.has_save():
		return
	if not GameState.load_progress():
		push_error("Could not load saved progress for level selection.")
		return
	$VBox.visible = false
	$Story.visible = false
	controls_panel.visible = false
	settings_panel.visible = false
	level_select_panel.visible = true
	for child in level_select_rows.get_children():
		child.queue_free()
	for level_data in LEVEL_CATALOG.all_levels():
		var button := Button.new()
		button.custom_minimum_size = Vector2(520.0, 52.0)
		button.text = level_data.level_name
		button.disabled = not GameState.can_access_level(level_data.level_order)
		button.pressed.connect(_select_level.bind(level_data.level_order))
		level_select_rows.add_child(button)


func close_level_select() -> void:
	level_select_panel.visible = false
	$VBox.visible = true


func _select_level(level_order: int) -> void:
	if not GameState.can_access_level(level_order):
		return
	GameState.level = level_order
	GameState.checkpoint = level_order
	GameState.checkpoint_position = 110.0
	GameState.hearts = GameState.max_hearts
	GameState.begin_level_stats(level_order, true)
	GameState.save_progress()
	get_tree().change_scene_to_file("res://gameplay.tscn")

func begin_adventure() -> void:
	GameState.reset_game()
	get_tree().change_scene_to_file("res://gameplay.tscn")

func continue_adventure() -> void:
	if GameState.load_progress():
		get_tree().change_scene_to_file("res://gameplay.tscn")
	else:
		push_error("Could not load saved progress to continue the adventure.")
