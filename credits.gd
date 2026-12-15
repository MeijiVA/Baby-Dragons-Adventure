extends Control


func _ready() -> void:
	$Panel/Back.pressed.connect(_return_to_menu)


func _return_to_menu() -> void:
	GameState.paused = false
	get_tree().change_scene_to_file("res://menu.tscn")
