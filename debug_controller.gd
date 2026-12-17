extends Node

var gameplay: Node2D
var player: CharacterBody2D
var debug_mode := false
var debug_invulnerable := false
var debug_flight := false
var debug_enemy_variant := 1
var debug_layer: CanvasLayer
var debug_panel: Panel
var debug_label: Label


func setup(owner: Node2D) -> void:
	gameplay = owner
	player = owner.get_node("Player") as CharacterBody2D
	if not OS.is_debug_build():
		return
	debug_layer = CanvasLayer.new()
	debug_layer.layer = 100
	gameplay.add_child(debug_layer)
	debug_panel = Panel.new()
	debug_panel.position = Vector2(20.0, 100.0)
	debug_panel.size = Vector2(460.0, 310.0)
	debug_panel.visible = false
	UiTheme.apply_pixel_ui(debug_panel)
	UiTheme.style_panel(debug_panel)
	debug_layer.add_child(debug_panel)
	debug_label = Label.new()
	debug_label.position = Vector2(14.0, 10.0)
	debug_label.size = Vector2(432.0, 290.0)
	debug_label.add_theme_font_size_override("font_size", 18)
	debug_label.add_theme_color_override("font_color", UiTheme.CREAM)
	debug_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	debug_panel.add_child(debug_label)
	_update_debug_label()


func handle_input(event: InputEvent) -> bool:
	if not OS.is_debug_build():
		return false
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return false
	var key_event := event as InputEventKey
	var keycode: int = key_event.keycode
	if keycode == KEY_F1:
		_toggle_debug_mode()
		return true
	if not debug_mode:
		return false
	match keycode:
		KEY_F2:
			_spawn_enemy()
		KEY_F3:
			debug_enemy_variant = debug_enemy_variant % 5 + 1
			_update_debug_label()
		KEY_F4:
			_toggle_flight()
		KEY_F5:
			_grant_coins(10)
		KEY_F6:
			_grant_coins(50)
		KEY_F7:
			_grant_coins(100)
		KEY_F8:
			player.global_position = gameplay.get_global_mouse_position()
		KEY_F9:
			_toggle_invulnerable()
		KEY_F10:
			gameplay.kill_all_entities()
			_clear_debug_objects()
		KEY_F11:
			_spawn_boss()
		KEY_F12:
			gameplay.get_tree().reload_current_scene()
		_:
			return false
	return true


func _toggle_debug_mode() -> void:
	debug_mode = not debug_mode
	debug_panel.visible = debug_mode
	if not debug_mode:
		debug_invulnerable = false
		debug_flight = false
		player.set_debug_invulnerable(false)
		player.set_debug_flight(false)
	_update_debug_label()


func _toggle_invulnerable() -> void:
	debug_invulnerable = not debug_invulnerable
	player.set_debug_invulnerable(debug_invulnerable)
	_update_debug_label()


func _toggle_flight() -> void:
	debug_flight = not debug_flight
	player.set_debug_flight(debug_flight)
	_update_debug_label()


func _update_debug_label() -> void:
	if debug_label == null:
		return
	debug_label.text = "DEBUG MODE - F1 Close\n"
	debug_label.text += "F2 Spawn enemy (variant %d/5)\n" % debug_enemy_variant
	debug_label.text += "F3 Cycle enemy variant (now %d/5)\n" % debug_enemy_variant
	debug_label.text += "F4 Flight: %s\n" % ("ON" if debug_flight else "OFF")
	debug_label.text += "Flight: arrows to fly\n"
	debug_label.text += "F5 +10 coins   (coins %d)\n" % GameState.coins
	debug_label.text += "F6 +50 coins\n"
	debug_label.text += "F7 +100 coins\n"
	debug_label.text += "F8 Teleport to cursor\n"
	debug_label.text += "F9 Immunity: %s\n" % ("ON" if debug_invulnerable else "OFF")
	debug_label.text += "F10 Kill all enemies (counts)\n"
	debug_label.text += "F11 Spawn Dragon Lady\n"
	debug_label.text += "F12 Reload current level"


## Debug coin grant so shop and gear states can be exercised quickly.
func _grant_coins(amount: int) -> void:
	GameState.coins += amount
	_update_debug_label()


func _spawn_enemy() -> void:
	var mouse_position := gameplay.get_global_mouse_position()
	var hp := 3 if debug_enemy_variant < 3 else 5
	gameplay.spawn_enemy(
		Vector2(mouse_position.x, mouse_position.y - 48.0),
		hp,
		false,
		debug_enemy_variant,
		false,
		true
	)


func _spawn_boss() -> void:
	var mouse_position := gameplay.get_global_mouse_position()
	gameplay.spawn_enemy(
		Vector2(mouse_position.x, mouse_position.y - 48.0),
		10,
		true,
		0,
		false,
		true
	)


func _spawn_static_platform() -> void:
	var mouse_position := gameplay.get_global_mouse_position()
	var platform: StaticBody2D = gameplay.add_platform(
		mouse_position.x,
		mouse_position.y,
		320.0,
		48.0,
		Color(0.82, 0.76, 0.64)
	)
	platform.add_to_group("debug_spawned")


func _spawn_moving_platform() -> void:
	var mouse_position := gameplay.get_global_mouse_position()
	var platform: AnimatableBody2D = gameplay.add_moving_platform(
		mouse_position.x,
		mouse_position.y,
		320.0,
		48.0,
		Color(0.82, 0.76, 0.64),
		Vector2(0.0, -1.0),
		72.0,
		2.8,
		0.0
	)
	platform.add_to_group("debug_spawned")


func _spawn_breakable_block() -> void:
	var mouse_position := gameplay.get_global_mouse_position()
	var block: StaticBody2D = gameplay.add_route_obstacle(
		mouse_position.x,
		mouse_position.y
	)
	block.add_to_group("debug_spawned")


func _clear_debug_objects() -> void:
	for debug_object in gameplay.get_tree().get_nodes_in_group("debug_spawned"):
		debug_object.queue_free()
