extends Area2D


func take_hit(damage: int = 1, from_melee: bool = false) -> void:
	var enemy := get_parent()
	if is_instance_valid(enemy) and enemy.has_method("take_hit"):
		enemy.take_hit(damage, from_melee)
