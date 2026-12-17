extends Node2D

const MOVING_PLATFORM_SCRIPT := preload("res://moving_platform.gd")
const BREAKABLE_BLOCK_SCRIPT := preload("res://breakable_block.gd")
const ROUTE_HAZARD_SCRIPT := preload("res://route_hazard.gd")
const FLAT := preload("res://flat_visuals.gd")
## The two exclamation-mark warning signs that hover above every spike field.
## They alternate yellow and red every second (route_hazard.gd).
const WARNING_SIGN_YELLOW_PATH := "res://assets/sprites/props/warning_sign_yellow.png"
const WARNING_SIGN_RED_PATH := "res://assets/sprites/props/warning_sign_red.png"
const BRIDGE_SIGN_TEXTURE_PATH := "res://assets/sprites/props/wooden_sign_spider_pixel.png"
const FLAT_GROUND_Y := 650.0
const GROUND_BODY_DEPTH := 3000.0
## Fallback lift when no ground tile art is loaded. With art, the tile is raised
## by its own transparent top padding so its first solid row lands exactly on the
## walking surface (route_surface_y): every character, spider, block, sign and
## spike then rests on the visible grass instead of floating or sinking.
const GROUND_TEXTURE_RAISE := 18.0
const GROUND_TOP_COVERAGE := 0.98
const PLATFORM_TEXTURE_HEIGHT := 68
const GROUND_END_PADDING := 2400.0
const BOSS_ARENA_WALL_HEIGHT := 2400.0
const BOSS_ARENA_WALL_WIDTH := 48.0
const BOSS_ARENA_WALL_SINK := 400.0
const BRIDGE_SPAWN_BATCH_SIZE := 2
const BRIDGE_SPAWN_INTERVAL := 5.0
const BRIDGE_SPAWN_STAGGER := 0.2
const BRIDGE_WAVE_GAP := 1.2
const BRIDGE_WAVE_X_SPACING := 110.0
## How far the wooden bridge sign's painted base sinks into the grass.
const BRIDGE_SIGN_GROUND_SINK := 2.0
const AMBUSH_ROLE_VARIANTS := {
	"charger": 1,
	"ambusher": 2,
	"armored": 3,
	"lunger": 4
}
## Spike hazards. The painted thorn clusters are cropped from the forest thorns
## sheet at runtime and tiled across the hazard span at HAZARD_VISUAL_HEIGHT so
## they read as rooted in the terrain; the hitbox stays the low HAZARD_HEIGHT.
const HAZARD_DEFAULT_WIDTH := 64.0
const HAZARD_HEIGHT := 26.0
const HAZARD_THORNS_SHEET_PATH := "res://assets/backgrounds/forest_thorns_pixelated.png"
## Opaque art bounds inside the 1536x1024 sheet (measured from its alpha).
const HAZARD_THORNS_ART_RECT := Rect2i(156, 54, 1212, 880)
## The sheet was pixelated in 6 px blocks. At HAZARD_VISUAL_HEIGHT those blocks
## shrink below one screen pixel, so the cropped art is reduced to its native
## pixel grid and then downsampled to this many texels tall: each texel becomes
## a chunky ~2.6 px pixel on screen.
const HAZARD_THORNS_NATIVE_BLOCK := 6
const HAZARD_THORNS_PIXEL_HEIGHT := 32
const HAZARD_VISUAL_HEIGHT := 84.0
const HAZARD_VISUAL_SINK := 8.0
const HAZARD_RED_GLOW_COLOR := Color(1.0, 0.2, 0.08, 0.28)
## Exclamation mark over the spikes: a 128 px sign texture whose triangle art
## ends at row 109. It hovers a few pixels above the thorn tips and carries a
## pulsing-looking danger halo (soft ellipse) and a crisp ring outline.
const HAZARD_WARNING_SIGN_TEXTURE_SIZE := 128.0
const HAZARD_WARNING_SIGN_ART_BOTTOM := 109.0
const HAZARD_WARNING_SIGN_SCALE := 0.56
const HAZARD_WARNING_SIGN_HOVER := 6.0
const HAZARD_WARNING_SIGN_HALO_RADII := Vector2(48.0, 44.0)
const HAZARD_WARNING_SIGN_RING_RADII := Vector2(38.0, 36.0)
const HAZARD_WARNING_SIGN_RING_WIDTH := 4.0
const HAZARD_WARNING_SIGN_YELLOW_GLOW := Color(1.0, 0.85, 0.2, 0.42)
const HAZARD_WARNING_SIGN_RED_GLOW := Color(1.0, 0.25, 0.15, 0.42)
const HAZARD_WARNING_SIGN_YELLOW_RING := Color(1.0, 0.93, 0.4, 0.95)
const HAZARD_WARNING_SIGN_RED_RING := Color(1.0, 0.36, 0.25, 0.95)
const HAZARD_WARNING_SIGN_FLICKER_INTERVAL := 1.0
## Player movement copied from player.gd and combat_upgrades/dash_boost.tres so
## long spike spans are sized against the real numbers.
const PLAYER_RUN_SPEED := 180.0
const PLAYER_BOOT_SPEED := 220.0
const PLAYER_JUMP_VELOCITY := -650.0
const PLAYER_DOUBLE_JUMP_VELOCITY := -560.0
const PLAYER_GRAVITY := 1250.0
const PLAYER_DASH_SPEED := 460.0
const PLAYER_DASH_LONG_DURATION := 0.62
const PLAYER_DASH_ACCEL_TIME := 0.08
const PLAYER_DASH_RECOVERY_TIME := 0.10
## One full long dash from a run start:
## 0.08 s accel at (180+460)/2 = 320 px/s -> 25.6 px
## 0.44 s cruise at 460 px/s -> 202.4 px
## 0.10 s recovery at 320 px/s -> 32.0 px
## total 260.0 px. Rounded down to the 4 px art grid so one dash clears the span.
const LONG_DASH_DISTANCE := (
	(PLAYER_RUN_SPEED + PLAYER_DASH_SPEED) * 0.5 * PLAYER_DASH_ACCEL_TIME
	+ PLAYER_DASH_SPEED
		* (PLAYER_DASH_LONG_DURATION - PLAYER_DASH_ACCEL_TIME - PLAYER_DASH_RECOVERY_TIME)
	+ (PLAYER_RUN_SPEED + PLAYER_DASH_SPEED) * 0.5 * PLAYER_DASH_RECOVERY_TIME
)
const LONG_SPIKE_WIDTH := 256.0

var gameplay: Node2D
var level_data: LevelData
var blockout_test_mode := false
var _platform_tile_texture: Texture2D
var _ground_tile_texture: Texture2D
var _ground_texture_raise := GROUND_TEXTURE_RAISE
var _bridge_encounters: Dictionary = {}
var _warning_sign_yellow: Texture2D
var _warning_sign_red: Texture2D
var _bridge_sign_texture: Texture2D
static var _thorns_art_texture: Texture2D


func setup(gameplay_owner: Node2D, data: LevelData) -> void:
	gameplay = gameplay_owner
	level_data = data
	_warning_sign_yellow = _load_sign_texture(WARNING_SIGN_YELLOW_PATH)
	_warning_sign_red = _load_sign_texture(WARNING_SIGN_RED_PATH)
	_bridge_sign_texture = _load_sign_texture(BRIDGE_SIGN_TEXTURE_PATH)
	_platform_tile_texture = _make_platform_tile_texture()
	_ground_tile_texture = _make_ground_tile_texture()


func _process(delta: float) -> void:
	if GameState.paused:
		return
	for trigger_flag in _bridge_encounters.keys():
		if not _bridge_encounters.has(trigger_flag):
			continue
		var encounter: Dictionary = _bridge_encounters[trigger_flag]
		if float(encounter["advance_timer"]) > 0.0:
			encounter["advance_timer"] = maxf(
				0.0,
				float(encounter["advance_timer"]) - delta
			)
			if float(encounter["advance_timer"]) <= 0.0:
				_advance_bridge_wave(StringName(trigger_flag))
			continue
		var wave: Array = encounter["waves"][int(encounter["wave_index"])]
		if int(encounter["next_spawn_index"]) >= wave.size():
			continue
		encounter["spawn_timer"] = maxf(0.0, float(encounter["spawn_timer"]) - delta)
		if float(encounter["spawn_timer"]) <= 0.0:
			_spawn_bridge_wave_batch(StringName(trigger_flag))


func build_platform_route() -> void:
	_add_flat_route_ground()
	_add_route_boundary_wall(0.0, "RouteStartWall")
	_add_route_boundary_wall(level_data.route_length + 120.0, "RouteEndWall")
	for block in level_data.terrain_blocks:
		add_terrain_block(
			float(block.get("x", 0.0)),
			float(block.get("top_y", FLAT_GROUND_Y)),
			float(block.get("width", 180.0)),
			float(block.get("height", 96.0))
		)
	for bridge in level_data.bridges:
		var bridge_x := float(bridge.get("x", 0.0))
		add_bridge(
			bridge_x,
			route_surface_y(bridge_x),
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
	body.add_child(_make_platform_visual(width, height, is_platform))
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
	bridge.name = "BridgeEventFloor"
	bridge.visible = false
	_add_bridge_warning_sign(center_x - width * 0.5 - 180.0, top_y, center_x)
	var trigger := Area2D.new()
	trigger.name = "BridgeEncounterTrigger"
	trigger.position = Vector2(center_x, top_y - 48.0)
	trigger.collision_layer = 0
	trigger.collision_mask = 16
	var trigger_flag := StringName(
		"bridge_event_cleared_%s_%d" % [str(level_data.level_id), roundi(center_x)]
	)
	trigger.add_to_group("ambush_triggers")
	trigger.set_meta("ambush_flag", trigger_flag)
	trigger.set_meta("ambush_archetypes", ambush_archetypes)
	var camera := gameplay.get_node("Player/Camera2D") as Camera2D
	var view_half_width := (
		gameplay.get_viewport().get_visible_rect().size.x
		/ (2.0 * maxf(camera.zoom.x, 0.01))
	)
	var half_width := maxf(width * 0.5 + 100.0, view_half_width)
	trigger.set_meta("bridge_center_x", center_x)
	trigger.set_meta("bridge_half_width", half_width)
	trigger.monitoring = not GameState.has_story_flag(trigger_flag)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 180.0)
	collision.shape = shape
	trigger.add_child(collision)
	trigger.body_entered.connect(_on_bridge_trigger.bind(trigger))
	add_child(trigger)
	_add_arena_wall(
		center_x - half_width,
		"BridgeArenaWallLeft_%d" % roundi(center_x),
		"bridge_arena_walls",
		trigger_flag
	)
	_add_arena_wall(
		center_x + half_width,
		"BridgeArenaWallRight_%d" % roundi(center_x),
		"bridge_arena_walls",
		trigger_flag
	)
	return bridge


func _on_bridge_trigger(body: Node2D, trigger: Area2D) -> void:
	if not body.is_in_group("player"):
		return
	trigger.monitoring = false
	var trigger_flag := StringName(trigger.get_meta("ambush_flag", &""))
	if trigger_flag == &"":
		push_error("Bridge ambush trigger is missing its persistent ID.")
		return
	# A repeated body_entered callback must never reset the active roster and
	# replay already-spawned enemies.
	if _bridge_encounters.has(trigger_flag):
		return
	if GameState.has_story_flag(trigger_flag):
		return
	var allowed_archetypes: Array[String] = trigger.get_meta(
		"ambush_archetypes",
		level_data.bridge_ambush_archetypes
	)
	var half_width := float(trigger.get_meta("bridge_half_width", 300.0))
	var center_x := float(trigger.get_meta("bridge_center_x", trigger.position.x))
	var waves := _bridge_waves_for_area(allowed_archetypes)
	var total_spawn_limit := 0
	for wave in waves:
		total_spawn_limit += wave.size()
	_set_bridge_walls_active(trigger_flag, true)
	gameplay.call("begin_bridge_encounter", center_x, half_width)
	_bridge_encounters[trigger_flag] = {
		"waves": waves,
		"total_spawned": 0,
		"total_spawn_limit": total_spawn_limit,
		"center_x": center_x,
		"half_width": half_width,
		"wave_index": 0,
		"next_spawn_index": 0,
		"batch_spawned": 0,
		"alive": 0,
		"spawn_timer": 0.0,
		"advance_timer": 0.0,
		"advancing": false,
		"enemies": []
	}
	_start_bridge_wave(trigger_flag, 0)


func _bridge_waves_for_area(allowed_archetypes: Array[String]) -> Array:
	var waves: Array = []
	for configured_wave in level_data.bridge_waves:
		var wave: Array[String] = []
		for role_value in configured_wave:
			var role := str(role_value)
			if AMBUSH_ROLE_VARIANTS.has(role):
				wave.append(role)
		if not wave.is_empty():
			waves.append(wave)
	if not waves.is_empty():
		return waves
	# Older/custom LevelData resources with no authored roster keep their old
	# single, random archetype ambush behavior.
	if allowed_archetypes.is_empty():
		allowed_archetypes = ["charger", "ambusher", "armored", "lunger"]
	return [[allowed_archetypes.pick_random()]]


func _start_bridge_wave(trigger_flag: StringName, wave_index: int) -> void:
	if not _bridge_encounters.has(trigger_flag):
		return
	var encounter: Dictionary = _bridge_encounters[trigger_flag]
	encounter["wave_index"] = wave_index
	encounter["next_spawn_index"] = 0
	encounter["batch_spawned"] = 0
	encounter["alive"] = 0
	encounter["spawn_timer"] = 0.0
	encounter["advance_timer"] = 0.0
	encounter["advancing"] = false
	var wave_count: int = encounter["waves"].size()
	gameplay.call("show_hint", "Bridge encounter - Wave %d/%d" % [wave_index + 1, wave_count])
	_spawn_bridge_wave_batch(trigger_flag)


func _spawn_bridge_wave_batch(trigger_flag: StringName) -> void:
	if not _bridge_encounters.has(trigger_flag):
		return
	var encounter: Dictionary = _bridge_encounters[trigger_flag]
	if int(encounter["total_spawned"]) >= int(encounter["total_spawn_limit"]):
		return
	var wave_index := int(encounter["wave_index"])
	var wave: Array = encounter["waves"][wave_index]
	var spawn_index := int(encounter["next_spawn_index"])
	if spawn_index >= wave.size():
		return
	var role := str(wave[spawn_index])
	var variant := int(AMBUSH_ROLE_VARIANTS[role])
	var spawn_x := _bridge_spawn_x(encounter, wave, spawn_index, role)
	var enemy: Node = gameplay.spawn_enemy(
		Vector2(spawn_x, route_surface_y(spawn_x) - 48.0),
		level_data.bridge_enemy_hp,
		false,
		variant,
		false,
		false,
		&""
	)
	encounter["total_spawned"] = int(encounter["total_spawned"]) + 1
	if is_instance_valid(enemy):
		enemy.set_meta("bridge_encounter_enemy", true)
		encounter["alive"] = int(encounter["alive"]) + 1
		encounter["enemies"].append(enemy)
		enemy.defeated.connect(
			_on_bridge_enemy_defeated.bind(trigger_flag, wave_index)
		)
	encounter["next_spawn_index"] = spawn_index + 1
	encounter["batch_spawned"] = int(encounter["batch_spawned"]) + 1
	var remaining := wave.size() - int(encounter["next_spawn_index"])
	if remaining > 0:
		if int(encounter["batch_spawned"]) < BRIDGE_SPAWN_BATCH_SIZE:
			encounter["spawn_timer"] = BRIDGE_SPAWN_STAGGER
		else:
			encounter["batch_spawned"] = 0
			encounter["spawn_timer"] = BRIDGE_SPAWN_INTERVAL
	else:
		encounter["spawn_timer"] = 0.0
	_maybe_finish_bridge_wave(trigger_flag)


func _bridge_spawn_x(encounter: Dictionary, wave: Array, index: int, role: String) -> float:
	var center_x := float(encounter["center_x"])
	var half_width := float(encounter.get("half_width", 700.0))
	var left_edge := center_x - half_width
	var right_edge := center_x + half_width
	var bounds := Vector2(left_edge, right_edge)
	if gameplay.has_method("bridge_enemy_x_bounds"):
		bounds = gameplay.call("bridge_enemy_x_bounds")
	var player := gameplay.get("player") as Node2D
	var player_x := player.global_position.x if is_instance_valid(player) else center_x
	var use_explicit_sides := (
		level_data.level_order == 2
		and int(encounter["wave_index"]) == 0
		and wave.size() == 2
		and role == "armored"
	)
	var spawn_left := absf(player_x - bounds.x) > absf(bounds.y - player_x)
	if use_explicit_sides:
		spawn_left = index == 0
	var inset := 120.0
	var inward_offset := float(index) * BRIDGE_WAVE_X_SPACING
	var candidate_x := (
		bounds.x + inset + inward_offset
		if spawn_left
		else bounds.y - inset - inward_offset
	)
	var safe_left := bounds.x + 60.0
	var safe_right := bounds.y - 60.0
	candidate_x = clampf(candidate_x, safe_left, safe_right)
	for search_step in range(6):
		if _is_safe_route_position(candidate_x):
			return candidate_x
		var search_direction := 1.0 if spawn_left else -1.0
		candidate_x = clampf(candidate_x + search_direction * 64.0, safe_left, safe_right)
	return clampf(center_x, safe_left, safe_right)


func _on_bridge_enemy_defeated(trigger_flag: StringName, wave_index: int) -> void:
	if not _bridge_encounters.has(trigger_flag):
		return
	var encounter: Dictionary = _bridge_encounters[trigger_flag]
	if int(encounter["wave_index"]) != wave_index:
		return
	encounter["alive"] = maxi(0, int(encounter["alive"]) - 1)
	_maybe_finish_bridge_wave(trigger_flag)


func _maybe_finish_bridge_wave(trigger_flag: StringName) -> void:
	if not _bridge_encounters.has(trigger_flag):
		return
	var encounter: Dictionary = _bridge_encounters[trigger_flag]
	var waves: Array = encounter["waves"]
	var wave_index := int(encounter["wave_index"])
	var wave: Array = waves[wave_index]
	if (
		bool(encounter["advancing"])
		or int(encounter["alive"]) > 0
		or int(encounter["next_spawn_index"]) < wave.size()
	):
		return
	encounter["advancing"] = true
	encounter["advance_timer"] = BRIDGE_WAVE_GAP


func _advance_bridge_wave(trigger_flag: StringName) -> void:
	if not _bridge_encounters.has(trigger_flag):
		return
	var encounter: Dictionary = _bridge_encounters[trigger_flag]
	var wave_index := int(encounter["wave_index"])
	if wave_index + 1 < encounter["waves"].size():
		_start_bridge_wave(trigger_flag, wave_index + 1)
	else:
		_finish_bridge_encounter(trigger_flag)


func _finish_bridge_encounter(trigger_flag: StringName) -> void:
	var encounter: Dictionary = _bridge_encounters[trigger_flag]
	var center_x := float(encounter.get("center_x", 0.0))
	var half_width := float(encounter.get("half_width", 0.0))
	_bridge_encounters.erase(trigger_flag)
	_set_bridge_walls_active(trigger_flag, false)
	GameState.set_story_flag(trigger_flag)
	gameplay.call("end_bridge_encounter")
	var checkpoint_saved := bool(
		gameplay.call("set_checkpoint_after_bridge", center_x, half_width)
	)
	GameState.save_progress()
	gameplay.call(
		"show_hint",
		"Bridge clear! Checkpoint saved."
		if checkpoint_saved
		else "Bridge clear! You can proceed."
	)


func _set_bridge_walls_active(trigger_flag: StringName, active: bool) -> void:
	for wall in get_tree().get_nodes_in_group("bridge_arena_walls"):
		if not is_instance_valid(wall):
			continue
		if StringName(wall.get_meta("bridge_encounter_flag", &"")) != trigger_flag:
			continue
		# The collider is solid, but its debug polygon remains invisible in play.
		(wall as CanvasItem).visible = false
		var wall_shape := wall.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if wall_shape:
			wall_shape.set_deferred("disabled", not active)


func cancel_bridge_encounters() -> void:
	for trigger_flag in _bridge_encounters.keys():
		var encounter: Dictionary = _bridge_encounters[trigger_flag]
		for enemy in encounter["enemies"]:
			if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
				enemy.queue_free()
		_set_bridge_walls_active(StringName(trigger_flag), false)
		for trigger in get_tree().get_nodes_in_group("ambush_triggers"):
			if StringName(trigger.get_meta("ambush_flag", &"")) == StringName(trigger_flag):
				trigger.set_deferred("monitoring", true)
	_bridge_encounters.clear()
	if gameplay.has_method("end_bridge_encounter"):
		gameplay.call("end_bridge_encounter")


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


func route_surface_y(_world_x: float) -> float:
	# This area uses one continuous, level floor so every spawn and pickup stays
	# aligned with the surface after terrain-profile ground was removed.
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
	return _add_arena_wall(wall_x, wall_name, "boss_arena_walls")


func _add_arena_wall(
	wall_x: float,
	wall_name: String,
	wall_group: String,
	bridge_flag: StringName = &""
) -> StaticBody2D:
	var surface_y := route_surface_y(wall_x)
	var body := StaticBody2D.new()
	body.name = wall_name
	body.add_to_group(wall_group)
	# Layer 8 is included in both the player's mask (13) and Enemy's mask (8),
	# so arena walls physically confine both combatants.
	body.collision_layer = 8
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
	# Encounter walls begin hidden and non-solid until their trigger fires.
	collision.disabled = true
	body.add_child(collision)
	body.set_meta("boss_arena_wall_active", false)
	if bridge_flag != &"":
		body.set_meta("bridge_encounter_flag", bridge_flag)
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
	if is_platform and _platform_tile_texture != null:
		return _make_textured_platform(width, height)
	if not is_platform and _ground_tile_texture != null:
		return _make_tiled_visual(width, height, _ground_tile_texture, "AreaGroundArt")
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


func _make_textured_platform(width: float, height: float) -> Node:
	var visual := TextureRect.new()
	visual.name = "AreaPlatformArt"
	visual.position = Vector2(-width * 0.5, -height * 0.5)
	visual.size = Vector2(width, PLATFORM_TEXTURE_HEIGHT)
	visual.texture = _platform_tile_texture
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.stretch_mode = TextureRect.STRETCH_TILE
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.z_index = -1
	return visual


func _make_tiled_visual(
	width: float,
	height: float,
	texture: Texture2D,
	visual_name: String
) -> TextureRect:
	var visual := TextureRect.new()
	visual.name = visual_name
	visual.position = Vector2(-width * 0.5, -height * 0.5 - _ground_texture_raise)
	visual.size = Vector2(width, height + _ground_texture_raise)
	visual.texture = texture
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.stretch_mode = TextureRect.STRETCH_TILE
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.z_index = -1
	return visual


func _make_platform_tile_texture() -> Texture2D:
	if level_data.platform_art_path.is_empty():
		return null
	var source := load(level_data.platform_art_path) as Texture2D
	if source == null:
		push_warning("Could not load platform art: %s" % level_data.platform_art_path)
		return null
	var atlas := source.get_image()
	if atlas == null or atlas.is_empty():
		return null
	var row_start := level_data.platform_art_row * 200 + 48
	var crop := Rect2i(160, row_start, mini(256, atlas.get_width() - 160), 136)
	var tile_image := atlas.get_region(crop)
	for y in range(tile_image.get_height()):
		for x in range(tile_image.get_width()):
			var pixel := tile_image.get_pixel(x, y)
			if pixel.r > 0.48 and pixel.b > 0.48 and pixel.g < 0.34:
				tile_image.set_pixel(x, y, Color.TRANSPARENT)
	tile_image.resize(tile_image.get_width(), PLATFORM_TEXTURE_HEIGHT, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(tile_image)


func _make_ground_tile_texture() -> Texture2D:
	if level_data.ground_art_path.is_empty():
		return null
	var source := load(level_data.ground_art_path) as Texture2D
	if source == null:
		push_warning("Could not load ground art: %s" % level_data.ground_art_path)
		return null
	var atlas := source.get_image()
	if atlas == null or atlas.is_empty():
		return null
	var row_starts := [0, 230, 448, 655, 875]
	var row_heights := [225, 210, 205, 215, 220]
	var row := clampi(level_data.ground_art_row, 0, row_starts.size() - 1)
	var crop := Rect2i(240, row_starts[row], 256, row_heights[row])
	if crop.end.x > atlas.get_width() or crop.end.y > atlas.get_height():
		push_warning("Ground tile row is outside its texture atlas.")
		return null
	var tile_image := atlas.get_region(crop)
	_ground_texture_raise = _ground_tile_top_inset(tile_image, GROUND_TEXTURE_RAISE)
	return ImageTexture.create_from_image(tile_image)


## First fully opaque row of the ground tile. The art rows above it are only
## grass blades / transparent padding; raising the tile by this many pixels puts
## the solid lawn top on the route's walking surface.
static func _ground_tile_top_inset(image: Image, fallback: float) -> float:
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return fallback
	var needed := float(width) * GROUND_TOP_COVERAGE
	for y in range(height):
		var opaque := 0
		for x in range(width):
			if image.get_pixel(x, y).a > 0.5:
				opaque += 1
		if float(opaque) >= needed:
			return float(y)
	return fallback


func _add_flat_route_ground() -> void:
	var ground_width := level_data.route_length + GROUND_END_PADDING * 2.0
	var ground := StaticBody2D.new()
	ground.name = "ContinuousGround"
	ground.collision_layer = 8
	ground.collision_mask = 0
	ground.add_to_group("wall_grabbable")
	ground.position = Vector2(
		level_data.route_length * 0.5,
		FLAT_GROUND_Y + GROUND_BODY_DEPTH * 0.5
	)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(ground_width, GROUND_BODY_DEPTH)
	collision.shape = shape
	ground.add_child(collision)
	ground.add_child(_make_flat_ground_visual(ground_width, GROUND_BODY_DEPTH))
	add_child(ground)


func _make_flat_ground_visual(width: float, height: float) -> Node2D:
	var visual := Node2D.new()
	visual.name = "ContinuousGroundArt"
	visual.position.y = -height * 0.5
	visual.z_index = -1
	var tile_height := 0.0
	if _ground_tile_texture != null:
		tile_height = minf(_ground_tile_texture.get_size().y, height)
	var fill := ColorRect.new()
	fill.position = Vector2(-width * 0.5, tile_height - _ground_texture_raise)
	fill.size = Vector2(width, height - tile_height + _ground_texture_raise)
	fill.color = _ground_fill_color()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(fill)
	if _ground_tile_texture != null:
		var top_tile := TextureRect.new()
		top_tile.name = "TerrainTileTop"
		top_tile.position = Vector2(-width * 0.5, -_ground_texture_raise)
		top_tile.size = Vector2(width, tile_height)
		top_tile.texture = _ground_tile_texture
		top_tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		top_tile.stretch_mode = TextureRect.STRETCH_TILE
		top_tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		top_tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.add_child(top_tile)
	return visual


func _ground_fill_color() -> Color:
	match level_data.ground_art_row:
		0:
			return Color("70421d")
		1:
			return Color("82501f")
		2:
			return Color("46483e")
		3:
			return Color("29252a")
		4:
			return Color("263c62")
	return FLAT.TERRAIN


func _add_route_boundary_wall(wall_x: float, wall_name: String) -> void:
	var wall := StaticBody2D.new()
	wall.name = wall_name
	wall.collision_layer = 4
	wall.collision_mask = 0
	wall.position = Vector2(wall_x, 0.0)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(64.0, 6000.0)
	collision.shape = shape
	wall.add_child(collision)
	add_child(wall)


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
	var marker_label := Label.new()
	marker_label.text = text
	marker_label.position = Vector2(x, 405)
	marker_label.add_theme_font_override("font", UiTheme.title_font())
	marker_label.add_theme_font_size_override("font_size", 21)
	marker_label.add_theme_color_override("font_color", UiTheme.GOLD)
	UiTheme.outline_label(marker_label, 6)
	add_child(marker_label)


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
		var span_width := (
			float(level_data.hazard_width)
			if level_data.hazard_width > 0.0
			else HAZARD_DEFAULT_WIDTH
		)
		for hazard_x in level_data.hazard_positions:
			spawn_hazard(
				hazard_x,
				route_surface_y(hazard_x),
				{"type": "static", "width": span_width}
			)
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
	# Actors sits behind world terrain at z=-10. Pin hazard art into world z-space
	# above the ground texture, while leaving the player (z=10) in front of it.
	hazard.z_as_relative = false
	hazard.z_index = 1
	hazard.position = Vector2(x, y)
	# Keep normal body contact while making spikes detectable by player melee.
	hazard.collision_layer = 2
	hazard.collision_mask = 1
	var hazard_width := maxf(float(definition.get("width", HAZARD_DEFAULT_WIDTH)), HAZARD_DEFAULT_WIDTH)
	# Optional: size the span by how long crossing it takes at run speed.
	var span_seconds := float(definition.get("span_seconds", 0.0))
	if span_seconds > 0.0:
		hazard_width = maxf(hazard_width, ceilf(PLAYER_RUN_SPEED * span_seconds / 4.0) * 4.0)
	var is_timed := StringName(str(definition.get("type", "static"))) == &"timed"
	# Built first so a missing sheet leaves the polygon visible as the fallback.
	var thorns := _create_hazard_thorns(hazard_width)
	# Red highlight behind the thorns marks every spike field as dangerous;
	# route_hazard dims it while a timed hazard is inactive.
	var warning_glow := Polygon2D.new()
	warning_glow.name = "HazardRedGlow"
	var glow_points := PackedVector2Array()
	var glow_half_width := maxf(42.0, hazard_width * 0.5)
	for point_index in range(20):
		var angle := TAU * float(point_index) / 20.0
		glow_points.append(Vector2(cos(angle) * glow_half_width, sin(angle) * 14.0))
	warning_glow.polygon = glow_points
	warning_glow.position = Vector2(0, -6)
	warning_glow.color = HAZARD_RED_GLOW_COLOR
	warning_glow.z_index = 0
	hazard.add_child(warning_glow)
	# Timed hazards recolour this node through route_hazard.gd, so the shape
	# doubles as the active/inactive indicator and stays visible behind the
	# thorns. Every other hazard hides it and is drawn by the thorns sprite.
	var hazard_block := Polygon2D.new()
	hazard_block.name = "HazardVisual"
	hazard_block.position = Vector2(0.0, -HAZARD_HEIGHT * 0.5 + 2.0)
	hazard_block.polygon = FLAT.rect_points(
		Vector2(hazard_width, HAZARD_HEIGHT),
		Vector2(-hazard_width * 0.5, -HAZARD_HEIGHT * 0.5)
	)
	var palette := _hazard_palette()
	var ground_tint := level_data.ground_tint
	var terrain_color: Color = palette["main"]
	hazard_block.color = Color(
		terrain_color.r * ground_tint.r,
		terrain_color.g * ground_tint.g,
		terrain_color.b * ground_tint.b,
		0.34 if is_timed or thorns == null else 0.0
	)
	hazard_block.z_index = 1
	hazard.add_child(hazard_block)
	if thorns != null:
		hazard.add_child(thorns)
	# The exclamation mark hovers directly above the thorns, centred on the
	# spike field, with a danger halo and ring around it. route_hazard.gd swaps
	# the yellow and red sign (and its highlight colours) every second.
	var sign_textures: Array = []
	if _warning_sign_yellow != null and _warning_sign_red != null:
		sign_textures = [_warning_sign_yellow, _warning_sign_red]
	if not sign_textures.is_empty():
		var sign_center := Vector2(0.0, _hazard_warning_sign_center_y())
		var halo := Polygon2D.new()
		halo.name = "WarningSignHalo"
		halo.polygon = _ellipse_points(HAZARD_WARNING_SIGN_HALO_RADII, 24)
		halo.position = sign_center
		halo.color = HAZARD_WARNING_SIGN_YELLOW_GLOW
		halo.z_index = 6
		hazard.add_child(halo)
		var ring := Line2D.new()
		ring.name = "WarningSignHighlight"
		ring.points = _ellipse_points(HAZARD_WARNING_SIGN_RING_RADII, 24)
		ring.closed = true
		ring.width = HAZARD_WARNING_SIGN_RING_WIDTH
		ring.default_color = HAZARD_WARNING_SIGN_YELLOW_RING
		ring.joint_mode = Line2D.LINE_JOINT_SHARP
		ring.antialiased = false
		ring.position = sign_center
		ring.z_index = 7
		hazard.add_child(ring)
		var warning_sign := _make_sign_sprite(sign_textures[0], HAZARD_WARNING_SIGN_SCALE, 8)
		warning_sign.position = sign_center
		hazard.add_child(warning_sign)
		hazard.set("sign_textures", sign_textures)
		hazard.set(
			"sign_glow_colors",
			[HAZARD_WARNING_SIGN_YELLOW_GLOW, HAZARD_WARNING_SIGN_RED_GLOW]
		)
		hazard.set(
			"sign_ring_colors",
			[HAZARD_WARNING_SIGN_YELLOW_RING, HAZARD_WARNING_SIGN_RED_RING]
		)
		hazard.set("sign_flicker_interval", HAZARD_WARNING_SIGN_FLICKER_INTERVAL)
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(hazard_width, HAZARD_HEIGHT)
	collision.position.y = -HAZARD_HEIGHT * 0.5
	collision.shape = shape
	hazard.add_child(collision)
	hazard.body_entered.connect(_on_hazard_body)
	var actors := gameplay.get_node("Actors") as Node2D
	actors.add_child(hazard)


## Center of the exclamation sign above the spikes: its art bottom hovers
## HAZARD_WARNING_SIGN_HOVER px above the thorn tips.
func _hazard_warning_sign_center_y() -> float:
	var art_bottom_local := (
		HAZARD_WARNING_SIGN_ART_BOTTOM + 0.5 - HAZARD_WARNING_SIGN_TEXTURE_SIZE * 0.5
	) * HAZARD_WARNING_SIGN_SCALE
	var thorn_tip_y := -(HAZARD_VISUAL_HEIGHT - HAZARD_VISUAL_SINK)
	return thorn_tip_y - HAZARD_WARNING_SIGN_HOVER - art_bottom_local


func _ellipse_points(radii: Vector2, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(segments):
		var angle := TAU * float(index) / float(segments)
		points.append(Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points


func _make_sign_sprite(texture: Texture2D, sign_scale: float, sign_z: int) -> Sprite2D:
	var sign_sprite := Sprite2D.new()
	sign_sprite.name = "WarningSign"
	sign_sprite.texture = texture
	sign_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sign_sprite.scale = Vector2.ONE * sign_scale
	sign_sprite.z_index = sign_z
	return sign_sprite


func _load_sign_texture(path: String) -> Texture2D:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null or image.is_empty():
		push_warning("Unable to load sign texture: %s" % path)
		return null
	return ImageTexture.create_from_image(image)


func _add_bridge_warning_sign(ground_x: float, ground_y: float, bridge_center_x: float) -> void:
	if _bridge_sign_texture == null:
		return
	var sign_sprite := _make_sign_sprite(_bridge_sign_texture, 0.48, 9)
	sign_sprite.add_to_group("bridge_warning_signs")
	# Rest the painted mound at the bottom of the sign art on the grass instead of
	# the texture's transparent padding, so the sign is planted, not hovering.
	var texture_height := float(_bridge_sign_texture.get_height())
	var art_bottom_row := _texture_art_bottom_row(_bridge_sign_texture, texture_height - 9.0)
	sign_sprite.position = Vector2(
		ground_x,
		ground_y + BRIDGE_SIGN_GROUND_SINK - (
			art_bottom_row + 1.0 - texture_height * 0.5
		) * sign_sprite.scale.y
	)
	# Leave a muted marker behind after the fight, so the cleared bridge still
	# advertises its event without competing with active hazards.
	var bridge_flag := StringName(
		"bridge_event_cleared_%s_%d" % [str(level_data.level_id), roundi(bridge_center_x)]
	)
	if GameState.has_story_flag(bridge_flag):
		sign_sprite.modulate = Color(0.58, 0.58, 0.58, 0.82)
	add_child(sign_sprite)


## Lowest opaque pixel row of a whole texture (the transparent rows below it do
## not count as the art's resting edge).
static func _texture_art_bottom_row(texture: Texture2D, fallback: float) -> float:
	if texture == null:
		return fallback
	var image := texture.get_image()
	if image == null or image.is_empty():
		return fallback
	for y in range(image.get_height() - 1, -1, -1):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.05:
				return float(y)
	return fallback


## Painted thorn clusters that read as part of the terrain: the forest thorns
## sheet is cropped at runtime, tiled across the span at HAZARD_VISUAL_HEIGHT
## and sunk a little so the biome-coloured ground lip blends the roots into the
## surface. Falls back to flat spikes only when the sheet is missing.
func _create_hazard_thorns(hazard_width: float) -> Node2D:
	var thorns := Node2D.new()
	thorns.name = "HazardThorns"
	thorns.z_index = 1
	var palette := _hazard_palette()
	var tint := level_data.ground_tint
	var base_color := _tint_hazard_color(palette["base"], tint)
	var main_color := _tint_hazard_color(palette["main"], tint)
	var texture := _hazard_thorns_texture()
	if texture != null:
		var texture_size := texture.get_size()
		var art_scale := HAZARD_VISUAL_HEIGHT / maxf(float(texture_size.y), 1.0)
		var sprite := Sprite2D.new()
		sprite.name = "ThornArt"
		sprite.texture = texture
		sprite.centered = true
		sprite.region_enabled = true
		sprite.region_rect = Rect2(
			0.0,
			0.0,
			hazard_width / art_scale,
			float(texture_size.y)
		)
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(art_scale, art_scale)
		sprite.position = Vector2(
			0.0,
			HAZARD_VISUAL_SINK - HAZARD_VISUAL_HEIGHT * 0.5
		)
		# Pull the painted art toward the biome's spike colour so the thorns sit
		# in the terrain instead of popping off it.
		sprite.modulate = Color.WHITE.lerp(main_color, 0.30)
		thorns.add_child(sprite)
	else:
		# Sheet missing: a row of flat spikes keeps the hazard readable.
		var spike_count := maxi(2, ceili(hazard_width / 22.0))
		var pitch := hazard_width / float(spike_count)
		for index in range(spike_count):
			var center_x := -hazard_width * 0.5 + pitch * (float(index) + 0.5)
			_add_hazard_polygon(
				thorns,
				PackedVector2Array([
					Vector2(center_x - pitch * 0.42, 3.0),
					Vector2(center_x, -HAZARD_VISUAL_HEIGHT * 0.7),
					Vector2(center_x + pitch * 0.42, 3.0)
				]),
				main_color
			)
	# A soft biome-coloured strip overlaps the roots and hides the seam between
	# the thorns and the route's top texture.
	var ground_lip := Polygon2D.new()
	ground_lip.name = "GroundLip"
	var lip_points := PackedVector2Array()
	var lip_segments := 8
	for step in range(lip_segments + 1):
		var lip_t := float(step) / float(lip_segments)
		var lip_x := lerpf(-hazard_width * 0.5, hazard_width * 0.5, lip_t)
		var lip_bump := 1.6 if step % 2 == 0 else -0.8
		lip_points.append(Vector2(lip_x, -2.0 + lip_bump))
	lip_points.append(Vector2(hazard_width * 0.5, HAZARD_VISUAL_SINK + 4.0))
	lip_points.append(Vector2(-hazard_width * 0.5, HAZARD_VISUAL_SINK + 4.0))
	ground_lip.polygon = lip_points
	ground_lip.color = base_color
	ground_lip.z_index = 2
	thorns.add_child(ground_lip)
	return thorns


## The thorns sheet cropped to its opaque art and re-pixelated to a coarse
## texel grid, cached for every hazard. The source sheet is pixelated in 6 px
## blocks, which shrink below one screen pixel at HAZARD_VISUAL_HEIGHT (84 px);
## recovering the native grid first and then downsampling to
## HAZARD_THORNS_PIXEL_HEIGHT texels makes every art pixel a chunky ~2.6 px
## block on screen, so the spikes read as crisp pixel art instead of blur.
static func _hazard_thorns_texture() -> Texture2D:
	if _thorns_art_texture != null and is_instance_valid(_thorns_art_texture):
		return _thorns_art_texture
	var file := FileAccess.open(HAZARD_THORNS_SHEET_PATH, FileAccess.READ)
	if file == null:
		return null
	var image := Image.new()
	if image.load_png_from_buffer(file.get_buffer(file.get_length())) != OK:
		return null
	if image.is_empty():
		return null
	var cropped := image.get_region(HAZARD_THORNS_ART_RECT)
	if cropped == null or cropped.is_empty():
		return null
	# Step 1: recover the sheet's native pixel grid (6 px blocks -> 1 px texels).
	var grid_width := maxi(
		1, ceili(float(cropped.get_width()) / float(HAZARD_THORNS_NATIVE_BLOCK))
	)
	var grid_height := maxi(
		1, ceili(float(cropped.get_height()) / float(HAZARD_THORNS_NATIVE_BLOCK))
	)
	cropped.resize(grid_width, grid_height, Image.INTERPOLATE_NEAREST)
	# Step 2: coarsen to the chunky on-screen texel grid, keeping pure palette
	# colours (nearest sampling, no blended in-between shades).
	var pixel_height := HAZARD_THORNS_PIXEL_HEIGHT
	var pixel_width := maxi(
		1, roundi(float(grid_width) * float(pixel_height) / float(grid_height))
	)
	cropped.resize(pixel_width, pixel_height, Image.INTERPOLATE_NEAREST)
	_thorns_art_texture = ImageTexture.create_from_image(cropped)
	return _thorns_art_texture


func _tint_hazard_color(color: Color, tint: Color) -> Color:
	return Color(color.r * tint.r, color.g * tint.g, color.b * tint.b, color.a)


func _hazard_palette() -> Dictionary:
	match level_data.level_order:
		1:
			return {
				"style": 1, "pitch": 22.0, "spike_width": 18.0,
				"base": Color("315522"), "main": Color("5c852c"),
				"highlight": Color("a3bd4a")
			}
		2:
			return {
				"style": 2, "pitch": 26.0, "spike_width": 20.0,
				"base": Color("60462c"), "main": Color("947044"),
				"highlight": Color("c4a36a")
		}
		3:
			return {
				"style": 3, "pitch": 30.0, "spike_width": 25.0,
				"base": Color("45434d"), "main": Color("77727d"),
				"highlight": Color("a6a0a9")
		}
		4:
			return {
				"style": 4, "pitch": 24.0, "spike_width": 18.0,
				"base": Color("393844"), "main": Color("6b687b"),
				"highlight": Color("a09bb3")
		}
		5:
			return {
				"style": 5, "pitch": 34.0, "spike_width": 28.0,
				"base": Color("315d66"), "main": Color("578b91"),
				"highlight": Color("9cc6bd")
			}
		_:
			return {
				"style": 6, "pitch": 28.0, "spike_width": 24.0,
				"base": Color("25505b"), "main": Color("4a858a"),
				"highlight": Color("8bb8af")
			}


func _add_hazard_polygon(parent: Node2D, points: PackedVector2Array, fill: Color) -> void:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = fill
	parent.add_child(polygon)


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

# --- Tree scenery -----------------------------------------------------------
# One sheet holds a broadleaf tree on the left and a conifer on the right. The
# sheet has a solid black background rather than transparency, so each half is
# keyed out and cropped to the tree's real bounds before use: that fixes the
# black box, the half-cut tree and the floating base in one go.
const TREE_SHEET_PATH := "res://assets/backgrounds/tree_scenery_sheet_pixelated.png"
const TREE_COUNT := 16
const TREE_SCALE_MIN := 0.32
const TREE_SCALE_MAX := 0.68
const TREE_EDGE_MARGIN := 120.0
const TREE_Z_INDEX := -15
const TREE_BLACK_CUTOFF := 0.08
## Half the player-s body height (was 75 %, raised by 25 %): the base tucks behind the ground line so
## the tree reads as growing behind the walking surface, not resting on it.
const TREE_SINK := 62.0

static var _tree_textures: Array[Texture2D] = []


## Keys the black background out, splits at the widest empty column gap between
## the two trees and crops each to its own bounds. Splitting at the midpoint
## would cut through the broadleaf, whose crown crosses it. Cached per run.
static func tree_textures() -> Array[Texture2D]:
	if not _tree_textures.is_empty():
		return _tree_textures
	var image := Image.load_from_file(ProjectSettings.globalize_path(TREE_SHEET_PATH))
	if image == null or image.is_empty():
		return _tree_textures
	var width := image.get_width()
	var height := image.get_height()
	for y in range(height):
		for x in range(width):
			var colour := image.get_pixel(x, y)
			if (
				colour.r < TREE_BLACK_CUTOFF
				and colour.g < TREE_BLACK_CUTOFF
				and colour.b < TREE_BLACK_CUTOFF
			):
				image.set_pixel(x, y, Color(colour.r, colour.g, colour.b, 0.0))
	var split := _tree_split_column(image)
	for side in range(2):
		var begin := 0 if side == 0 else split
		var finish := split if side == 0 else width
		var part := image.get_region(Rect2i(begin, 0, finish - begin, height))
		var used := part.get_used_rect()
		if used.size.x <= 0 or used.size.y <= 0:
			continue
		_tree_textures.append(ImageTexture.create_from_image(part.get_region(used)))
	return _tree_textures


## Middle of the widest fully transparent column run: the clean seam between the
## two trees.
static func _tree_split_column(image: Image) -> int:
	var width := image.get_width()
	var height := image.get_height()
	var best_centre := floori(float(width) / 2.0)
	var best_len := 0
	var run_start := -1
	for x in range(width + 1):
		var empty := x < width
		if empty:
			for y in range(height):
				if image.get_pixel(x, y).a > 0.02:
					empty = false
					break
		if empty:
			if run_start < 0:
				run_start = x
		elif run_start >= 0:
			var run_len := x - run_start
			if run_len > best_len:
				best_len = run_len
				best_centre = run_start + floori(float(run_len) / 2.0)
			run_start = -1
	return clampi(best_centre, 1, width - 1)


func spawn_tree_scenery(ground_height: Callable) -> void:
	if not "tree_scenery" in level_data or not level_data.tree_scenery:
		return
	var textures := tree_textures()
	if textures.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(level_data.level_order) * 7919
	var span := maxf(level_data.route_length - TREE_EDGE_MARGIN * 2.0, 1.0)
	for index in range(TREE_COUNT):
		var slot := span / float(TREE_COUNT)
		var x := TREE_EDGE_MARGIN + slot * (float(index) + rng.randf_range(0.2, 0.8))
		var texture: Texture2D = textures[rng.randi_range(0, textures.size() - 1)]
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var tree_scale := rng.randf_range(TREE_SCALE_MIN, TREE_SCALE_MAX)
		sprite.scale = Vector2.ONE * tree_scale
		sprite.centered = false
		sprite.z_index = TREE_Z_INDEX
		# The cropped texture ends at the trunk base, so the bottom edge sits
		# exactly on the walking surface instead of floating above it.
		var ground: float = float(ground_height.call(x))
		sprite.position = Vector2(
			x, ground - texture.get_height() * tree_scale + TREE_SINK
		)
		add_child(sprite)
