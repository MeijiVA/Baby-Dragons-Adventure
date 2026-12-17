extends CanvasLayer

const BASE_BUTTON_SIZE := 96.0


func _ready() -> void:
	visible = OS.has_feature("android") or DisplayServer.is_touchscreen_available()
	if not visible:
		return
	_create_action_button("move_left", "←", Vector2.ZERO)
	_create_action_button("move_right", "→", Vector2.ZERO)
	_create_action_button("aim_up", "Aim ↑", Vector2.ZERO)
	_create_action_button("jump", "Jump\nGlide", Vector2.ZERO)
	_create_action_button("run", "Run", Vector2.ZERO)
	_create_action_button("shoot", "Milk", Vector2.ZERO)
	_create_action_button("dash", "Dash", Vector2.ZERO)
	_create_action_button("interact", "Interact", Vector2.ZERO)
	_create_action_button("drop_down", "Aim ↓\nDrop", Vector2.ZERO)
	_create_action_button("melee", "Hit", Vector2.ZERO)
	_create_action_button("crouch", "Duck", Vector2.ZERO)
	_create_pause_button(Vector2.ZERO)
	_layout()
	get_viewport().size_changed.connect(_layout)


## Positions are recomputed on every resize so the pad stays inside the
## viewport at every window size and aspect ratio.
func _layout() -> void:
	var button_size := BASE_BUTTON_SIZE * GameSettings.touch_sensitivity
	var visible_rect := get_viewport().get_visible_rect()
	var left := visible_rect.position.x + 24.0
	var bottom := visible_rect.position.y + visible_rect.size.y - button_size - 24.0
	var right := visible_rect.position.x + visible_rect.size.x - button_size - 24.0
	for child in get_children():
		var button := child as Button
		if not is_instance_valid(button):
			continue
		if bool(button.get_meta("touch_pause", false)):
			button.size = Vector2(button_size, 64.0)
			button.position = Vector2(right, 24.0)
			continue
		var action := str(button.get_meta("touch_action", ""))
		if action.is_empty():
			continue
		button.size = Vector2(button_size, button_size)
		button.position = _button_position(action, button_size, left, right, bottom)


func _button_position(
	action: String,
	button_size: float,
	left: float,
	right: float,
	bottom: float
) -> Vector2:
	match action:
		"move_left":
			return Vector2(left, bottom)
		"move_right":
			return Vector2(left + button_size + 12.0, bottom)
		"aim_up":
			return Vector2(right - 144.0, bottom - button_size * 3.0 - 36.0)
		"jump":
			return Vector2(right - 252.0, bottom)
		"run":
			return Vector2(right - 252.0, bottom - button_size - 12.0)
		"shoot":
			return Vector2(right - 144.0, bottom)
		"dash":
			return Vector2(right, bottom)
		"interact":
			return Vector2(right - 144.0, bottom - button_size - 12.0)
		"drop_down":
			return Vector2(right - 252.0, bottom - button_size * 2.0 - 24.0)
		"melee":
			return Vector2(right - 144.0, bottom - button_size * 2.0 - 24.0)
		"crouch":
			return Vector2(right, bottom - button_size * 2.0 - 24.0)
	return Vector2.ZERO


func _create_action_button(action: String, label: String, position: Vector2) -> Button:
	var button := Button.new()
	button.name = "ActionButton_%s" % action
	button.text = label
	button.position = position
	button.size = Vector2(
		BASE_BUTTON_SIZE * GameSettings.touch_sensitivity,
		BASE_BUTTON_SIZE * GameSettings.touch_sensitivity
	)
	button.modulate.a = 0.78
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)
	UiTheme.apply_pixel_ui(button)
	button.set_meta("touch_action", action)
	button.button_down.connect(_on_action_pressed.bind(action))
	button.button_up.connect(_on_action_released.bind(action))
	add_child(button)
	return button


func _create_pause_button(position: Vector2) -> void:
	var button := Button.new()
	button.text = "Pause"
	button.position = position
	button.size = Vector2(BASE_BUTTON_SIZE * GameSettings.touch_sensitivity, 64.0)
	button.modulate.a = 0.78
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	UiTheme.apply_pixel_ui(button)
	button.set_meta("touch_pause", true)
	button.pressed.connect(_on_pause_pressed)
	add_child(button)


func _on_action_pressed(action: String) -> void:
	Input.action_press(action)


func _on_action_released(action: String) -> void:
	Input.action_release(action)


func _on_pause_pressed() -> void:
	var gameplay := get_parent()
	if gameplay and gameplay.has_method("_on_touch_pause"):
		gameplay._on_touch_pause()
