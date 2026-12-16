extends Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(36, 40)


func _draw() -> void:
	var gold := UiTheme.GOLD
	draw_arc(Vector2(18, 16), 9, PI, TAU, 16, gold, 3.0, true)
	draw_rect(Rect2(5, 16, 26, 20), gold, true)
	draw_circle(Vector2(18, 26), 2.4, UiTheme.NIGHT)
