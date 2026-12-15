extends RefCounted
class_name LevelCatalog

const LEVEL_RESOURCES: Array[Resource] = [
	preload("res://levels/level_1.tres"),
	preload("res://levels/level_2.tres"),
	preload("res://levels/level_3.tres"),
	preload("res://levels/level_4.tres"),
	preload("res://levels/level_5.tres"),
	preload("res://levels/level_6.tres")
]


static func all_levels() -> Array[LevelData]:
	var levels: Array[LevelData] = []
	for resource in LEVEL_RESOURCES:
		var level := resource as LevelData
		if level == null:
			push_error("A level catalog resource is not a LevelData resource.")
			continue
		levels.append(level)
	return levels


static func get_level(level_order: int) -> LevelData:
	for level in all_levels():
		if level.level_order == level_order:
			return level
	return null
