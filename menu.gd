extends Control

const LEVEL_CATALOG := preload("res://level_catalog.gd")
## The emblem and palette the menu identity is built on.
const LOGO_PATH := "res://assets/generated/ui/baby_dragon_logo-20261216-234403-1012256949.png"
const FLAT := preload("res://flat_visuals.gd")
const NPC_CALM := FLAT.NPC
const NPC_ALARMED := Color(1.0, 0.62, 0.28, 1.0)
## Picker order: the values match GameSettings.difficulty, and each name is also
## the button name under DifficultyPicker/Options.
const DIFFICULTY_NAMES := ["Story", "Adventure", "Challenge"]
## Where the difficulty picker was opened from decides what Back returns to and
## what a choice continues into.
const PICKER_FROM_MENU := 0
const PICKER_FROM_LEVEL_SELECT := 1
## Text mark on the highlighted difficulty, so the choice does not rely on colour.
const PICKER_MARK := "✓ current"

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

## Announced instead of loading a scene while change_scene_on_navigation is off.
signal navigation_requested(scene_path: String)
## Tests set this to false so a menu press cannot unload their own scene.
var change_scene_on_navigation := true

@onready var title_label: Label = $VBox/Title
@onready var portrait: TextureRect = $VBox/Portrait
@onready var controls_panel: Panel = $ControlsPanel
@onready var binding_rows: GridContainer = $ControlsPanel/Rows
@onready var controls_status: Label = $ControlsPanel/Status
## The shared settings scene; untyped so its own script methods stay callable.
@onready var settings_panel = $SettingsPanel
@onready var level_select_panel: Panel = $LevelSelectPanel
@onready var level_select_rows: VBoxContainer = $LevelSelectPanel/Rows
@onready var picker_panel: Panel = $DifficultyPicker
@onready var picker_options: VBoxContainer = $DifficultyPicker/Options
@onready var story_car: ColorRect = $Story/KidnappingVehicle
@onready var mommy_reaction: ColorRect = $Story/MommyReaction
var _binding_buttons: Dictionary = {}
var _level_preview_frame: Panel
var _level_preview_image: TextureRect
var _level_preview_caption: Label
var _rebinding_action := ""
var _rebinding_device := ""
var _story_animation_time := 0.0
var _picker_source := PICKER_FROM_MENU
var _pending_level_order := 0
var _chosen_difficulty := -1

func _ready() -> void:
	_apply_menu_identity()
	AudioManager.play_menu_music()
	mommy_reaction.color = NPC_CALM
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
	picker_panel.visible = false
	$VBox/Continue.visible = GameState.has_save()
	$VBox/LevelSelect.disabled = not GameState.has_save()
	if GameState.has_save():
		GameState.load_progress()
		_update_continue_label()
	$ControlsPanel/Close.pressed.connect(close_controls)
	$ControlsPanel/Reset.pressed.connect(reset_bindings)
	$LevelSelectPanel/Close.pressed.connect(close_level_select)
	settings_panel.closed.connect(_on_settings_closed)
	_wire_difficulty_picker()
	_build_binding_rows()

func _process(delta: float) -> void:
	if not $Story.visible:
		return
	_story_animation_time += delta
	# Flat stand-in for the old two-frame reaction: Mommy's block warms up as
	# the kidnappers drive off.
	var reaction := clampf(_story_animation_time / 0.65, 0.0, 1.0)
	mommy_reaction.color = NPC_CALM.lerp(NPC_ALARMED, reaction)
	story_car.position.x = 430.0 + clampf((_story_animation_time - 0.8) * 120.0, 0.0, 400.0)
	story_car.visible = story_car.position.x < 820.0

## One button per difficulty plus Back. Neighbours are wired by hand so focus
## moves through the picker in reading order on a keyboard or gamepad too.
func _wire_difficulty_picker() -> void:
	var buttons: Array[Button] = []
	for index in DIFFICULTY_NAMES.size():
		var button := picker_options.get_node(DIFFICULTY_NAMES[index]) as Button
		button.pressed.connect(_on_difficulty_chosen.bind(index))
		buttons.append(button)
	var back := picker_options.get_node("Back") as Button
	back.pressed.connect(close_difficulty_picker)
	buttons.append(back)
	for index in buttons.size():
		var previous := buttons[(index + buttons.size() - 1) % buttons.size()]
		var following := buttons[(index + 1) % buttons.size()]
		buttons[index].focus_neighbor_top = previous.get_path()
		buttons[index].focus_neighbor_bottom = following.get_path()
		buttons[index].focus_previous = previous.get_path()
		buttons[index].focus_next = following.get_path()

## The difficulty the picker opens on: the run's when a save exists, otherwise
## the last one used in Settings.
func current_picker_difficulty() -> int:
	if GameState.has_save():
		return clampi(GameState.difficulty, 0, 2)
	return clampi(GameSettings.difficulty, 0, 2)

## Start Adventure asks for a difficulty first; the story card comes after.
func start_story() -> void:
	_open_difficulty_picker(PICKER_FROM_MENU, 0)

func _show_story() -> void:
	$VBox.visible = false
	controls_panel.visible = false
	settings_panel.visible = false
	_story_animation_time = 0.0
	mommy_reaction.color = NPC_CALM
	story_car.position.x = 430.0
	story_car.visible = true
	$Story.visible = true
	$Story/Begin.grab_focus()

## Shows Story/Adventure/Challenge over whatever menu screen asked for it.
func _open_difficulty_picker(source: int, level_order: int) -> void:
	_picker_source = source
	_pending_level_order = level_order
	$VBox.visible = false
	$Story.visible = false
	controls_panel.visible = false
	settings_panel.visible = false
	level_select_panel.visible = false
	picker_panel.visible = true
	_refresh_picker()
	var current := picker_options.get_node(DIFFICULTY_NAMES[current_picker_difficulty()]) as Button
	current.grab_focus()

## Marks the highlighted difficulty with a check so it reads without colour.
func _refresh_picker() -> void:
	var current := current_picker_difficulty()
	for index in DIFFICULTY_NAMES.size():
		var button := picker_options.get_node(DIFFICULTY_NAMES[index]) as Button
		button.text = DIFFICULTY_NAMES[index]
		if index == current:
			button.text = "%s  %s" % [DIFFICULTY_NAMES[index], PICKER_MARK]

## Back from the picker returns to whichever screen opened it.
func close_difficulty_picker() -> void:
	picker_panel.visible = false
	if _picker_source == PICKER_FROM_LEVEL_SELECT:
		level_select_panel.visible = true
		_focus_first_level_button()
		return
	$VBox.visible = true
	$VBox/Start.grab_focus()

func _on_difficulty_chosen(value: int) -> void:
	_chosen_difficulty = clampi(value, 0, 2)
	GameSettings.set_difficulty(_chosen_difficulty)
	picker_panel.visible = false
	if _picker_source == PICKER_FROM_LEVEL_SELECT:
		_select_level(_pending_level_order)
		return
	_show_story()

## The difficulty this attempt runs on: the picker choice, else the saved one.
func _run_difficulty() -> int:
	if _chosen_difficulty >= 0:
		return _chosen_difficulty
	return clampi(GameSettings.difficulty, 0, 2)

## Applies a difficulty through the existing GameSettings effects and records it
## on the run so the save can restore it.
func _apply_run_difficulty(value: int) -> void:
	var chosen := clampi(value, 0, 2)
	GameSettings.set_difficulty(chosen)
	GameState.difficulty = chosen

## Loads the next scene, or only announces it when a test holds this menu open.
func _leave_menu(scene_path: String) -> void:
	if not change_scene_on_navigation:
		navigation_requested.emit(scene_path)
		return
	get_tree().change_scene_to_file(scene_path)

## Continue names where the run resumes and on which difficulty.
func _update_continue_label() -> void:
	var level_data := LEVEL_CATALOG.get_level(GameState.level)
	var map_name := "Your adventure" if level_data == null else level_data.level_name
	$VBox/Continue.text = "Continue Adventure: %s (%s)" % [
		map_name,
		DIFFICULTY_NAMES[clampi(GameState.difficulty, 0, 2)]
	]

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
	settings_panel.open()
	controls_panel.visible = false
	level_select_panel.visible = false

func close_settings() -> void:
	settings_panel.close()

## The shared settings panel reports Back here so the main menu returns.
func _on_settings_closed() -> void:
	$VBox.visible = true
	$VBox/Settings.grab_focus()

func close_controls() -> void:
	_rebinding_action = ""
	_rebinding_device = ""
	controls_panel.visible = false
	$VBox.visible = true

func reset_bindings() -> void:
	if InputSettings.reset_bindings():
		_rebinding_action = ""
		_rebinding_device = ""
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
	_build_level_preview()
	# The list gives up the right half of the panel to the large preview.
	level_select_rows.position = Vector2(28.0, 80.0)
	level_select_rows.size = Vector2(372.0, 440.0)
	level_select_rows.add_theme_constant_override("separation", 4)
	for child in level_select_rows.get_children():
		child.queue_free()
	var levels := LEVEL_CATALOG.all_levels()
	for level_data in levels:
		level_select_rows.add_child(_build_level_row(level_data))
	if not levels.is_empty():
		_show_level_preview(levels[0])
	_focus_first_level_button()


## One level row: hero art thumbnail beside the level name.
func _build_level_row(level_data: LevelData) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(372.0, 66.0)
	button.text = level_data.level_name
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.expand_icon = true
	button.icon_max_width = 104
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var hero_path := _level_hero_path(level_data)
	if not hero_path.is_empty():
		button.icon = load(hero_path) as Texture2D
	button.disabled = not GameState.can_access_level(level_data.level_order)
	# Locked rows keep their art, darkened, beside the disabled button look.
	button.add_theme_color_override("icon_disabled_color", Color(0.34, 0.36, 0.4, 0.85))
	button.add_theme_color_override("icon_normal_color", Color.WHITE)
	button.focus_entered.connect(_show_level_preview.bind(level_data))
	button.pressed.connect(
		_open_difficulty_picker.bind(PICKER_FROM_LEVEL_SELECT, level_data.level_order)
	)
	return button


func _level_hero_path(level_data: LevelData) -> String:
	if level_data == null:
		return ""
	if not level_data.area_backdrop_path.is_empty():
		return level_data.area_backdrop_path
	if not level_data.background_paths.is_empty():
		return level_data.background_paths[0]
	return ""


## The big picture beside the list. Built once in code so the scene keeps only
## the list and the Back button; it follows whichever row has focus.
func _build_level_preview() -> void:
	if is_instance_valid(_level_preview_frame):
		return
	_level_preview_frame = Panel.new()
	_level_preview_frame.name = "Preview"
	_level_preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_preview_frame.position = Vector2(418.0, 80.0)
	_level_preview_frame.size = Vector2(334.0, 190.0)
	_level_preview_frame.add_theme_stylebox_override("panel", UiTheme.panel_style())
	level_select_panel.add_child(_level_preview_frame)
	_level_preview_image = TextureRect.new()
	_level_preview_image.name = "Image"
	_level_preview_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_level_preview_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_level_preview_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_level_preview_image.clip_contents = true
	_level_preview_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_preview_image.position = Vector2(12.0, 12.0)
	_level_preview_image.size = Vector2(310.0, 166.0)
	_level_preview_frame.add_child(_level_preview_image)
	_level_preview_caption = Label.new()
	_level_preview_caption.name = "Caption"
	_level_preview_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level_preview_caption.position = Vector2(418.0, 278.0)
	_level_preview_caption.size = Vector2(334.0, 64.0)
	_level_preview_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_preview_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_level_preview_caption.add_theme_font_override("font", UiTheme.title_font())
	_level_preview_caption.add_theme_font_size_override("font_size", 20)
	_level_preview_caption.add_theme_color_override("font_color", UiTheme.GOLD)
	level_select_panel.add_child(_level_preview_caption)


func _show_level_preview(level_data: LevelData) -> void:
	if not is_instance_valid(_level_preview_image):
		return
	var hero_path := _level_hero_path(level_data)
	_level_preview_image.texture = (
		load(hero_path) as Texture2D if not hero_path.is_empty() else null
	)
	var unlocked := GameState.can_access_level(level_data.level_order)
	_level_preview_image.modulate = (
		Color.WHITE if unlocked else Color(0.42, 0.45, 0.5, 1.0)
	)
	_level_preview_image.visible = _level_preview_image.texture != null
	_level_preview_caption.text = "%d. %s%s" % [
		level_data.level_order,
		level_data.level_name,
		"" if unlocked else "\nLocked"
	]


func close_level_select() -> void:
	level_select_panel.visible = false
	$VBox.visible = true


## Returns keyboard/gamepad focus to the map list after the picker is dismissed.
func _focus_first_level_button() -> void:
	for child in level_select_rows.get_children():
		var button := child as Button
		if is_instance_valid(button) and not button.disabled:
			button.grab_focus()
			return
	$LevelSelectPanel/Close.grab_focus()


## The chosen map only loads once the picker has set the run's difficulty.
func _select_level(level_order: int) -> void:
	if not GameState.can_access_level(level_order):
		return
	GameState.level = level_order
	GameState.checkpoint = level_order
	GameState.checkpoint_position = 110.0
	GameState.hearts = GameState.max_hearts
	GameState.begin_level_stats(level_order, true)
	_apply_run_difficulty(_run_difficulty())
	GameState.save_progress()
	_leave_menu("res://gameplay.tscn")

func begin_adventure() -> void:
	GameState.reset_game()
	# reset_game() wipes the save, so the run's difficulty is written after it.
	_apply_run_difficulty(_run_difficulty())
	_leave_menu("res://gameplay.tscn")

func continue_adventure() -> void:
	if not GameState.load_progress():
		push_error("Could not load saved progress to continue the adventure.")
		return
	# The saved difficulty wins; a save without the key already fell back to the
	# current GameSettings value while loading.
	_apply_run_difficulty(GameState.difficulty)
	GameState.save_progress()
	_leave_menu("res://gameplay.tscn")


# --- Menu identity -----------------------------------------------------------
# The visual layer only: palette, fonts, rounded panels, bordered buttons and
# the painted forest. None of it changes what the menu does.

var _compact_styles: Dictionary = {}


func _apply_menu_identity() -> void:
	theme = UiTheme.menu_theme()
	var logo := load(LOGO_PATH) as Texture2D
	if logo != null and is_instance_valid(portrait):
		portrait.texture = logo
	var menu_column := $VBox as VBoxContainer
	menu_column.add_theme_constant_override("separation", 15)
	for label in [title_label, $VBox/Tagline as Label]:
		label.add_theme_color_override("font_outline_color", UiTheme.NIGHT)
		label.add_theme_constant_override("outline_size", 6)
	$VBox/Tagline.add_theme_color_override(
		"font_color", Color(UiTheme.CREAM.r, UiTheme.CREAM.g, UiTheme.CREAM.b, 0.82)
	)
	# The painted forest replaces the flat block behind everything.
	var flat_backdrop := get_node_or_null("Backdrop") as ColorRect
	if is_instance_valid(flat_backdrop):
		flat_backdrop.visible = false
	for panel in [controls_panel, level_select_panel, picker_panel]:
		if is_instance_valid(panel):
			panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	for panel in [$Story as Panel, settings_panel as Panel]:
		if is_instance_valid(panel):
			panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	_style_heading(title_label, 44)
	for path in ["Story/Title", "ControlsPanel/Title", "LevelSelectPanel/Title", "DifficultyPicker/Title"]:
		var heading := get_node_or_null(path) as Label
		if is_instance_valid(heading):
			_style_heading(heading, 28 if path.begins_with("Level") or path.begins_with("Difficulty") else 30)
	for button_name in ["Start", "Continue", "LevelSelect", "Controls", "Settings"]:
		_style_button($VBox.get_node_or_null(button_name) as Button)
	for button_path in [
		"Story/Begin",
		"ControlsPanel/Reset",
		"ControlsPanel/Close",
		"LevelSelectPanel/Close",
		"DifficultyPicker/Options/Story",
		"DifficultyPicker/Options/Adventure",
		"DifficultyPicker/Options/Challenge",
		"DifficultyPicker/Options/Back",
	]:
		_style_button(get_node_or_null(button_path) as Button)
	var settings_close := settings_panel.get_node_or_null("Close") as Button
	if is_instance_valid(settings_close):
		_style_button(settings_close)


func _style_heading(label: Label, font_size: int) -> void:
	if not is_instance_valid(label):
		return
	label.add_theme_font_override("font", UiTheme.title_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", UiTheme.GOLD)


func _style_button(button: Button, compact: bool = false) -> void:
	if not is_instance_valid(button):
		return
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
