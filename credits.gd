extends Control


func _ready() -> void:
	UiTheme.apply_pixel_ui(self)
	UiTheme.style_panel($Panel as Control)
	UiTheme.style_heading($Panel/Title as Label, 34)
	UiTheme.style_button($Panel/Back as Button)
	$Panel/Back.pressed.connect(_return_to_menu)


func _return_to_menu() -> void:
	GameState.paused = false
	get_tree().change_scene_to_file("res://menu.tscn")
