extends Control
## The gear screen. One row per slot, one button per item, plus Back.
## Built in code so the scene file stays trivial to keep in sync with UiTheme.

signal closed

const SLOT_LABELS := {
	&"boots": "BOOTS",
	&"body": "BODY",
	&"weapon": "WEAPON CHARM",
}

const ITEM_LABELS := {
	&"boots": "Double Jump",
	&"dash_boost": "Dash",
	&"wing_boost": "Wings",
	&"wall_grips": "Wall Grips",
	&"charged_melee": "Claw Charge",
	&"multi_shot": "Bottle Charge",
}

var _was_paused := false
var _buttons: Dictionary = {}
var _back: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UiTheme.menu_theme()
	_was_paused = GameState.paused
	GameState.paused = true
	_build()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.07, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(720.0, 520.0)
	panel.size = Vector2(720.0, 520.0)
	panel.position = -panel.size * 0.5
	add_child(panel)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 36.0
	column.offset_right = -36.0
	column.offset_top = 28.0
	column.offset_bottom = -28.0
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	var title := Label.new()
	title.text = "Gear"
	title.add_theme_font_override("font", UiTheme.title_font())
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	var hint := Label.new()
	hint.text = "Two items per slot. Equipping one stands the other down."
	hint.add_theme_color_override("font_color", UiTheme.CREAM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)

	for slot in [&"boots", &"body", &"weapon"]:
		column.add_child(_build_row(slot))

	_back = Button.new()
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(220.0, 54.0)
	_apply_button_style(_back)
	_back.pressed.connect(close)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_back)

	var first_slot: Array = GameState.GEAR_SLOTS[&"boots"]
	var first_button := _buttons.get(first_slot[0]) as Button
	if is_instance_valid(first_button) and first_button.visible:
		first_button.grab_focus()
	else:
		_back.grab_focus()


func _build_row(slot: StringName) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var label := Label.new()
	label.text = SLOT_LABELS.get(slot, String(slot))
	label.custom_minimum_size = Vector2(200.0, 48.0)
	label.add_theme_color_override("font_color", UiTheme.GOLD)
	row.add_child(label)

	for item_id in GameState.GEAR_SLOTS[slot]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(220.0, 48.0)
		button.pressed.connect(_on_item_pressed.bind(slot, item_id))
		_apply_button_style(button)
		row.add_child(button)
		_buttons[item_id] = button
		_refresh_item(slot, item_id)
	return row


func _apply_button_style(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, UiTheme.button_style(state))
	button.add_theme_color_override("font_color", UiTheme.CREAM)
	button.add_theme_color_override("font_hover_color", UiTheme.GOLD)
	button.add_theme_color_override("font_disabled_color", UiTheme.LOCKED)


func _refresh_item(slot: StringName, item_id: StringName) -> void:
	var button := _buttons.get(item_id) as Button
	if not is_instance_valid(button):
		return
	var owned := GameState.owns_gear_item(item_id)
	var equipped := GameState.equipped_in(slot) == item_id
	button.text = ITEM_LABELS.get(item_id, String(item_id))
	if equipped:
		button.text += "   ✓ equipped"
	elif owned:
		button.text += "   equipped? tap"
	else:
		button.text += "   (buy in shop)"
	button.disabled = not owned


func _on_item_pressed(slot: StringName, item_id: StringName) -> void:
	if GameState.equip(slot, item_id):
		GameState.save_progress()
	for other in GameState.GEAR_SLOTS[slot]:
		_refresh_item(slot, other)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("gear") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	GameState.paused = _was_paused
	closed.emit()
	queue_free()
