extends Node2D

const MOVING_PLATFORM_SCRIPT := preload("res://moving_platform.gd")
const BREAKABLE_BLOCK_SCRIPT := preload("res://breakable_block.gd")
const ROUTE_HAZARD_SCRIPT := preload("res://route_hazard.gd")
const FLAT := preload("res://flat_visuals.gd")
const FLAT_GROUND_Y := 650.0
const BOSS_ARENA_WALL_HEIGHT := 2400.0
const BOSS_ARENA_WALL_WIDTH := 48.0
const BOSS_ARENA_WALL_SINK := 400.0
const AMBUSH_ROLE_VARIANTS := {
	"charger": 1,
	"ambusher": 2,
	"armored": 3,
	"lunger": 4
}

var gameplay: Node2D
var level_data: LevelData
var blockout_test_mode := false


func setup(owner: Node2D, data: LevelData) -> void:
	gameplay = owner
	level_data = data


func build_platform_route() -> void:
	var profile := level_data.terrain_profile
	for segment in profile:
		var start_x: float = float(segment["start_x"])
		var segment_end_x: float = float(segment["end_x"])
		var top_y: float = float(segment["top_y"])
		add_platform(
			(start_x + segment_end_x) * 0.5,
			top_y,
			segment_end_x - start_x,
			180.0,
			_ground_tint()
		)
	for block in level_data.terrain_blocks:
		add_terrain_block(
			float(block.get("x", 0.0)),
			float(block.get("top_y", FLAT_GROUND_Y)),
			float(block.get("width", 180.0)),
			float(block.get("height", 96.0))
		)
	for bridge in level_data.bridges:
		add_bridge(
			float(bridge.get("x", 0.0)),
			float(bridge.get("top_y", FLAT_GROUND_Y)),
			float(bridge.get("width", 520.0)),
			_bridge_ambush_archetypes(bridge)
		)
	for piece in level_data.set_pieces:
		_add_authored_set_piece(piece)


## Terrain comes in exactly two types, decided by one_way_collision:
##   WALL     - solid from every side; pressing Down does nothing.
##   PLATFORM - stand on it, jump up through it from below, Down drops through.
## Only PLATFORM bodies join "drop_through", which is what the player checks
## before dropping, so WALL ground can never be dropped through.
func _apply_terrain_type(
	body: StaticBody2D,
	collision: CollisionShape2D,
	is_platform: bool
) -> void:
	collision.one_way_collision = is_platform
	collision.one_way_collision_margin = 4.0 if is_platform else 0.0
	if is_platform:
		body.add_to_group("drop_through")
		body.remove_from_group("wall_grabbable")
	else:
		body.add_to_group("wall_grabbable")
		body.remove_from_group("drop_through")


func add_terrain_block(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	is_platform: bool = false
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.position = Vector2(center_x, top_y + height * 0.5)
	body.add_to_group("terrain_blocks")
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	body.add_child(collision)
	var visual := ColorRect.new()
	visual.position = Vector2(-width * 0.5, -height * 0.5)
	visual.size = Vector2(width, height)
	visual.color = FLAT.PLATFORM if is_platform else FLAT.TERRAIN
	body.add_child(visual)
	_apply_terrain_type(body, collision, is_platform)
	add_child(body)
	return body


func add_bridge(
	center_x: float,
	top_y: float,
	width: float,
	ambush_archetypes: Array[String] = []
) -> StaticBody2D:
	var bridge := add_terrain_block(center_x, top_y, width, 42.0, true)
	var trigger := Area2D.new()
	trigger.position = Vector2(center_x, top_y - 90.0)
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var trigger_flag := StringName(
		"bridge_ambush_%s_%d" % [str(level_data.level_id), roundi(center_x)]
	)
	trigger.add_to_group("ambush_triggers")
	trigger.set_meta("ambush_flag", trigger_flag)
	trigger.set_meta("ambush_archetypes", ambush_archetypes)
	trigger.monitoring = not GameState.has_story_flag(trigger_flag)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width * 0.8, 120.0)
	collision.shape = shape
	trigger.add_child(collision)
	trigger.body_entered.connect(_on_bridge_trigger.bind(trigger))
	add_child(trigger)
	return bridge


func _on_bridge_trigger(body: Node2D, trigger: Area2D) -> void:
	if not body.is_in_group("player"):
		return
	trigger.monitoring = false
	var trigger_flag := StringName(trigger.get_meta("ambush_flag", &""))
	if trigger_flag == &"":
		push_error("Bridge ambush trigger is missing its persistent ID.")
		return
	if GameState.has_story_flag(trigger_flag):
		return
	var allowed_archetypes: Array[String] = trigger.get_meta(
		"ambush_archetypes",
		level_data.bridge_ambush_archetypes
	)
	var variant := _choose_ambush_variant(allowed_archetypes)
	if variant == 0:
		return
	GameState.set_story_flag(trigger_flag)
	gameplay.spawn_enemy(
		Vector2(
			trigger.position.x,
			route_surface_y(trigger.position.x) - 360.0
		),
		level_data.bridge_enemy_hp,
		false,
		variant,
		false,
		false
	)


func _bridge_ambush_archetypes(bridge: Dictionary) -> Array[String]:
	var configured: Variant = bridge.get(
		"ambush_archetypes",
		level_data.bridge_ambush_archetypes
	)
	var allowed: Array[String] = []
	if configured is Array:
		for role_value in configured:
			var role := str(role_value)
			if AMBUSH_ROLE_VARIANTS.has(role):
				allowed.append(role)
			else:
				push_warning("Ignoring unknown bridge ambush archetype: %s" % role)
	if not allowed.is_empty():
		return allowed
	if configured is Array and configured.is_empty():
		return level_data.bridge_ambush_archetypes.duplicate()
	push_error("Bridge ambush archetype list has no valid roles.")
	return []


func _choose_ambush_variant(allowed_archetypes: Array[String]) -> int:
	if allowed_archetypes.is_empty():
		push_error("Cannot spawn a bridge ambush without an allowed archetype.")
		return 0
	var archetype_role: String = allowed_archetypes.pick_random()
	if not AMBUSH_ROLE_VARIANTS.has(archetype_role):
		push_error("Unknown bridge ambush archetype: %s" % archetype_role)
		return 0
	return int(AMBUSH_ROLE_VARIANTS[archetype_role])


func _add_authored_set_piece(piece: Dictionary) -> void:
	var anchor_x := float(piece.get("x", 0.0))
	var surface_y := route_surface_y(anchor_x)
	for platform in piece.get("platforms", []):
		var static_platform := add_platform(
			anchor_x + float(platform.get("x_offset", 0.0)),
			surface_y + float(platform.get("y_offset", -100.0)),
			float(platform.get("width", 220.0)),
			float(platform.get("height", 64.0)),
			_ground_tint(),
			true
		)
		static_platform.add_to_group("authored_set_piece")
	for platform in piece.get("moving_platforms", []):
		var moving_platform := add_moving_platform(
			anchor_x + float(platform.get("x_offset", 0.0)),
			surface_y + float(platform.get("y_offset", -100.0)),
			float(platform.get("width", 180.0)),
			float(platform.get("height", 40.0)),
			_ground_tint(),
			platform.get("axis", Vector2.UP),
			float(platform.get("amplitude", 36.0)),
			float(platform.get("period", 2.6)),
			float(platform.get("phase", 0.0))
		)
		moving_platform.add_to_group("authored_set_piece")
	for obstacle in piece.get("obstacles", []):
		var route_obstacle := add_route_obstacle(
			anchor_x + float(obstacle.get("x_offset", 0.0)),
			surface_y + float(obstacle.get("y_offset", 0.0))
		)
		if is_instance_valid(route_obstacle):
			route_obstacle.add_to_group("authored_set_piece")


func route_surface_y(world_x: float) -> float:
	for segment in level_data.terrain_profile:
		var start_x: float = float(segment["start_x"])
		var segment_end_x: float = float(segment["end_x"])
		if world_x >= start_x and world_x < segment_end_x:
			return float(segment["top_y"])
	return FLAT_GROUND_Y


func add_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	_tint: Color,
	is_platform: bool = false
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.position = Vector2(center_x, top_y + height * 0.5)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	body.add_child(collision)
	body.add_child(_make_platform_visual(width, height, is_platform))
	_apply_terrain_type(body, collision, is_platform)
	add_child(body)
	return body


func build_boss_arena(
	center_x: float,
	ground_y: float,
	platforms: Array[Dictionary],
	half_width: float = 700.0
) -> void:
	var tint := Color(0.78, 0.76, 0.88, 1.0)
	for platform in platforms:
		add_one_way_platform(
			center_x + float(platform.get("x_offset", 0.0)),
			ground_y + float(platform.get("y_offset", -150.0)),
			float(platform.get("width", 620.0)),
			float(platform.get("height", 32.0)),
			tint
		)
	# Solid arena walls replace the old locked camera. Each is far taller than
	# any jump, wall-jump or glide chain can reach, so it cannot be climbed.
	_add_boss_arena_wall(center_x - half_width, "BossArenaWallLeft")
	_add_boss_arena_wall(center_x + half_width, "BossArenaWallRight")


func _add_boss_arena_wall(wall_x: float, wall_name: String) -> StaticBody2D:
	var surface_y := route_surface_y(wall_x)
	var body := StaticBody2D.new()
	body.name = wall_name
	body.add_to_group("boss_arena_walls")
	body.collision_layer = 4
	body.collision_mask = 0
	body.position = Vector2(
		wall_x,
		surface_y + BOSS_ARENA_WALL_SINK - BOSS_ARENA_WALL_HEIGHT * 0.5
	)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(BOSS_ARENA_WALL_WIDTH, BOSS_ARENA_WALL_HEIGHT)
	collision.shape = shape
	# The arena walls do not exist until the boss fight starts: built hidden and
	# without collision so walking up to the gate shows nothing, and so the
	# player's ledge-grab raycasts cannot catch on a wall that is not there yet.
	collision.disabled = true
	body.add_child(collision)
	# gameplay.gd reads this flag back through _boss_arena_walls_active().
	body.set_meta("boss_arena_wall_active", false)
	body.visible = false
	var visual := Polygon2D.new()
	visual.name = "BlockoutWall"
	visual.polygon = FLAT.rect_points(
		Vector2(BOSS_ARENA_WALL_WIDTH, BOSS_ARENA_WALL_HEIGHT),
		Vector2(-BOSS_ARENA_WALL_WIDTH * 0.5, -BOSS_ARENA_WALL_HEIGHT * 0.5)
	)
	visual.color = FLAT.OBSTACLE
	body.add_child(visual)
	add_child(body)
	return body


func add_one_way_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	_tint: Color
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.add_to_group("boss_arena_platforms")
	body.collision_layer = 4
	body.collision_mask = 0
	body.position = Vector2(center_x, top_y + height * 0.5)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	body.add_child(collision)
	body.add_child(_make_platform_visual(width, height, true))
	_apply_terrain_type(body, collision, true)
	add_child(body)
	return body


func add_moving_platform(
	center_x: float,
	top_y: float,
	width: float,
	height: float,
	_tint: Color,
	axis: Vector2,
	amplitude: float,
	period: float,
	phase: float
) -> AnimatableBody2D:
	var platform = AnimatableBody2D.new()
	platform.collision_layer = 4
	platform.collision_mask = 0
	platform.set_script(MOVING_PLATFORM_SCRIPT)
	platform.position = Vector2(center_x, top_y + height * 0.5)
	platform.sync_to_physics = true
	platform.set("motion_axis", axis)
	platform.set("amplitude", amplitude)
	platform.set("period", period)
	platform.set("phase", phase)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, height)
	collision.shape = shape
	platform.add_child(collision)
	platform.add_child(_make_platform_visual(width, height, true))
	_apply_terrain_type(platform, collision, true)
	add_child(platform)
	return platform


func _make_platform_visual(width: float, height: float, is_platform: bool) -> Node:
	# WALL and PLATFORM share the shape but never the colour: platfoms are cool
	# blue, solid terrain is earth brown.
	var block := Polygon2D.new()
	block.name = "BlockoutPlatform"
	block.polygon = FLAT.rect_points(
		Vector2(width, height),
		Vector2(-width * 0.5, -height * 0.5)
	)
	block.color = FLAT.PLATFORM if is_platform else FLAT.TERRAIN
	block.z_index = -1
	var surface := Polygon2D.new()
	surface.name = "BlockoutSurface"
	surface.polygon = FLAT.rect_points(
		Vector2(width, minf(10.0, height)),
		Vector2(-width * 0.5, -height * 0.5)
	)
	surface.color = FLAT.PLATFORM_EDGE if is_platform else FLAT.TERRAIN_EDGE
	surface.z_index = -1
	block.add_child(surface)
	return block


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
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(84, 136)
	collision.shape = shape
	block.add_child(collision)
	var visual := ColorRect.new()
	visual.position = Vector2(-42, -68)
	visual.size = Vector2(84, 136)
	visual.color = FLAT.OBSTACLE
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
	if level_data.hazards.is_empty():
		for hazard_x in level_data.hazard_positions:
			spawn_hazard(hazard_x, route_surface_y(hazard_x))
	else:
		for definition in level_data.hazards:
			var hazard_x := float(definition.get("x", 0.0))
			var hazard_y := route_surface_y(hazard_x) + float(definition.get("y_offset", 0.0))
			spawn_hazard(hazard_x, hazard_y, definition)
	for secret in level_data.secret_collectibles:
		var secret_id := str(secret.get("id", ""))
		if secret_id.is_empty() or bool(GameState.secret_collectibles.get(secret_id, false)):
			continue
		var secret_x := float(secret.get("x", 0.0))
		var secret_y := route_surface_y(secret_x) - float(secret.get("height_offset", 180.0))
		gameplay.spawn_secret_collectible(Vector2(secret_x, secret_y), StringName(secret_id))


func spawn_hazard(x: float, y: float, definition: Dictionary = {}) -> void:
	var hazard := Area2D.new()
	hazard.add_to_group("spike_hazards")
	hazard.set_script(ROUTE_HAZARD_SCRIPT)
	hazard.call("configure", definition)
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
	var hazard_width := float(definition.get("width", 64.0))
	# Timed hazards recolour this node through route_hazard.gd, so the shape
	# doubles as the active/inactive indicator.
	var hazard_block := Polygon2D.new()
	hazard_block.name = "HazardVisual"
	hazard_block.position = Vector2(0.0, -25.0)
	hazard_block.polygon = FLAT.rect_points(
		Vector2(hazard_width, 50.0),
		Vector2(-hazard_width * 0.5, -25.0)
	)
	hazard_block.color = FLAT.HAZARD
	hazard_block.z_index = 1
	hazard.add_child(hazard_block)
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
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(hazard_width, 50.0)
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
	for radius in range(0, 2401, 24):
		for direction in [-1, 1]:
			if radius == 0 and direction > 0:
				continue
			var candidate_x := clampf(search_origin + float(direction * radius), 80.0, level_length - 80.0)
			if _is_safe_route_position(candidate_x):
				return Vector2(candidate_x, route_surface_y(candidate_x) + 2.0)
	return Vector2(checkpoint_x, route_surface_y(checkpoint_x) + 2.0)


func _is_safe_route_position(world_x: float) -> bool:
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
	return level_data.ground_tint
