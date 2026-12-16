extends Control

const LEVEL_CATALOG := preload("res://level_catalog.gd")
const LOCK_MARK := preload("res://lock_mark.gd")
const MENU_BACKDROP := preload("res://menu_backdrop.gd")
const LOGO_PATH := "res://assets/generated/ui/baby_dragon_logo-20261216-234403-1012256949.png"
const LEVEL_HERO_ART := {
	2: "res://assets/generated/backgrounds/dion_village_hero-20261216-233523-180268135.jpg",
	3: "res://assets/generated/backgrounds/dragon_lady_castle_hero-20261216-232215-1406817443.jpg",
	4: "res://assets/generated/backgrounds/daddys_prison_hero-20261216-232531-2000409093.jpg",
	5: "res://assets/generated/backgrounds/skyway_hero-20261216-232848-72969274.jpg",
	6: "res://assets/generated/backgrounds/crystal_caverns_hero-20261216-233205-1432908739.jpg"
}
const MOMMY_DRAGON_SHEET: Texture2D = preload(
	"res://assets/characters/mommy_dragon_animation_strip.svg"
)
const SETTING_HELP := {
	"Volume": "Master volume changes music and sound effects together.",
	"MusicVolume": "Music volume changes only the menu and stage songs.",
	"SfxVolume": "Sound effects volume changes jumps, shots, coins, and hits.",
	"Fullscreen": "Fullscreen uses the whole display. Off keeps the game in a window.",
	"TouchSensitivity": "Touch size scales the on-screen buttons on a touchscreen.",
	"BlockoutTestingMode": "Block-out mode replaces art with colored collision shapes for testing.",
	"ReducedFlash": "Reduced flash softens bright flashes when something is hit.",
	"ScreenShake": "Screen shake moves the camera on impacts and boss attacks.",
	"AssistMode": "Assist mode lowers enemy health and makes invincibility after a hit last longer.",
	"Difficulty": "Story lowers enemy health. Adventure is the standard. Challenge raises enemy health.",
	"ColorblindMode": "The color filter shifts colors for protanopia, deuteranopia, or tritanopia.",
	"DialogueSize": "Dialogue text size makes story text larger or smaller.",
	"DialogueSpeed": "Dialogue text speed makes story text appear faster or slower."
}

const CONTROLS_PANEL_HALF := Vector2(450.0, 350.0)
const CONTROLS_MARGIN := 74.0
const CONTROLS_ROW_HEIGHT := 34.0
const CONTROLS_ROW_GAP := 6.0
const CONTROLS_ROWS_TOP := 84.0
const GAMEPAD_AXIS_NAMES := {
	JOY_AXIS_LEFT_X: "Left Stick X",
	JOY_AXIS_LEFT_Y: "Left Stick Y",
	JOY_AXIS_RIGHT_X: "Right Stick X",
	JOY_AXIS_RIGHT_Y: "Right Stick Y",
	JOY_AXIS_TRIGGER_LEFT: "Left Trigger",
	JOY_AXIS_TRIGGER_RIGHT: "Right Trigger"
}
const GAMEPAD_BUTTON_NAMES := {
	JOY_BUTTON_A: "A / Cross",
	JOY_BUTTON_B: "B / Circle",
	JOY_BUTTON_X: "X / Square",
	JOY_BUTTON_Y: "Y / Triangle",
	JOY_BUTTON_BACK: "Back / Share",
	JOY_BUTTON_START: "Start / Options",
	JOY_BUTTON_LEFT_STICK: "Left Stick Click",
	JOY_BUTTON_RIGHT_STICK: "Right Stick Click",
	JOY_BUTTON_LEFT_SHOULDER: "Left Bumper",
	JOY_BUTTON_RIGHT_SHOULDER: "Right Bumper",
	JOY_BUTTON_DPAD_UP: "D-Pad Up",
	JOY_BUTTON_DPAD_DOWN: "D-Pad Down",
	JOY_BUTTON_DPAD_LEFT: "D-Pad Left",
	JOY_BUTTON_DPAD_RIGHT: "D-Pad Right"
}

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
@onready var title_label: Label = $VBox/Title
@onready var portrait: TextureRect = $VBox/Portrait
var _binding_buttons: Dictionary = {}
var _rebinding_action := ""
var _rebinding_device := ""
var _story_animation_time := 0.0
var _menu_time := 0.0
var _mommy_intro_frames: Array[Texture2D] = []
var _settings_help: Label
var _level_teaser: Panel
var _teaser_art: TextureRect
var _teaser_name: Label
var _teaser_detail: Label
var _teaser_hint: Label
var _teaser_lock: Control
var _teaser_enter: Button
var _level_confirm: ConfirmationDialog
var _teaser_level_order := 0
var _compact_styles: Dictionary = {}
var _level_art_cache: Dictionary = {}

func _ready() -> void:
	_apply_menu_identity()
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
	_bind_settings_help()
	_build_level_teaser()

func _apply_menu_identity() -> void:
	theme = UiTheme.menu_theme()
	var logo := load(LOGO_PATH) as Texture2D
	if logo != null:
		portrait.texture = logo
	portrait.custom_minimum_size = Vector2(190.0, 190.0)
	var menu_column := $VBox as VBoxContainer
	menu_column.add_theme_constant_override("separation", 15)
	for label in [title_label, $VBox/Tagline as Label]:
		label.add_theme_color_override("font_outline_color", UiTheme.NIGHT)
		label.add_theme_constant_override("outline_size", 6)
	var backdrop := MENU_BACKDROP.new() as Control
	backdrop.name = "MenuBackdrop"
	add_child(backdrop)
	move_child(backdrop, 0)
	var flat_backdrop := get_node_or_null("Backdrop") as ColorRect
	if flat_backdrop != null:
		flat_backdrop.visible = false
		flat_backdrop.queue_free()
	for panel in [$Story, controls_panel, settings_panel, level_select_panel]:
		(panel as Panel).add_theme_stylebox_override("panel", UiTheme.panel_style())
	_style_heading(title_label, 44)
	_style_heading($Story/Title as Label, 30)
	_style_heading($ControlsPanel/Title as Label, 30)
	_style_heading($SettingsPanel/Title as Label, 30)
	_style_heading($LevelSelectPanel/Title as Label, 28)
	($VBox/Tagline as Label).add_theme_color_override(
		"font_color", Color(UiTheme.CREAM.r, UiTheme.CREAM.g, UiTheme.CREAM.b, 0.82)
	)
	for button_name in ["Start", "Continue", "LevelSelect", "Controls", "Settings"]:
		_style_button($VBox.get_node(button_name) as Button)
	for button_path in [
		"Story/Begin",
		"ControlsPanel/Reset",
		"ControlsPanel/Close",
		"SettingsPanel/Close",
		"LevelSelectPanel/Close"
	]:
		_style_button(get_node(button_path) as Button)


func _style_heading(label: Label, font_size: int) -> void:
	label.add_theme_font_override("font", UiTheme.title_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", UiTheme.GOLD)


func _style_button(button: Button, compact: bool = false) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := _compact_style(state) if compact else UiTheme.button_style(state)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", UiTheme.CREAM)
	button.add_theme_color_override("font_hover_color", UiTheme.GOLD)
	button.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
	button.add_theme_color_override("font_disabled_color", UiTheme.LOCKED)


func _compact_style(state: String) -> StyleBoxFlat:
	if _compact_styles.has(state):
		return _compact_styles[state] as StyleBoxFlat
	var style := UiTheme.button_style(state).duplicate() as StyleBoxFlat
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0
	_compact_styles[state] = style
	return style


func _bob_title() -> void:
	var wave := sin(_menu_time * 1.6)
	title_label.pivot_offset = title_label.size * 0.5
	title_label.scale = Vector2.ONE * (1.0 + wave * 0.015)
	portrait.pivot_offset = portrait.size * 0.5
	portrait.scale = Vector2.ONE * (1.0 + cos(_menu_time * 1.6) * 0.02)

func _process(delta: float) -> void:
	_menu_time += delta
	_bob_title()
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
	_show_setting_help("")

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


func _bind_settings_help() -> void:
	_settings_help = Label.new()
	_settings_help.name = "HelpText"
	_settings_help.position = Vector2(24.0, 632.0)
	_settings_help.size = Vector2(426.0, 40.0)
	_settings_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_settings_help.add_theme_font_size_override("font_size", 13)
	_settings_help.add_theme_color_override(
		"font_color", Color(UiTheme.CREAM.r, UiTheme.CREAM.g, UiTheme.CREAM.b, 0.85)
	)
	settings_panel.add_child(_settings_help)
	var close_button := $SettingsPanel/Close as Button
	close_button.position = Vector2(462.0, 632.0)
	close_button.size = Vector2(114.0, 40.0)
	for setting_name in SETTING_HELP:
		for node_name in [setting_name, "%sLabel" % setting_name]:
			var control := settings_panel.get_node_or_null(node_name) as Control
			if control == null:
				continue
			control.mouse_entered.connect(_show_setting_help.bind(setting_name))
			control.focus_entered.connect(_show_setting_help.bind(setting_name))
	_show_setting_help("")


func _show_setting_help(setting_name: String) -> void:
	if _settings_help == null:
		return
	if setting_name.is_empty() or not SETTING_HELP.has(setting_name):
		_settings_help.text = "Point at a setting to read what it changes."
		return
	_settings_help.text = SETTING_HELP[setting_name]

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
	_layout_controls_panel()
	for binding in ACTION_LABELS:
		var action: String = binding[0]
		var label := Label.new()
		label.text = binding[1]
		label.custom_minimum_size = Vector2(190.0, CONTROLS_ROW_HEIGHT)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		binding_rows.add_child(label)
		var keyboard_button := Button.new()
		keyboard_button.custom_minimum_size = Vector2(200.0, CONTROLS_ROW_HEIGHT)
		keyboard_button.clip_text = true
		keyboard_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		keyboard_button.pressed.connect(_begin_rebinding.bind(action, "keyboard"))
		_style_button(keyboard_button, true)
		binding_rows.add_child(keyboard_button)
		var gamepad_button := Button.new()
		gamepad_button.custom_minimum_size = Vector2(330.0, CONTROLS_ROW_HEIGHT)
		gamepad_button.clip_text = true
		gamepad_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		gamepad_button.pressed.connect(_begin_rebinding.bind(action, "gamepad"))
		_style_button(gamepad_button, true)
		binding_rows.add_child(gamepad_button)
		_binding_buttons[action] = {
			"keyboard": keyboard_button,
			"gamepad": gamepad_button
		}
	binding_rows.add_theme_constant_override("h_separation", 16)
	binding_rows.add_theme_constant_override("v_separation", int(CONTROLS_ROW_GAP))
	_update_binding_buttons()


func _layout_controls_panel() -> void:
	controls_panel.offset_left = -CONTROLS_PANEL_HALF.x
	controls_panel.offset_right = CONTROLS_PANEL_HALF.x
	controls_panel.offset_top = -CONTROLS_PANEL_HALF.y
	controls_panel.offset_bottom = CONTROLS_PANEL_HALF.y
	var right := CONTROLS_PANEL_HALF.x * 2.0 - CONTROLS_MARGIN
	var row_count := ACTION_LABELS.size()
	var rows_bottom := (
		CONTROLS_ROWS_TOP + float(row_count) * (CONTROLS_ROW_HEIGHT + CONTROLS_ROW_GAP)
	)
	_place_control($ControlsPanel/Title as Control, CONTROLS_MARGIN, 20.0, right, 64.0)
	_place_control(binding_rows as Control, CONTROLS_MARGIN, CONTROLS_ROWS_TOP, right, rows_bottom)
	_place_control(controls_status as Control, CONTROLS_MARGIN, rows_bottom + 10.0, right, rows_bottom + 46.0)
	var button_top := rows_bottom + 54.0
	var button_bottom := button_top + 50.0
	_place_control($ControlsPanel/Reset as Control, 160.0, button_top, 420.0, button_bottom)
	_place_control($ControlsPanel/Close as Control, 480.0, button_top, 740.0, button_bottom)


func _place_control(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom


func _compact_gamepad_label(action: String) -> String:
	var binding: Dictionary = InputSettings._gamepad_bindings.get(action, {})
	var index := int(binding.get("index", -1))
	match str(binding.get("kind", "")):
		"button":
			if GAMEPAD_BUTTON_NAMES.has(index):
				return GAMEPAD_BUTTON_NAMES[index]
			return "Button %d" % [index]
		"axis":
			var axis_name := "Axis %d" % [index]
			if GAMEPAD_AXIS_NAMES.has(index):
				axis_name = GAMEPAD_AXIS_NAMES[index]
			return "%s %s" % [axis_name, "+" if float(binding.get("value", 1.0)) > 0.0 else "-"]
	return "Unassigned"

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
			else _compact_gamepad_label(action)
		)
		keyboard_button.tooltip_text = keyboard_button.text
		gamepad_button.tooltip_text = InputSettings.gamepad_binding_label(action)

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
			_compact_gamepad_label(pad_action)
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


func _build_level_teaser() -> void:
	_level_teaser = Panel.new()
	_level_teaser.name = "Teaser"
	_level_teaser.position = Vector2(300.0, 72.0)
	_level_teaser.size = Vector2(460.0, 458.0)
	_level_teaser.add_theme_stylebox_override("panel", UiTheme.panel_style())
	level_select_panel.add_child(_level_teaser)

	_teaser_art = TextureRect.new()
	_teaser_art.name = "Art"
	_teaser_art.position = Vector2(14.0, 14.0)
	_teaser_art.size = Vector2(432.0, 190.0)
	_teaser_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_teaser_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_teaser_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_teaser.add_child(_teaser_art)

	_teaser_name = Label.new()
	_teaser_name.name = "AreaName"
	_teaser_name.position = Vector2(16.0, 212.0)
	_teaser_name.size = Vector2(428.0, 32.0)
	_teaser_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_heading(_teaser_name, 22)
	_level_teaser.add_child(_teaser_name)

	_teaser_detail = Label.new()
	_teaser_detail.name = "AreaDetail"
	_teaser_detail.position = Vector2(16.0, 248.0)
	_teaser_detail.size = Vector2(428.0, 96.0)
	_teaser_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_teaser_detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_teaser_detail.add_theme_font_size_override("font_size", 15)
	_level_teaser.add_child(_teaser_detail)

	_teaser_hint = Label.new()
	_teaser_hint.name = "AreaHint"
	_teaser_hint.position = Vector2(16.0, 348.0)
	_teaser_hint.size = Vector2(428.0, 24.0)
	_teaser_hint.add_theme_font_size_override("font_size", 13)
	_teaser_hint.add_theme_color_override("font_color", UiTheme.LOCKED)
	_level_teaser.add_child(_teaser_hint)

	_teaser_enter = Button.new()
	_teaser_enter.name = "EnterButton"
	_teaser_enter.position = Vector2(16.0, 384.0)
	_teaser_enter.size = Vector2(200.0, 44.0)
	_teaser_enter.text = "Enter"
	_teaser_enter.disabled = true
	_style_button(_teaser_enter)
	_teaser_enter.pressed.connect(_prompt_level_entry)
	_level_teaser.add_child(_teaser_enter)

	var lock_group := CenterContainer.new()
	lock_group.name = "TeaserLock"
	lock_group.position = Vector2(14.0, 14.0)
	lock_group.size = Vector2(432.0, 190.0)
	lock_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lock_box := VBoxContainer.new()
	lock_box.add_theme_constant_override("separation", 6)
	var lock_icon := LOCK_MARK.new() as Control
	lock_icon.custom_minimum_size = Vector2(36.0, 40.0)
	lock_box.add_child(lock_icon)
	var lock_label := Label.new()
	lock_label.text = "Locked"
	lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_label.add_theme_font_size_override("font_size", 14)
	lock_label.add_theme_color_override("font_color", UiTheme.LOCKED)
	lock_box.add_child(lock_label)
	lock_group.add_child(lock_box)
	lock_group.visible = false
	_level_teaser.add_child(lock_group)
	_teaser_lock = lock_group

	_level_confirm = ConfirmationDialog.new()
	_level_confirm.name = "LevelConfirm"
	_level_confirm.title = "Enter Area"
	_level_confirm.ok_button_text = "Enter"
	_level_confirm.cancel_button_text = "Not yet"
	_level_confirm.confirmed.connect(_confirm_level_entry)
	add_child(_level_confirm)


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
	_show_level_select_cards()


func close_level_select() -> void:
	level_select_panel.visible = false
	$VBox.visible = true


func _show_level_select_cards() -> void:
	level_select_rows.offset_left = 20.0
	level_select_rows.offset_top = 72.0
	level_select_rows.offset_right = 290.0
	level_select_rows.offset_bottom = 530.0
	level_select_rows.add_theme_constant_override("separation", 6)
	var title := level_select_panel.get_node("Title") as Label
	title.text = "Choose an Area"
	for child in level_select_rows.get_children():
		child.queue_free()
	_teaser_level_order = 0
	_teaser_art.texture = null
	_teaser_name.text = "Choose an area"
	_teaser_detail.text = "Its artwork and goal appear here."
	_teaser_hint.text = "Locked areas stay closed until you reach them."
	_teaser_lock.visible = false
	_teaser_enter.disabled = true
	_teaser_enter.text = "Enter"
	for level_data in LEVEL_CATALOG.all_levels():
		level_select_rows.add_child(_make_level_card(level_data))


func _level_art(level_data: LevelData) -> Texture2D:
	if _level_art_cache.has(level_data.level_order):
		return _level_art_cache[level_data.level_order] as Texture2D
	var texture: Texture2D = null
	var hero_path := str(LEVEL_HERO_ART.get(level_data.level_order, ""))
	if not hero_path.is_empty():
		texture = load(hero_path) as Texture2D
	if texture == null and not level_data.background_paths.is_empty():
		texture = load(level_data.background_paths[0]) as Texture2D
	_level_art_cache[level_data.level_order] = texture
	return texture


func _make_level_card(level_data: LevelData) -> Button:
	var unlocked := GameState.can_access_level(level_data.level_order)
	var button := Button.new()
	button.custom_minimum_size = Vector2(260.0, 58.0)
	button.text = ""
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.set_meta("level_order", level_data.level_order)
	_style_button(button)
	button.pressed.connect(_preview_level.bind(level_data.level_order))
	var thumb := TextureRect.new()
	thumb.name = "Thumb"
	thumb.position = Vector2(6.0, 4.0)
	thumb.size = Vector2(84.0, 50.0)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.texture = _level_art(level_data)
	if not unlocked:
		thumb.modulate = Color(0.78, 0.78, 0.82, 1)
	button.add_child(thumb)
	if not unlocked:
		var veil := ColorRect.new()
		veil.name = "LockVeil"
		veil.color = Color(UiTheme.NIGHT.r, UiTheme.NIGHT.g, UiTheme.NIGHT.b, 0.35)
		veil.position = thumb.position
		veil.size = thumb.size
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(veil)
	var name_label := Label.new()
	name_label.name = "AreaName"
	name_label.position = Vector2(98.0, 4.0)
	name_label.size = Vector2(156.0, 50.0)
	name_label.text = level_data.level_name
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.add_theme_font_size_override("font_size", 14)
	button.add_child(name_label)
	if not unlocked:
		var lock_mark := LOCK_MARK.new() as Control
		lock_mark.name = "LockMark"
		lock_mark.position = Vector2(30.0, 9.0)
		lock_mark.size = Vector2(36.0, 40.0)
		button.add_child(lock_mark)
	return button


func _preview_level(level_order: int) -> void:
	var level_data := LEVEL_CATALOG.get_level(level_order)
	if level_data == null:
		return
	var unlocked := GameState.can_access_level(level_order)
	_teaser_level_order = level_order
	_teaser_name.text = level_data.level_name
	_teaser_detail.text = level_data.objective
	_teaser_art.texture = _level_art(level_data)
	_teaser_lock.visible = not unlocked
	_teaser_art.modulate = Color(0.72, 0.72, 0.76, 1) if not unlocked else Color.WHITE
	_teaser_enter.disabled = not unlocked
	_teaser_enter.text = "Enter" if unlocked else "Locked"
	_teaser_hint.text = (
		"Enter this area?"
		if unlocked
		else "This area is still locked."
	)


func _prompt_level_entry() -> void:
	if not GameState.can_access_level(_teaser_level_order):
		return
	var level_data := LEVEL_CATALOG.get_level(_teaser_level_order)
	if level_data == null:
		return
	_level_confirm.dialog_text = "Enter %s?\n%s" % [level_data.level_name, level_data.objective]
	_level_confirm.popup_centered()


func _confirm_level_entry() -> void:
	var level_order := _teaser_level_order
	if not GameState.can_access_level(level_order):
		return
	_select_level(level_order)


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
