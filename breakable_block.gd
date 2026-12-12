extends StaticBody2D

var _destroyed := false


func take_hit() -> void:
	if _destroyed:
		return
	_destroyed = true
	queue_free()
