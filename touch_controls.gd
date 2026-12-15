extends CanvasLayer

const BASE_BUTTON_SIZE := 96.0


func _ready() -> void:
	visible = OS.has_feature("android") or DisplayServer.is_touchscreen_available()
	if not visible:
		return
	var button_size := BASE_BUTTON_SIZE * GameSettings.touch_sensitivity
	var visible_rect := get_viewport().get_visible_rect()
	var left := visible_rect.position.x + 24.0
	var bottom := visible_rect.position.y + visible_rect.size.y - button_size - 24.0
	var right := visible_rect.position.x + visible_rect.size.x - button_size - 24.0
	_create_action_button("move_left", "←", Vector2(left, bottom))
	_create_action_button("move_right", "→", Vector2(left + button_size + 12.0, bottom))
	_create_action_button(
		"aim_up",
		"Aim ↑",
		Vector2(right - 144.0, bottom - button_size * 3.0 - 36.0)
	)
	_create_action_button("jump", "Jump\nGlide", Vector2(right - 252.0, bottom))
	_create_action_button("run", "Run", Vector2(right - 252.0, bottom - button_size - 12.0))
	_create_action_button("shoot", "Milk", Vector2(right - 144.0, bottom))
	_create_action_button("dash", "Dash", Vector2(right, bottom))
	_create_action_button("interact", "E", Vector2(right - 144.0, bottom - button_size - 12.0))
	_create_action_button(
		"drop_down",
		"Aim ↓\nDrop",
		Vector2(right - 252.0, bottom - button_size * 2.0 - 24.0)
	)
	_create_action_button("melee", "Hit", Vector2(right - 144.0, bottom - button_size * 2.0 - 24.0))
	_create_action_button("crouch", "Duck", Vector2(right, bottom - button_size * 2.0 - 24.0))
	_create_pause_button(Vector2(right, 24.0))


func _create_action_button(action: String, label: String, position: Vector2) -> Button:
	var button := Button.new()
	button.name = "ActionButton_%s" % action
	button.text = label
	button.position = position
	button.size = Vector2(BASE_BUTTON_SIZE * GameSettings.touch_sensitivity, BASE_BUTTON_SIZE * GameSettings.touch_sensitivity)
	button.modulate.a = 0.72
	button.focus_mode = Control.FOCUS_NONE
	button.button_down.connect(_on_action_pressed.bind(action))
	button.button_up.connect(_on_action_released.bind(action))
	add_child(button)
	return button


func _create_pause_button(position: Vector2) -> void:
	var button := Button.new()
	button.text = "Pause"
	button.position = position
	button.size = Vector2(BASE_BUTTON_SIZE * GameSettings.touch_sensitivity, 64.0)
	button.modulate.a = 0.72
	button.focus_mode = Control.FOCUS_NONE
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
