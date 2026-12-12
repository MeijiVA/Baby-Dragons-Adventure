extends Node2D

const MOVING_PLATFORM_SCRIPT := preload("res://moving_platform.gd")
const BREAKABLE_BLOCK_SCRIPT := preload("res://breakable_block.gd")
const PLATFORM_ARTS := [
	preload("res://assets/backgrounds/areas/forest_grass_earth.png"),
	preload("res://assets/backgrounds/areas/village_grass_earth.png"),
	preload("res://assets/backgrounds/areas/mountain_stone_earth.png"),
	preload("res://assets/backgrounds/areas/prison_stone_floor.png")
]
const THORN_ART := preload("res://assets/backgrounds/forest_thorns.png")

var gameplay: Node2D


func setup(owner: Node2D) -> void:
	gameplay = owner


func build_platform_route(end_x: float) -> void:
	var set_piece_sections := [
		int(float(end_x) / 1440.0 * 0.25),
		int(float(end_x) / 1440.0 * 0.50),
		int(float(end_x) / 1440.0 * 0.75)
	]
	var x := 0.0
	var section := 0
	while x < end_x + 700:
		var width := 1440.0
		var height_y: float = route_surface_y(x + width * 0.5)
		var ground_tint := _ground_tint()
		add_platform(x + width * 0.5, height_y, width, 144.0, ground_tint)
		if section % 2 == 1:
			add_platform(x + 720.0, height_y - 70.0, 440.0, 64.0, ground_tint)
		if section in set_piece_sections:
			_add_authored_set_piece(set_piece_sections.find(section), x, height_y)
		var obstacle_interval := 3 if GameState.level < 3 else (2 if GameState.level == 3 else 4)
		if section % obstacle_interval == 2:
			add_route_obstacle(x + 940.0, height_y)
		x += 1440.0
		section += 1


func _add_authored_set_piece(piece_index: int, x: float, surface_y: float) -> void:
	var ground_tint := _ground_tint()
	match piece_index:
		0:
			add_platform(x + 360.0, surface_y - 150.0, 220.0, 64.0, ground_tint)
			add_moving_platform(
				x + 760.0,
				surface_y - 112.0,
				180.0,
				40.0,
				ground_tint,
				Vector2(0.0, -1.0),
				66.0,
				2.6,
				0.2
			)
			add_route_obstacle(x + 1140.0, surface_y)
		1:
			add_platform(x + 280.0, surface_y - 100.0, 200.0, 64.0, ground_tint)
			add_platform(x + 660.0, surface_y - 170.0, 220.0, 64.0, ground_tint)
			add_moving_platform(
				x + 1040.0,
				surface_y - 125.0,
				180.0,
				40.0,
				ground_tint,
				Vector2(0.0, -1.0),
				72.0,
				2.8,
				0.8
			)
		2:
			add_moving_platform(
				x + 340.0,
				surface_y - 95.0,
				180.0,
				40.0,
				ground_tint,
				Vector2(0.0, -1.0),
				58.0,
				2.4,
				1.4
			)
			add_moving_platform(
				x + 760.0,
				surface_y - 155.0,
				180.0,
				40.0,
				ground_tint,
				Vector2(0.0, -1.0),
				82.0,
				3.0,
				2.1
			)
			add_platform(x + 1120.0, surface_y - 95.0, 220.0, 64.0, ground_tint)


func route_surface_y(world_x: float) -> float:
	var section := int(world_x / 1440.0)
	if GameState.level == 3:
		return maxf(522.0, 650.0 - float(section) * 8.0)
	var profile := [650.0, 650.0, 638.0, 626.0, 650.0, 614.0, 638.0, 650.0]
	if GameState.level == 2:
		profile = [650.0, 626.0, 650.0, 610.0, 638.0, 650.0, 614.0, 638.0]
	elif GameState.level == 4:
		profile = [650.0, 638.0, 626.0, 638.0, 650.0, 650.0, 638.0, 626.0]
	return profile[section % profile.size()]


func add_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	tint: Color
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(center_x, top_y + height * 0.5)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	body.add_child(collision)
	body.add_child(_make_platform_visual(width, height, tint))
	add_child(body)
	return body


func build_boss_arena(center_x: float, ground_y: float) -> void:
	var tint := Color(0.78, 0.76, 0.88, 1.0)
	add_one_way_platform(center_x, ground_y - 150.0, 620.0, 32.0, tint)
	add_one_way_platform(center_x, ground_y - 300.0, 440.0, 32.0, tint)


func add_one_way_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	tint: Color
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(center_x, top_y + height * 0.5)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	collision.one_way_collision = true
	collision.one_way_collision_margin = 4.0
	body.add_child(collision)
	body.add_child(_make_platform_visual(width, height, tint))
	add_child(body)
	return body


func add_moving_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	tint: Color,
	axis: Vector2,
	amplitude: float,
	period: float,
	phase: float
) -> AnimatableBody2D:
	var platform = AnimatableBody2D.new()
	platform.set_script(MOVING_PLATFORM_SCRIPT)
	platform.position = Vector2(center_x, top_y + height * 0.5)
	platform.sync_to_physics = true
	platform.set("motion_axis", axis)
	platform.set("amplitude", amplitude)
	platform.set("period", period)
	platform.set("phase", phase)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	collision.one_way_collision = true
	collision.one_way_collision_margin = 4.0
	platform.add_child(collision)
	platform.add_child(_make_platform_visual(width, height, tint))
	add_child(platform)
	return platform


func _make_platform_visual(width: float, height: float, tint: Color) -> Sprite2D:
	var platform_art: Texture2D = PLATFORM_ARTS[GameState.level - 1] as Texture2D
	var visual := Sprite2D.new()
	visual.texture = platform_art
	visual.region_enabled = true
	visual.region_rect = Rect2(0, 235, platform_art.get_width(), 360)
	visual.scale = Vector2(width / platform_art.get_width(), height / 360.0)
	visual.modulate = tint
	visual.position.y = -14.0
	visual.z_index = -1
	return visual


func add_route_obstacle(x: float, y: float) -> StaticBody2D:
	if gameplay.is_obstruction_blocked(x):
		return null
	var block := StaticBody2D.new()
	block.set_script(BREAKABLE_BLOCK_SCRIPT)
	block.position = Vector2(x, y - 68)
	block.add_to_group("route_obstacles")
	block.collision_layer = 3
	block.collision_mask = 0
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(84, 136)
	collision.shape = shape
	block.add_child(collision)
	var visual := ColorRect.new()
	visual.position = Vector2(-42, -68)
	visual.size = Vector2(84, 136)
	visual.color = Color(0.34, 0.29, 0.25)
	block.add_child(visual)
	add_child(block)
	return block


func add_level_marker(x: float, text: String) -> void:
	var sign := Label.new()
	sign.text = text
	sign.position = Vector2(x, 405)
	sign.add_theme_font_size_override("font_size", 21)
	sign.add_theme_color_override("font_color", Color(1.0, 0.94, 0.75))
	add_child(sign)


func add_goal_pole() -> void:
	var pole := ColorRect.new()
	pole.position = Vector2(-6.0, -260.0)
	pole.size = Vector2(12.0, 260.0)
	pole.color = Color(0.76, 0.54, 0.23, 1.0)
	var goal := gameplay.get_node("Goal") as Marker2D
	goal.add_child(pole)
	var flag := Polygon2D.new()
	flag.polygon = PackedVector2Array([
		Vector2(6.0, -250.0),
		Vector2(116.0, -220.0),
		Vector2(6.0, -190.0)
	])
	flag.color = Color(0.94, 0.35, 0.18, 1.0)
	goal.add_child(flag)


func spawn_route_hazards() -> void:
	var count := _hazard_count()
	var level_length := float(gameplay.get("level_length"))
	for i in range(count):
		var hazard_x := 1250 + i * int((level_length - 1800) / max(1, count - 1))
		spawn_hazard(hazard_x, route_surface_y(hazard_x))


func spawn_hazard(x: float, y: float) -> void:
	var hazard := Area2D.new()
	hazard.add_to_group("spike_hazards")
	hazard.position = Vector2(x, y)
	hazard.collision_layer = 0
	hazard.collision_mask = 1
	var warning_glow := Polygon2D.new()
	var glow_points := PackedVector2Array()
	for point_index in range(16):
		var angle := TAU * float(point_index) / 16.0
		glow_points.append(Vector2(cos(angle) * 49.0, sin(angle) * 11.0))
	warning_glow.polygon = glow_points
	warning_glow.position = Vector2(0, -4)
	warning_glow.color = Color(1.0, 0.24, 0.05, 0.62)
	warning_glow.z_index = 0
	hazard.add_child(warning_glow)
	var visual := Sprite2D.new()
	visual.texture = THORN_ART
	visual.region_enabled = true
	visual.region_rect = Rect2(460, 45, 620, 840)
	visual.scale = Vector2(0.12, 0.12)
	visual.position.y = -35.5
	visual.z_index = 1
	hazard.add_child(visual)
	var warning_sign := Node2D.new()
	warning_sign.position = Vector2(0, -126)
	warning_sign.z_index = 2
	var sign_border := Polygon2D.new()
	sign_border.polygon = PackedVector2Array([Vector2(0, -22), Vector2(25, 18), Vector2(-25, 18)])
	sign_border.color = Color(0.47, 0.07, 0.04, 1.0)
	warning_sign.add_child(sign_border)
	var sign_face := Polygon2D.new()
	sign_face.polygon = PackedVector2Array([Vector2(0, -16), Vector2(18, 13), Vector2(-18, 13)])
	sign_face.color = Color(1.0, 0.78, 0.08, 1.0)
	warning_sign.add_child(sign_face)
	var warning_mark := Label.new()
	warning_mark.text = "!"
	warning_mark.position = Vector2(-10, -8)
	warning_mark.size = Vector2(20, 26)
	warning_mark.add_theme_font_size_override("font_size", 22)
	warning_mark.add_theme_color_override("font_color", Color(0.28, 0.06, 0.03, 1.0))
	warning_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warning_sign.add_child(warning_mark)
	hazard.add_child(warning_sign)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(64, 50)
	collision.position.y = -25.0
	collision.shape = shape
	hazard.add_child(collision)
	hazard.body_entered.connect(_on_hazard_body)
	var actors := gameplay.get_node("Actors") as Node2D
	actors.add_child(hazard)


func _on_hazard_body(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("hit_by_hazard"):
		body.hit_by_hazard()


func find_nearest_safe_position(origin: Vector2) -> Vector2:
	var level_length := float(gameplay.get("level_length"))
	var checkpoint_x := float(gameplay.get("checkpoint_x"))
	var search_origin := clampf(origin.x, 80.0, level_length - 80.0)
	var gap_interval := _gap_interval()
	var gap_width := _gap_width()
	for radius in range(0, 2401, 24):
		for direction in [-1, 1]:
			if radius == 0 and direction > 0:
				continue
			var candidate_x := clampf(search_origin + float(direction * radius), 80.0, level_length - 80.0)
			if _is_safe_route_position(candidate_x, gap_interval, gap_width):
				return Vector2(candidate_x, route_surface_y(candidate_x) + 2.0)
	return Vector2(checkpoint_x, route_surface_y(checkpoint_x) + 2.0)


func _is_safe_route_position(world_x: float, gap_interval: int, gap_width: float) -> bool:
	var section := int(world_x / 1440.0)
	var section_offset := fposmod(world_x, 1440.0)
	if section > 0 and section % gap_interval == 0 and section_offset > 1440.0 - gap_width - 64.0:
		return false
	for hazard in get_tree().get_nodes_in_group("spike_hazards"):
		if absf((hazard as Node2D).global_position.x - world_x) < 140.0:
			return false
	for obstacle in get_tree().get_nodes_in_group("route_obstacles"):
		if absf((obstacle as Node2D).global_position.x - world_x) < 112.0:
			return false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var enemy_node := enemy as Node2D
		if (
			is_instance_valid(enemy)
			and not enemy.is_queued_for_deletion()
			and absf(enemy_node.global_position.x - world_x) < 160.0
		):
			return false
	return true


func _ground_tint() -> Color:
	return [
		Color.WHITE,
		Color(1.0, 1.0, 1.0),
		Color(0.93, 0.88, 0.78),
		Color(0.78, 0.76, 0.88),
		Color(0.74, 0.77, 0.82)
	][GameState.level]


func _gap_interval() -> int:
	return 4 if GameState.level == 1 else (
		3 if GameState.level == 2 else (2 if GameState.level == 3 else 5)
	)


func _gap_width() -> float:
	return 90.0 if GameState.level == 1 else (
		100.0 if GameState.level == 2 else (108.0 if GameState.level == 3 else 90.0)
	)


func _hazard_count() -> int:
	return 5 if GameState.level == 1 else (
		8 if GameState.level == 2 else (5 if GameState.level == 3 else 2)
	)
