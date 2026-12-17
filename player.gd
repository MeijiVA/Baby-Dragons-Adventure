extends CharacterBody2D

signal changed
signal defeated

const SPEED := 180.0
const GROUND_ACCELERATION := 1150.0
const GROUND_FRICTION := 1500.0
const JUMP_VELOCITY := -650.0
const DOUBLE_JUMP_VELOCITY := -560.0
const GRAVITY := 1250.0
const GLIDE_GRAVITY_SCALE := 0.24
const GLIDE_FALL_SPEED := 145.0
const GLIDE_HORIZONTAL_SPEED := 210.0
const GLIDE_HORIZONTAL_ACCELERATION := 720.0
const WALL_SLIDE_SPEED := 112.0
const WALL_GRAB_SLIDE_SPEED := 52.0
const WALL_JUMP_HORIZONTAL_SPEED := 380.0
const WALL_JUMP_VERTICAL_SPEED := -590.0
const WALL_GRAB_LOCKOUT := 0.24
const LEDGE_PROBE_DISTANCE := 42.0
const STANDING_CAPSULE_HEIGHT := 62.0
const CROUCHING_CAPSULE_HEIGHT := 42.0
const STANDING_COLLISION_POSITION := Vector2(0.0, -64.0)
const CROUCHING_COLLISION_POSITION := Vector2(0.0, -44.0)
const SHOT := preload("res://milk_shot.tscn")
const FLAT := preload("res://flat_visuals.gd")
const HURT_TINT := Color(1.0, 0.35, 0.25, 1.0)
const BABY_DRAGON_ATLAS_PATH := "res://assets/sprites/baby_dragon/baby_dragon_atlas.png"
const ATLAS_CELL_SIZE := Vector2(552.0, 472.0)
const ATLAS_FEET_OFFSET := Vector2(0.0, -184.0)
const ATLAS_CHARACTER_HEIGHT := 400.0
const CHARACTER_RENDER_HEIGHT := 143.0
const SPRITE_GROUND_NUDGE := 3.0
const SHOOT_ANIMATION_DURATION := 0.36
const SHOOT_FRAME_DURATION := 0.06
const MELEE_ANIMATION_DURATION := 0.42
const WALK_FRAME_COUNT := 8
const MELEE_FRAME_COUNT := 4
const WALK_STRIDE_LENGTH := 128.0
const WALK_FRAME_STEP_DISTANCE := WALK_STRIDE_LENGTH / WALK_FRAME_COUNT * 0.8
const DASH_DURATION := 0.42
const DASH_FRAME_DURATION := 0.05
const DASH_COOLDOWN := 0.85
const DASH_ACCELERATION_DURATION := 0.08
const DASH_RECOVERY_DURATION := 0.10
const DASH_SPEED := 460.0
const DASH_BOOST_UPGRADE: CombatUpgrade = preload("res://combat_upgrades/dash_boost.tres") as CombatUpgrade
const NORMAL_COLLISION_MASK := 13
const DAMAGEABLE_TARGET_COLLISION_LAYER := 1
## Down ignores only the PLATFORM body under Baby Dragon, and only until he is
## fully below it. The timeout is a safety net so a body can never stay ignored.
const DROP_THROUGH_TIMEOUT := 1.0
const MILK_BURST_CHARGE_TIME := 0.65
## Half-angle in degrees of each side shot of a Split Shot volley.
const MILK_VOLLEY_SPREAD_DEGREES := 18.0
const ATTACK_COOLDOWN := 0.55
const MULTI_SHOT_SPEED_MULTIPLIER := 1.1
const MULTI_SHOT_COOLDOWN_MULTIPLIER := 0.9
const MELEE_ACTIVE_DURATION := 0.24
const SPIKE_MELEE_BOUNCE_VELOCITY := -420.0
const CHARGE_PARTICLE_COUNT := 4
const FOOT_ORIGIN_OFFSET := Vector2(0.0, 46.0)
const MUZZLE_HORIZONTAL_OFFSET := Vector2(48.0, -54.0)
const MUZZLE_UP_OFFSET := Vector2(0.0, -110.0)
const MUZZLE_DOWN_OFFSET := Vector2(0.0, -8.0)
const MELEE_HORIZONTAL_OFFSET := Vector2(74.0, -64.0)
const MELEE_UP_OFFSET := Vector2(0.0, -112.0)
const MELEE_DOWN_OFFSET := Vector2(0.0, -4.0)
const CHARGE_HORIZONTAL_OFFSET := Vector2(56.0, -54.0)
const CHARGE_UP_OFFSET := Vector2(0.0, -100.0)
const CHARGE_DOWN_OFFSET := Vector2(0.0, -8.0)
const DASH_TRAIL_OFFSET := Vector2(58.0, -32.0)
const HURT_EFFECT_OFFSET := Vector2(0.0, -54.0)
const LIFE_LOSS_FALL_DURATION := 0.72
const LIFE_LOSS_ANIMATION_DURATION := 2.0
const LIFE_LOSS_DAMAGE_ROW_DURATION := 0.64
const LIFE_LOSS_KNOCKBACK := Vector2(210.0, -340.0)
var facing := 1
var invulnerable := 0.0
var attack_cooldown := 0.0
var shot_charge := 0.0
var charging_shot := false
var charging_melee := false
var last_attack_direction := Vector2.RIGHT
var animation_state := ""
var animation_clock := 0.0
var idle_clock := 0.0
var hurt_animation_active := false
var shoot_animation_active := false
var shoot_animation_clock := 0.0
var melee_animation_active := false
var melee_animation_clock := 0.0
var hurt_flash := 0.0
var walk_distance := 0.0
var dash_active := false
var dash_clock := 0.0
var dash_cooldown := 0.0
var dash_direction := 1
var dash_start_velocity := 0.0
var dash_duration := DASH_DURATION
var _base_sprite_scale := Vector2.ONE
var _animation_frames: Dictionary = {}
var _player_sprite_frames := SpriteFrames.new()
var _atlas_texture: Texture2D
var _normalized_sprite_scale := Vector2.ONE
var double_jump_available := false
var is_gliding := false
var is_wall_grabbing := false
var wall_grab_lockout := 0.0
var _wall_grab_normal := Vector2.ZERO
var is_crouching := false
var is_ledge_grabbing := false
var _ledge_wall_normal := Vector2.ZERO
var _collision_shape: CollisionShape2D
var _standing_capsule: CapsuleShape2D
var _crouching_capsule: CapsuleShape2D
var _melee_shape: RectangleShape2D
var _ledge_high_probe: RayCast2D
var _ledge_low_probe: RayCast2D
var jump_was_down := false
var dash_was_down := false
var drop_down_was_down := false
var drop_through_body: Node = null
var drop_through_clock := 0.0
var shoot_was_down := false
var melee_was_down := false
var jump_buffer_time := 0.0
var coyote_time := 0.0
var knockback_time := 0.0
var melee_charge := 0.0
var melee_area: Area2D
var charge_particles: Node2D
var effect_markers: Dictionary = {}
var charge_particle_orbs: Array[Polygon2D] = []
var charge_particle_clock := 0.0
var life_loss_animation_active := false
var life_loss_animation_time := 0.0
var _normal_collision_layer := 1
var _invulnerability_collision_suppressed := false
var _life_loss_collision_layer := 0
var _life_loss_collision_mask := 0
var _life_loss_collision_disabled := false
var blockout_body_visual: Polygon2D
var blockout_test_mode := false
var _melee_hit_targets: Dictionary = {}
var _melee_swing_damage := 1
var debug_flight := false
var debug_invulnerable := false
var ground_alignment_debug := false
var _opaque_bottom_row_cache: Dictionary = {}
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	sprite.position = Vector2.ZERO
	# The atlas is pixel art; nearest keeps the pixels crisp when scaled.
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_base_sprite_scale = Vector2.ONE
	_player_sprite_frames.remove_animation("default")
	_animation_frames["walk"] = _build_atlas_frames("walk", 0, 8, true, 12.0)
	_animation_frames["idle"] = _build_atlas_frames("idle", 1, 4, true, 4.0)
	_animation_frames["glide"] = _build_atlas_frames("glide", 2, 4, true, 8.0)
	_animation_frames["dash"] = _build_atlas_frames("dash", 3, 6, false, 14.0)
	_animation_frames["hurt_damage"] = _build_atlas_frames("hurt_damage", 4, 4, false, 10.0)
	_animation_frames["hurt_knockdown"] = _build_atlas_frames("hurt_knockdown", 5, 5, false, 10.0)
	_animation_frames["hurt"] = _animation_frames["hurt_damage"] + _animation_frames["hurt_knockdown"]
	var life_loss_frames: Array = _animation_frames["hurt_damage"].duplicate()
	life_loss_frames.append(_animation_frames["hurt_knockdown"][4])
	_animation_frames["life_loss"] = life_loss_frames
	_animation_frames["melee"] = _build_atlas_frames("melee", 6, 4, false, 14.0)
	_animation_frames["melee_charged"] = _build_atlas_frames("melee_charged", 7, 3, true, 8.0)
	_animation_frames["shoot"] = _build_atlas_frames("shoot", 8, 4, false, 12.0)
	_animation_frames["shoot_charged"] = _build_atlas_frames("shoot_charged", 9, 4, false, 10.0)
	_animation_frames["melee_charge"] = _animation_frames["melee_charged"]
	_animation_frames["shoot_charge"] = _animation_frames["shoot_charged"]
	_animation_frames["run"] = _animation_frames["walk"]
	_animation_frames["jump"] = _animation_frames["glide"]
	sprite.region_enabled = false
	_collision_shape = $CollisionShape2D
	_normal_collision_layer = collision_layer
	_life_loss_collision_layer = collision_layer
	_life_loss_collision_mask = collision_mask
	_standing_capsule = (_collision_shape.shape as CapsuleShape2D).duplicate() as CapsuleShape2D
	_standing_capsule.height = STANDING_CAPSULE_HEIGHT
	_crouching_capsule = _standing_capsule.duplicate() as CapsuleShape2D
	_crouching_capsule.height = CROUCHING_CAPSULE_HEIGHT
	_collision_shape.shape = _standing_capsule
	_collision_shape.position = STANDING_COLLISION_POSITION
	_create_traversal_probes()
	_create_melee_area()
	_create_effect_markers()
	_create_charge_particle_effect()
	if GameState.dash_active():
		dash_duration = DASH_BOOST_UPGRADE.value
	update_animation(0.0)
	reset_physics_interpolation()


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F10:
		ground_alignment_debug = not ground_alignment_debug
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_F9:
		sprite.texture_filter = (
			CanvasItem.TEXTURE_FILTER_LINEAR
			if sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
			else CanvasItem.TEXTURE_FILTER_NEAREST
		)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not ground_alignment_debug or not is_instance_valid(sprite):
		return
	var collision_bottom := _collision_bottom_local_y()
	var sprite_bottom := _sprite_bottom_local_y()
	draw_line(
		Vector2(-52.0, collision_bottom),
		Vector2(52.0, collision_bottom),
		Color(0.22, 1.0, 0.40, 0.95),
		2.0
	)
	draw_line(
		Vector2(-52.0, sprite_bottom),
		Vector2(52.0, sprite_bottom),
		Color(1.0, 0.28, 0.22, 0.95),
		2.0
	)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(-124.0, minf(collision_bottom, sprite_bottom) - 10.0),
		"Sprite/shape gap: %.1f px" % (collision_bottom - sprite_bottom),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		14,
		Color.WHITE
	)


func _collision_bottom_local_y() -> float:
	if not is_instance_valid(_collision_shape) or _collision_shape.shape == null:
		return 0.0
	return (
		_collision_shape.position.y
		+ _collision_shape.shape.get_rect().end.y * absf(_collision_shape.scale.y)
	)


func _sprite_bottom_local_y() -> float:
	if sprite.texture == null:
		return sprite.position.y
	var frame_size := sprite.texture.get_size()
	var pixel_row := _lowest_opaque_row(sprite.texture)
	var pixel_offset := float(pixel_row) + 0.5 - frame_size.y * 0.5
	return sprite.position.y + sprite.offset.y * sprite.scale.y + pixel_offset * sprite.scale.y


func _lowest_opaque_row(texture: Texture2D) -> int:
	var texture_id := texture.get_instance_id()
	if _opaque_bottom_row_cache.has(texture_id):
		return int(_opaque_bottom_row_cache[texture_id])
	var image := texture.get_image()
	if image == null or image.is_empty():
		return maxi(roundi(texture.get_size().y) - 1, 0)
	var size := texture.get_size()
	var region_origin := Vector2i.ZERO
	if texture is AtlasTexture:
		var atlas_texture := texture as AtlasTexture
		if image.get_width() > size.x or image.get_height() > size.y:
			region_origin = Vector2i(atlas_texture.region.position)
	for y in range(roundi(size.y) - 1, -1, -1):
		for x in range(roundi(size.x)):
			var pixel_x := region_origin.x + x
			var pixel_y := region_origin.y + y
			if pixel_x < image.get_width() and pixel_y < image.get_height():
				if image.get_pixel(pixel_x, pixel_y).a > 0.05:
					_opaque_bottom_row_cache[texture_id] = y
					return y
	var fallback_row := maxi(roundi(size.y) - 1, 0)
	_opaque_bottom_row_cache[texture_id] = fallback_row
	return fallback_row


func _align_sprite_to_collision_bottom() -> void:
	if not is_instance_valid(sprite) or sprite.texture == null:
		return
	sprite.position.y += _collision_bottom_local_y() - _sprite_bottom_local_y() + SPRITE_GROUND_NUDGE

func _build_atlas_frames(
	animation_name: String,
	row: int,
	frame_count: int,
	loop: bool,
	fps: float
) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	if frame_count <= 0:
		return []
	if _atlas_texture == null:
		var atlas_file := FileAccess.open(BABY_DRAGON_ATLAS_PATH, FileAccess.READ)
		if atlas_file == null:
			push_warning("Could not open player animation atlas: %s" % BABY_DRAGON_ATLAS_PATH)
			return []
		var atlas_image := Image.new()
		var image_error := atlas_image.load_png_from_buffer(
			atlas_file.get_buffer(atlas_file.get_length())
		)
		if image_error != OK:
			push_warning("Could not decode player animation atlas PNG (error %d)" % image_error)
			return []
		_atlas_texture = ImageTexture.create_from_image(atlas_image)
	var atlas := _atlas_texture
	_player_sprite_frames.add_animation(animation_name)
	_player_sprite_frames.set_animation_loop(animation_name, loop)
	_player_sprite_frames.set_animation_speed(animation_name, fps)
	for index in range(frame_count):
		var frame := AtlasTexture.new()
		frame.atlas = atlas
		frame.region = Rect2(
			Vector2(float(index) * ATLAS_CELL_SIZE.x, float(row) * ATLAS_CELL_SIZE.y),
			ATLAS_CELL_SIZE
		)
		frame.filter_clip = true
		frames.append(frame)
		_player_sprite_frames.add_frame(animation_name, frame)
	return frames

func _create_melee_area() -> void:
	melee_area = Area2D.new()
	melee_area.name = "MeleeArea"
	melee_area.collision_layer = 0
	melee_area.collision_mask = 2
	melee_area.monitoring = false
	var collision := CollisionShape2D.new()
	_melee_shape = RectangleShape2D.new()
	_melee_shape.size = Vector2(164.0, 118.0)
	collision.shape = _melee_shape
	collision.name = "CollisionShape2D"
	melee_area.add_child(collision)
	melee_area.area_entered.connect(_on_melee_area_entered)
	add_child(melee_area)


func _create_charge_particle_effect() -> void:
	charge_particles = Node2D.new()
	charge_particles.name = "ChargeParticles"
	charge_particles.visible = false
	charge_particles.z_index = 4
	(effect_markers["ChargeOrigin"] as Marker2D).add_child(charge_particles)
	for index in range(CHARGE_PARTICLE_COUNT):
		var particle := Polygon2D.new()
		particle.name = "Spark%d" % index
		particle.polygon = PackedVector2Array([
			Vector2(0.0, -5.0),
			Vector2(3.0, 0.0),
			Vector2(0.0, 5.0),
			Vector2(-3.0, 0.0)
		])
		particle.color = Color(1.0, 0.53, 0.12, 0.95)
		charge_particles.add_child(particle)
		charge_particle_orbs.append(particle)


func _create_effect_markers() -> void:
	var definitions := {
		"FootOrigin": FOOT_ORIGIN_OFFSET,
		"MuzzleOrigin": MUZZLE_HORIZONTAL_OFFSET,
		"MeleeOrigin": MELEE_HORIZONTAL_OFFSET,
		"ChargeOrigin": CHARGE_HORIZONTAL_OFFSET,
		"DashTrailOrigin": Vector2(-DASH_TRAIL_OFFSET.x, DASH_TRAIL_OFFSET.y),
		"HurtOrigin": HURT_EFFECT_OFFSET
	}
	for marker_name in definitions:
		var marker := Marker2D.new()
		marker.name = marker_name
		marker.position = definitions[marker_name]
		add_child(marker)
		effect_markers[marker_name] = marker


func _position_directional_marker(
	marker_name: String,
	direction: Vector2,
	horizontal_offset: Vector2,
	up_offset: Vector2,
	down_offset: Vector2
) -> void:
	var marker := effect_markers.get(marker_name) as Marker2D
	if absf(direction.y) > 0.5:
		marker.position = up_offset if direction.y < 0.0 else down_offset
	else:
		var horizontal_direction := signf(direction.x)
		if horizontal_direction == 0.0:
			horizontal_direction = float(facing)
		marker.position = Vector2(
			absf(horizontal_offset.x) * horizontal_direction,
			horizontal_offset.y
		)


func _marker_global_position(marker_name: String) -> Vector2:
	var marker := effect_markers.get(marker_name) as Marker2D
	return marker.global_position if is_instance_valid(marker) else global_position


func _update_charge_particle_effect(delta: float) -> void:
	var active := charging_shot or charging_melee
	charge_particles.visible = active
	if not active:
		return
	charge_particle_clock += delta
	var direction := get_attack_direction()
	_position_directional_marker(
		"MuzzleOrigin",
		direction,
		MUZZLE_HORIZONTAL_OFFSET,
		MUZZLE_UP_OFFSET,
		MUZZLE_DOWN_OFFSET
	)
	_position_directional_marker(
		"MeleeOrigin",
		direction,
		MELEE_HORIZONTAL_OFFSET,
		MELEE_UP_OFFSET,
		MELEE_DOWN_OFFSET
	)
	var intensity := (
		clampf(shot_charge / MILK_BURST_CHARGE_TIME, 0.0, 1.0)
		if charging_shot
		else clampf(melee_charge / 0.35, 0.0, 1.0)
	)
	var source_marker := (
		effect_markers["MeleeOrigin"] as Marker2D
		if charging_melee
		else effect_markers["MuzzleOrigin"] as Marker2D
	)
	(effect_markers["ChargeOrigin"] as Marker2D).position = source_marker.position
	for index in range(charge_particle_orbs.size()):
		var angle := TAU * float(index) / float(CHARGE_PARTICLE_COUNT) - charge_particle_clock * 3.2
		var radius := 8.0 + intensity * 9.0 + sin(charge_particle_clock * 5.0 + float(index)) * 2.0
		var particle := charge_particle_orbs[index]
		particle.position = Vector2(cos(angle), sin(angle)) * radius
		particle.scale = Vector2.ONE * (0.75 + intensity * 0.55)
		particle.color = Color(1.0, 0.32, 0.08, 0.95).lerp(
			Color(1.0, 0.9, 0.25, 1.0),
			intensity
		)


func set_blockout_test_mode(enabled: bool = true) -> void:
	# Flat shapes are the only player rendering; the artwork is never shown.
	blockout_test_mode = enabled
	sprite.visible = false
	if not is_instance_valid(blockout_body_visual):
		blockout_body_visual = Polygon2D.new()
		blockout_body_visual.name = "BlockoutBody"
		blockout_body_visual.color = FLAT.PLAYER
		blockout_body_visual.z_index = 1
		var facing_mark := Polygon2D.new()
		facing_mark.name = "BlockoutFacing"
		facing_mark.color = FLAT.PLAYER_DETAIL
		blockout_body_visual.add_child(facing_mark)
		add_child(blockout_body_visual)
	_update_blockout_body_visual()
	blockout_body_visual.visible = true


func _update_blockout_body_visual() -> void:
	if not is_instance_valid(blockout_body_visual):
		return
	var bounds := _collision_shape.shape.get_rect()
	var scaled_min := bounds.position * _collision_shape.scale
	var scaled_size := bounds.size * _collision_shape.scale.abs()
	blockout_body_visual.position = _collision_shape.position + scaled_min
	blockout_body_visual.polygon = PackedVector2Array([
		Vector2.ZERO,
		Vector2(scaled_size.x, 0.0),
		scaled_size,
		Vector2(0.0, scaled_size.y)
	])
	_update_blockout_facing(scaled_size)


## A bright bar on the leading edge keeps facing readable on a plain rectangle.
func _update_blockout_facing(scaled_size: Vector2) -> void:
	var facing_mark := blockout_body_visual.get_node_or_null("BlockoutFacing") as Polygon2D
	if not is_instance_valid(facing_mark):
		return
	var bar_size := Vector2(9.0, scaled_size.y * 0.5)
	var inset := 7.0
	var bar_x := (scaled_size.x - bar_size.x - inset) if facing > 0 else inset
	facing_mark.polygon = FLAT.rect_points(
		bar_size,
		Vector2(bar_x, (scaled_size.y - bar_size.y) * 0.5)
	)


func _create_traversal_probes() -> void:
	_ledge_high_probe = RayCast2D.new()
	_ledge_high_probe.name = "LedgeHighProbe"
	_ledge_high_probe.position = Vector2(0.0, -104.0)
	_ledge_high_probe.collision_mask = 12
	_ledge_high_probe.enabled = true
	add_child(_ledge_high_probe)
	_ledge_low_probe = RayCast2D.new()
	_ledge_low_probe.name = "LedgeLowProbe"
	_ledge_low_probe.position = Vector2(0.0, -48.0)
	_ledge_low_probe.collision_mask = 12
	_ledge_low_probe.enabled = true
	add_child(_ledge_low_probe)


func _update_crouching(requested: bool) -> void:
	if requested and not is_crouching:
		is_crouching = true
		_collision_shape.shape = _crouching_capsule
		_collision_shape.position = CROUCHING_COLLISION_POSITION
	elif not requested and is_crouching and _can_stand_up():
		is_crouching = false
		_collision_shape.shape = _standing_capsule
		_collision_shape.position = STANDING_COLLISION_POSITION
	_update_blockout_body_visual()


func _can_stand_up() -> bool:
	var previous_shape: Shape2D = _collision_shape.shape
	var previous_position := _collision_shape.position
	_collision_shape.shape = _standing_capsule
	_collision_shape.position = STANDING_COLLISION_POSITION
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _standing_capsule
	query.transform = _collision_shape.global_transform
	query.collision_mask = collision_mask
	query.margin = 0.0
	query.exclude = [get_rid()]
	var overlaps := get_world_2d().direct_space_state.intersect_shape(query, 1)
	_collision_shape.shape = previous_shape
	_collision_shape.position = previous_position
	return overlaps.is_empty()


func _can_grab_ledge(wall_normal: Vector2) -> bool:
	var toward_wall := -wall_normal.x
	_ledge_high_probe.target_position = Vector2(toward_wall * LEDGE_PROBE_DISTANCE, 0.0)
	_ledge_low_probe.target_position = Vector2(toward_wall * LEDGE_PROBE_DISTANCE, 0.0)
	_ledge_high_probe.force_raycast_update()
	_ledge_low_probe.force_raycast_update()
	return _ledge_low_probe.is_colliding() and not _ledge_high_probe.is_colliding()


func _perform_wall_jump(wall_normal: Vector2) -> void:
	if absf(wall_normal.x) < 0.5:
		return
	velocity = Vector2(
		wall_normal.x * WALL_JUMP_HORIZONTAL_SPEED,
		WALL_JUMP_VERTICAL_SPEED
	)
	facing = 1 if wall_normal.x > 0.0 else -1
	sprite.flip_h = facing < 0
	is_ledge_grabbing = false
	is_wall_grabbing = false
	_ledge_wall_normal = Vector2.ZERO
	_wall_grab_normal = Vector2.ZERO
	wall_grab_lockout = WALL_GRAB_LOCKOUT
	double_jump_available = GameState.double_jump_active()
	coyote_time = 0.0
	dash_active = false
	AudioManager.play_sfx("jump")
	_spawn_dust(_marker_global_position("FootOrigin"))


func _get_grabbable_wall_normal() -> Vector2:
	for index in range(get_slide_collision_count()):
		var collision := get_slide_collision(index)
		var collider := collision.get_collider() as Node
		var normal := collision.get_normal()
		if (
			is_instance_valid(collider)
			and collider.is_in_group("wall_grabbable")
			and absf(normal.x) >= 0.5
		):
			return normal
	return Vector2.ZERO


func _can_enter_wall_grab(wall_normal: Vector2, axis: float) -> bool:
	return (
		GameState.wall_grips_active()
		and wall_grab_lockout <= 0.0
		and absf(wall_normal.x) >= 0.5
		and axis * wall_normal.x < -0.05
	)


func _begin_wall_grab(wall_normal: Vector2) -> void:
	is_wall_grabbing = true
	_wall_grab_normal = wall_normal
	double_jump_available = GameState.double_jump_active()
	facing = 1 if wall_normal.x < 0.0 else -1
	sprite.flip_h = facing < 0
	velocity.x = 0.0
	velocity.y = WALL_GRAB_SLIDE_SPEED


func _can_double_jump() -> bool:
	return GameState.double_jump_active() and double_jump_available and not is_on_floor()


func _can_glide(jump_held: bool) -> bool:
	return (
		GameState.wings_active()
		and jump_held
		and not is_on_floor()
		and not is_ledge_grabbing
		and not is_wall_grabbing
		and not dash_active
		and not is_crouching
		and velocity.y > 0.0
	)


## Down drops only when the floor under Baby Dragon is a one-way PLATFORM.
## Only that single body is ignored, so solid WALL terrain and the main ground
## stay solid even while dropping.
func _begin_drop_through() -> void:
	var platform := _floor_body()
	if not is_instance_valid(platform) or not platform.is_in_group("drop_through"):
		return
	if is_instance_valid(drop_through_body):
		remove_collision_exception_with(drop_through_body)
	drop_through_body = platform
	drop_through_clock = DROP_THROUGH_TIMEOUT
	add_collision_exception_with(platform)
	velocity.y = 180.0
	is_ledge_grabbing = false
	is_wall_grabbing = false


func _floor_body() -> Node:
	for index in range(get_slide_collision_count()):
		var slide := get_slide_collision(index)
		if slide.get_normal().y <= -0.7:
			return slide.get_collider()
	return null


## Restores collision with the platform once Baby Dragon is fully below it, so
## he is never pushed back out while overlapping it.
func _update_drop_through(delta: float) -> void:
	if not is_instance_valid(drop_through_body):
		return
	drop_through_clock -= delta
	if drop_through_clock <= 0.0 or _is_fully_below(drop_through_body):
		remove_collision_exception_with(drop_through_body)
		drop_through_body = null
		drop_through_clock = 0.0


func _is_fully_below(body: Node) -> bool:
	var platform_bottom := NAN
	for child in body.get_children():
		var shape_node := child as CollisionShape2D
		if not is_instance_valid(shape_node):
			continue
		var half_height := 0.0
		if shape_node.shape is RectangleShape2D:
			half_height = (
				(shape_node.shape as RectangleShape2D).size.y
				* 0.5
				* absf(shape_node.scale.y)
			)
		platform_bottom = shape_node.global_position.y + half_height
		break
	if is_nan(platform_bottom):
		return true
	var bounds := _collision_shape.shape.get_rect()
	var player_half_height := bounds.size.y * 0.5 * absf(_collision_shape.scale.y)
	var player_top := global_position.y + _collision_shape.position.y - player_half_height
	return player_top > platform_bottom + 8.0


func get_attack_direction() -> Vector2:
	var aim_up := Input.is_action_pressed("aim_up")
	var aim_down := Input.is_action_pressed("drop_down")
	if aim_up and not aim_down:
		return Vector2.UP
	if aim_down and not aim_up:
		return Vector2.DOWN
	return Vector2(facing, 0.0)


func _physics_process(delta: float) -> void:
	if life_loss_animation_active:
		_update_life_loss_animation(delta)
		return
	if GameState.paused:
		return
	dash_duration = DASH_BOOST_UPGRADE.value if GameState.dash_active() else DASH_DURATION
	invulnerable = maxf(0.0, invulnerable - delta)
	if invulnerable <= 0.0:
		_set_invulnerability_collision_suppressed(false)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	wall_grab_lockout = maxf(0.0, wall_grab_lockout - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	knockback_time = maxf(0.0, knockback_time - delta)
	_update_drop_through(delta)
	if not debug_flight:
		collision_mask = NORMAL_COLLISION_MASK
	if shoot_animation_active:
		shoot_animation_clock += delta
		if shoot_animation_clock >= SHOOT_ANIMATION_DURATION:
			shoot_animation_active = false
	if melee_animation_active:
		melee_animation_clock += delta
		if melee_animation_clock >= MELEE_ANIMATION_DURATION:
			melee_animation_active = false
	var shoot_down := Input.is_action_pressed("shoot")
	var shoot_pressed := shoot_down and not shoot_was_down
	var shoot_released := not shoot_down and shoot_was_down
	shoot_was_down = shoot_down
	if (
		shoot_pressed
		and attack_cooldown <= 0.0
		and not charging_melee
		and GameState.milk > 0
	):
		charging_shot = true
		shot_charge = 0.0
	if charging_shot:
		shot_charge += delta
	if shoot_released and charging_shot:
		fire(
			shot_charge >= MILK_BURST_CHARGE_TIME
			and GameState.milk >= 3
		)
		charging_shot = false
	var drop_down_down := Input.is_action_pressed("drop_down")
	var drop_down_pressed := drop_down_down and not drop_down_was_down
	drop_down_was_down = drop_down_down
	if (
		drop_down_pressed
		and is_on_floor()
		and not Input.is_action_pressed("shoot")
		and not Input.is_action_pressed("melee")
	):
		_begin_drop_through()
	if debug_flight:
		_update_debug_flight(delta)
		return
	var axis := Input.get_axis("move_left", "move_right")
	var jump_down := Input.is_action_pressed("jump")
	var jump_pressed := jump_down and not jump_was_down
	if jump_pressed:
		jump_buffer_time = 0.14
	else:
		jump_buffer_time = maxf(0.0, jump_buffer_time - delta)
	var crouch_requested := (
		Input.is_action_pressed("crouch")
		and is_on_floor()
		and not dash_active
	)
	_update_crouching(crouch_requested)
	if is_on_floor():
		coyote_time = 0.12
		double_jump_available = GameState.double_jump_active()
	else:
		coyote_time = maxf(0.0, coyote_time - delta)

	var wall_jump_requested := false
	var wall_jump_normal := _ledge_wall_normal
	var wall_slide_active := false
	if is_wall_grabbing:
		if jump_buffer_time > 0.0:
			wall_jump_requested = true
			wall_jump_normal = _wall_grab_normal
		elif (
			_get_grabbable_wall_normal() == Vector2.ZERO
			or not _can_enter_wall_grab(_wall_grab_normal, axis)
		):
			is_wall_grabbing = false
			_wall_grab_normal = Vector2.ZERO
	elif is_ledge_grabbing:
		if jump_buffer_time > 0.0 and not is_crouching:
			wall_jump_requested = true
		elif axis * _ledge_wall_normal.x > 0.05:
			is_ledge_grabbing = false
	elif (
		not is_on_floor()
		and is_on_wall()
		and not is_crouching
		and not dash_active
	):
		var wall_normal := get_wall_normal()
		var grabbable_wall_normal := _get_grabbable_wall_normal()
		if (
			GameState.wall_grips_active()
			and grabbable_wall_normal != Vector2.ZERO
			and _can_enter_wall_grab(grabbable_wall_normal, axis)
		):
			_begin_wall_grab(grabbable_wall_normal)
		elif axis * wall_normal.x < -0.05:
			wall_jump_normal = wall_normal
			if jump_buffer_time > 0.0:
				wall_jump_requested = true
			elif velocity.y > 0.0:
				if _can_grab_ledge(wall_normal):
					is_ledge_grabbing = true
					_ledge_wall_normal = wall_normal
					velocity = Vector2.ZERO
				else:
					wall_slide_active = true

	var current_speed := SPEED * (1.22 if Input.is_action_pressed("run") else 1.0)
	if is_crouching:
		current_speed *= 0.42
	if absf(axis) > 0.05 and not dash_active and not is_ledge_grabbing:
		facing = 1 if axis > 0 else -1
		sprite.flip_h = facing < 0
	var dash_down := Input.is_action_pressed("dash")
	var dash_pressed := dash_down and not dash_was_down
	dash_was_down = dash_down
	var wall_dash_direction := 0
	if dash_pressed and is_wall_grabbing:
		wall_dash_direction = int(signf(_wall_grab_normal.x))
		is_wall_grabbing = false
		_wall_grab_normal = Vector2.ZERO
		wall_grab_lockout = WALL_GRAB_LOCKOUT
		wall_jump_requested = false
	if (
		dash_pressed
		and not dash_active
		and not is_crouching
		and not is_ledge_grabbing
		and dash_cooldown <= 0.0
	):
		dash_direction = wall_dash_direction if wall_dash_direction != 0 else facing
		dash_start_velocity = velocity.x
		dash_clock = 0.0
		dash_cooldown = DASH_COOLDOWN
		dash_active = true
		AudioManager.play_sfx("dash")
		var dash_marker := effect_markers["DashTrailOrigin"] as Marker2D
		dash_marker.position = Vector2(
			-DASH_TRAIL_OFFSET.x * float(dash_direction),
			DASH_TRAIL_OFFSET.y
		)
		_spawn_player_effect(
			"DashTrailOrigin",
			Color(0.35, 0.88, 1.0, 1.0),
			10,
			340.0,
			0.22
		)
	if is_wall_grabbing and not wall_jump_requested:
		velocity.x = 0.0
	elif is_ledge_grabbing and not wall_jump_requested:
		velocity = Vector2.ZERO
	elif dash_active:
		dash_clock += delta
		if dash_clock >= dash_duration:
			dash_active = false
			velocity.x = dash_direction * current_speed
		else:
			var target_velocity := dash_direction * DASH_SPEED
			if dash_clock < DASH_ACCELERATION_DURATION:
				var acceleration_progress := clampf(dash_clock / DASH_ACCELERATION_DURATION, 0.0, 1.0)
				acceleration_progress = acceleration_progress * acceleration_progress * (3.0 - 2.0 * acceleration_progress)
				velocity.x = lerpf(dash_start_velocity, target_velocity, acceleration_progress)
			elif dash_clock > dash_duration - DASH_RECOVERY_DURATION:
				var recovery_progress := clampf((dash_clock - (dash_duration - DASH_RECOVERY_DURATION)) / DASH_RECOVERY_DURATION, 0.0, 1.0)
				recovery_progress = recovery_progress * recovery_progress * (3.0 - 2.0 * recovery_progress)
				velocity.x = lerpf(target_velocity, dash_direction * current_speed, recovery_progress)
			else:
				velocity.x = target_velocity
	elif knockback_time > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * 0.35 * delta)
	else:
		var horizontal_target := axis * current_speed
		var horizontal_acceleration := GROUND_ACCELERATION
		if _can_glide(jump_down):
			horizontal_target = axis * GLIDE_HORIZONTAL_SPEED
			horizontal_acceleration = GLIDE_HORIZONTAL_ACCELERATION
		velocity.x = (
			move_toward(velocity.x, horizontal_target, horizontal_acceleration * delta)
			if absf(axis) > 0.05
			else move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)
		)
	is_gliding = _can_glide(jump_down)
	if not is_on_floor() and not is_ledge_grabbing and not is_wall_grabbing:
		velocity.y += GRAVITY * (GLIDE_GRAVITY_SCALE if is_gliding else 1.0) * delta
		if is_gliding:
			velocity.y = minf(velocity.y, GLIDE_FALL_SPEED)
		if wall_slide_active:
			velocity.y = minf(velocity.y, WALL_SLIDE_SPEED)

	if wall_jump_requested:
		_perform_wall_jump(wall_jump_normal)
		jump_buffer_time = 0.0
		is_gliding = false
	elif jump_buffer_time > 0.0 and not is_crouching:
		if coyote_time > 0.0:
			velocity.y = JUMP_VELOCITY
			jump_buffer_time = 0.0
			coyote_time = 0.0
			double_jump_available = GameState.double_jump_active()
			is_ledge_grabbing = false
			is_gliding = false
			AudioManager.play_sfx("jump")
			_spawn_dust(_marker_global_position("FootOrigin"))
		elif _can_double_jump():
			velocity.y = DOUBLE_JUMP_VELOCITY
			jump_buffer_time = 0.0
			double_jump_available = false
			is_ledge_grabbing = false
			is_gliding = false
			AudioManager.play_sfx("jump")
			_spawn_dust(_marker_global_position("FootOrigin"))
	if not jump_down and jump_was_down and velocity.y < 0.0:
		# Releasing jump during ascent produces a controllable short hop.
		velocity.y *= 0.5
	jump_was_down = jump_down
	var melee_down := Input.is_action_pressed("melee")
	var melee_pressed := melee_down and not melee_was_down
	var melee_released := not melee_down and melee_was_down
	if melee_pressed:
		melee_charge = 0.0
		if (
			GameState.claw_charge_active()
			and attack_cooldown <= 0.0
			and not charging_shot
		):
			charging_melee = true
	if melee_down and charging_melee:
		melee_charge += delta
	melee_was_down = melee_down
	if (
		melee_pressed
		and not GameState.claw_charge_active()
		and attack_cooldown <= 0.0
		and not charging_shot
	):
		perform_melee(false, get_attack_direction())
	elif (
		melee_released
		and charging_melee
		and attack_cooldown <= 0.0
	):
		perform_melee(melee_charge >= 0.35, get_attack_direction())
	if melee_released:
		charging_melee = false
	_update_charge_particle_effect(delta)
	var previous_x := global_position.x
	var floor_before_move := is_on_floor()
	move_and_slide()
	if not floor_before_move and is_on_floor():
		_spawn_dust(_marker_global_position("FootOrigin"))
	if is_on_floor():
		walk_distance += absf(global_position.x - previous_x)
	update_animation(delta)
	if global_position.y > 900:
		hit_by_hazard(Vector2.ZERO, true)

func fire(burst: bool = false, aim_direction: Vector2 = Vector2.ZERO) -> void:
	var milk_cost := 3 if burst else 1
	if attack_cooldown > 0.0 or charging_melee or GameState.milk < milk_cost:
		return
	if aim_direction == Vector2.ZERO:
		aim_direction = get_attack_direction()
	last_attack_direction = aim_direction.normalized()
	_position_directional_marker(
		"MuzzleOrigin",
		last_attack_direction,
		MUZZLE_HORIZONTAL_OFFSET,
		MUZZLE_UP_OFFSET,
		MUZZLE_DOWN_OFFSET
	)
	GameState.milk -= milk_cost
	attack_cooldown = ATTACK_COOLDOWN * (
		MULTI_SHOT_COOLDOWN_MULTIPLIER
		if GameState.multi_shot_active() and not burst
		else 1.0
	)
	shoot_animation_active = true
	shoot_animation_clock = 0.0
	melee_animation_active = false
	if burst or not GameState.multi_shot_active():
		_spawn_milk_projectile(burst, aim_direction)
	else:
		# Split Shot: three wider-angle projectiles share one hit record, so an
		# enemy takes only one damage from the complete volley.
		var volley_hits: Dictionary = {}
		_spawn_milk_projectile(false, aim_direction, -MILK_VOLLEY_SPREAD_DEGREES, volley_hits)
		_spawn_milk_projectile(false, aim_direction, 0.0, volley_hits)
		_spawn_milk_projectile(false, aim_direction, MILK_VOLLEY_SPREAD_DEGREES, volley_hits)
	shot_charge = 0.0
	charging_shot = false
	AudioManager.play_sfx("shoot")
	_spawn_player_effect(
		"MuzzleOrigin",
		Color(1.0, 0.86, 0.35, 1.0),
		7,
		240.0,
		0.14
	)
	changed.emit()


func _spawn_milk_projectile(
	burst: bool,
	aim_direction: Vector2,
	spread_degrees: float = 0.0,
	volley_hits = null
) -> void:
	var projectile_direction := aim_direction.rotated(deg_to_rad(spread_degrees)).normalized()
	var projectile = SHOT.instantiate()
	# Render milk shots and their glow above the player and world terrain.
	projectile.z_index = 20
	get_tree().current_scene.add_child(projectile)
	_position_directional_marker(
		"MuzzleOrigin",
		projectile_direction,
		MUZZLE_HORIZONTAL_OFFSET,
		MUZZLE_UP_OFFSET,
		MUZZLE_DOWN_OFFSET
	)
	projectile.global_position = _marker_global_position("MuzzleOrigin")
	projectile.direction = projectile_direction
	projectile.rotation = projectile_direction.angle()
	projectile.burst = burst
	# Milk Laser (charged burst) deals 3 to normal enemies; bosses still take
	# one point per hit through the ten-hit rule in enemy.gd.
	projectile.damage = 3 if burst else 1
	projectile.speed = (
		1200.0
		if burst
		else 640.0 * (MULTI_SHOT_SPEED_MULTIPLIER if volley_hits != null else 1.0)
	)
	if volley_hits != null:
		projectile.volley_hit_targets = volley_hits


func apply_combat_upgrade(upgrade: CombatUpgrade) -> void:
	if upgrade.kind == &"dash_boost":
		dash_duration = upgrade.value if GameState.dash_active() else DASH_DURATION


func perform_melee(
	charged: bool = false,
	attack_direction: Vector2 = Vector2.ZERO
) -> void:
	if attack_cooldown > 0.0 or charging_shot:
		return
	if attack_direction == Vector2.ZERO:
		attack_direction = get_attack_direction()
	last_attack_direction = attack_direction.normalized()
	_set_melee_hitbox(attack_direction)
	attack_cooldown = ATTACK_COOLDOWN
	charging_melee = false
	melee_animation_active = true
	melee_animation_clock = 0.0
	shoot_animation_active = false
	_melee_hit_targets.clear()
	_melee_swing_damage = 2 if charged else 1
	melee_area.monitoring = true
	_spawn_melee_swoosh(last_attack_direction)
	_spawn_player_effect(
		"MeleeOrigin",
		Color(0.28, 0.78, 1.0, 1.0),
		12,
		230.0,
		0.2
	)
	await get_tree().physics_frame
	for area in melee_area.get_overlapping_areas():
		_hit_melee_target(area)
	await get_tree().create_timer(MELEE_ACTIVE_DURATION).timeout
	melee_area.monitoring = false


func _spawn_melee_swoosh(attack_direction: Vector2) -> void:
	var current_scene := get_tree().current_scene
	if not is_instance_valid(current_scene):
		return
	var swoosh := Node2D.new()
	swoosh.name = "MeleeSwoosh"
	swoosh.global_position = melee_area.global_position
	swoosh.global_rotation = attack_direction.angle() - 0.28
	swoosh.z_index = 21
	var arc_points := PackedVector2Array()
	for index in range(9):
		var angle := lerpf(-0.82, 0.82, float(index) / 8.0)
		arc_points.append(Vector2(cos(angle), sin(angle)) * 86.0)
	var glow := Line2D.new()
	glow.name = "BlueBladeGlow"
	glow.points = arc_points
	glow.width = 18.0
	glow.default_color = Color(0.12, 0.55, 1.0, 0.38)
	glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	glow.end_cap_mode = Line2D.LINE_CAP_ROUND
	swoosh.add_child(glow)
	var blade := Line2D.new()
	blade.name = "BlueBladeSwoosh"
	blade.points = arc_points
	blade.width = 8.0
	blade.default_color = Color(0.65, 0.94, 1.0, 0.95)
	blade.begin_cap_mode = Line2D.LINE_CAP_ROUND
	blade.end_cap_mode = Line2D.LINE_CAP_ROUND
	swoosh.add_child(blade)
	current_scene.add_child(swoosh)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(swoosh, "global_rotation", attack_direction.angle() + 0.3, 0.18)
	tween.tween_property(swoosh, "modulate:a", 0.0, 0.2)
	tween.tween_callback(swoosh.queue_free).set_delay(0.21)


func _on_melee_area_entered(area: Area2D) -> void:
	_hit_melee_target(area)


func _hit_melee_target(area: Area2D) -> void:
	if not is_instance_valid(area):
		return
	if area.is_in_group("web_projectiles"):
		area.queue_free()
		return
	if area.is_in_group("spike_hazards"):
		try_bounce_from_spike_melee(area)
		return
	if not area.has_method("take_hit"):
		return
	var target_id := area.get_instance_id()
	if _melee_hit_targets.has(target_id):
		return
	_melee_hit_targets[target_id] = true
	var enemy := area.get_parent()
	var is_boss: bool = enemy.get("boss") == true
	var boss_tired: bool = enemy.get("boss_tired") == true if is_boss else false
	area.take_hit(2 if boss_tired else _melee_swing_damage, true)


func try_bounce_from_spike_melee(spike: Area2D) -> bool:
	if (
		not is_instance_valid(spike)
		or not spike.is_in_group("spike_hazards")
		or not is_instance_valid(melee_area)
		or not melee_area.monitoring
		or last_attack_direction.y > -0.5
		or global_position.y < spike.global_position.y - 8.0
		or not melee_area.overlaps_area(spike)
	):
		return false
	var spike_id := spike.get_instance_id()
	if _melee_hit_targets.has(spike_id):
		return true
	_melee_hit_targets[spike_id] = true
	velocity.y = SPIKE_MELEE_BOUNCE_VELOCITY
	jump_buffer_time = 0.0
	coyote_time = 0.0
	is_ledge_grabbing = false
	is_wall_grabbing = false
	_wall_grab_normal = Vector2.ZERO
	is_gliding = false
	AudioManager.play_sfx("jump")
	_spawn_dust(_marker_global_position("FootOrigin"))
	return true


func _set_melee_hitbox(attack_direction: Vector2) -> void:
	var hitbox_size := Vector2(164.0, 118.0)
	_position_directional_marker(
		"MeleeOrigin",
		attack_direction,
		MELEE_HORIZONTAL_OFFSET,
		MELEE_UP_OFFSET,
		MELEE_DOWN_OFFSET
	)
	if absf(attack_direction.y) > 0.5:
		hitbox_size = Vector2(
			118.0,
			196.0 if attack_direction.y < -0.5 else 164.0
		)
	melee_area.position = (effect_markers["MeleeOrigin"] as Marker2D).position
	_melee_shape.size = hitbox_size


## Called when the boss arena teleports Baby Dragon; drops traversal state so
## no dash, glide or wall grab carries into the cutscene.
func reset_for_arena_entry() -> void:
	velocity = Vector2.ZERO
	dash_active = false
	dash_clock = 0.0
	is_gliding = false
	is_wall_grabbing = false
	is_ledge_grabbing = false
	_wall_grab_normal = Vector2.ZERO
	_ledge_wall_normal = Vector2.ZERO
	jump_buffer_time = 0.0
	knockback_time = 0.0
	if is_instance_valid(drop_through_body):
		remove_collision_exception_with(drop_through_body)
		drop_through_body = null
	drop_through_clock = 0.0
	charging_shot = false
	charging_melee = false
	if is_instance_valid(charge_particles):
		charge_particles.visible = false


func set_debug_flight(enabled: bool) -> void:
	if not OS.is_debug_build():
		debug_flight = false
		return
	debug_flight = enabled
	is_wall_grabbing = false
	_wall_grab_normal = Vector2.ZERO
	is_gliding = false
	_refresh_player_collision_layer()
	collision_mask = 0 if enabled else NORMAL_COLLISION_MASK
	velocity = Vector2.ZERO


func is_damage_invulnerable() -> bool:
	return life_loss_animation_active or debug_invulnerable or invulnerable > 0.0


func _set_invulnerability_collision_suppressed(suppressed: bool) -> void:
	_invulnerability_collision_suppressed = suppressed
	_refresh_player_collision_layer()


func _refresh_player_collision_layer() -> void:
	collision_layer = (
		0
		if debug_flight or life_loss_animation_active or _life_loss_collision_disabled
		else (
			_normal_collision_layer & ~DAMAGEABLE_TARGET_COLLISION_LAYER
			if _invulnerability_collision_suppressed
			else _normal_collision_layer
		)
	)

func set_debug_invulnerable(enabled: bool) -> void:
	debug_invulnerable = OS.is_debug_build() and enabled

func _update_debug_flight(delta: float) -> void:
	var horizontal := Input.get_axis("move_left", "move_right")
	var vertical := Input.get_axis("debug_move_up", "debug_move_down")
	var direction := Vector2(horizontal, vertical)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	velocity = direction * 620.0
	if absf(horizontal) > 0.05:
		facing = 1 if horizontal > 0.0 else -1
		sprite.flip_h = facing < 0
	if Input.is_action_pressed("shoot") and attack_cooldown <= 0.0:
		fire()
	move_and_slide()
	update_animation(delta)

# Spider hits shove Baby Dragon back a short way so a swarm cannot pin them.
# Spiders already pass knockback_scale 0.0, so this replaces rather than
# stacks with the normal knockback, and bosses never call it.
const SPIDER_HOP_SPEED := 250.0
const SPIDER_HOP_LIFT := 105.0
const SPIDER_HOP_TIME := 0.12


func hurt(
	from_position: Vector2 = Vector2.ZERO,
	knockback_scale: float = 1.0,
	damage: int = 1
) -> void:
	if life_loss_animation_active or debug_invulnerable or invulnerable > 0:
		return
	_register_damage(damage)
	if life_loss_animation_active or GameState.hearts <= 0:
		return
	if from_position != Vector2.ZERO:
		var knockback_direction := signf(global_position.x - from_position.x)
		if knockback_direction == 0.0:
			knockback_direction = -facing
		velocity.x = knockback_direction * 340.0 * knockback_scale
		velocity.y = -260.0 * knockback_scale
		knockback_time = 0.24

## A brief, small hop away from a spider. Velocity based, so walls and the
## arena stop it exactly as they stop every other movement.
func hop_back(from_x: float) -> void:
	var away := signf(global_position.x - from_x)
	if away == 0.0:
		away = -facing
	velocity.x = away * SPIDER_HOP_SPEED
	velocity.y = -SPIDER_HOP_LIFT
	knockback_time = SPIDER_HOP_TIME


func bounce_from_enemy() -> void:
	velocity.y = -420.0
	jump_buffer_time = 0.0
	coyote_time = 0.0
	is_ledge_grabbing = false
	is_wall_grabbing = false
	_wall_grab_normal = Vector2.ZERO
	is_gliding = false
	AudioManager.play_sfx("stomp")

func hit_by_hazard(_from_position: Vector2 = Vector2.ZERO, is_fall: bool = false) -> void:
	if is_damage_invulnerable():
		return
	is_ledge_grabbing = false
	is_wall_grabbing = false
	_wall_grab_normal = Vector2.ZERO
	is_gliding = false
	var safe_position := Vector2(GameState.checkpoint_position, 550.0)
	var current_scene := get_tree().current_scene
	if invulnerable <= 0:
		_register_damage()
	# The defeated signal starts the loss animation immediately. If the lethal
	# hit came from falling, move the animation back onto safe ground without
	# cancelling its knockback or resetting its timer.
	if life_loss_animation_active:
		if is_fall:
			if (
				is_instance_valid(current_scene)
				and current_scene.has_method("find_nearest_safe_position")
			):
				safe_position = current_scene.find_nearest_safe_position(global_position)
			global_position = safe_position
			reset_physics_interpolation()
		return
	if GameState.hearts <= 0:
		if is_fall:
			if (
				is_instance_valid(current_scene)
				and current_scene.has_method("find_nearest_safe_position")
			):
				safe_position = current_scene.find_nearest_safe_position(global_position)
			global_position = safe_position
			reset_physics_interpolation()
			velocity = Vector2.ZERO
		return
	if not is_fall:
		velocity.y = 0.0
		return
	if is_instance_valid(current_scene) and current_scene.has_method("find_nearest_safe_position"):
		safe_position = current_scene.find_nearest_safe_position(global_position)
	global_position = safe_position
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	dash_active = false
	dash_clock = 0.0
	double_jump_available = GameState.double_jump_active()
	jump_buffer_time = 0.0
	coyote_time = 0.0
	wall_grab_lockout = 0.0

func _register_damage(damage: int = 1) -> void:
	dash_active = false
	dash_clock = 0.0
	is_ledge_grabbing = false
	is_wall_grabbing = false
	_wall_grab_normal = Vector2.ZERO
	is_gliding = false
	charging_shot = false
	charging_melee = false
	charge_particles.visible = false
	# Boss 2's attacks take two hearts; the count never goes below zero and
	# the run ends when it reaches it.
	GameState.hearts = maxi(0, GameState.hearts - maxi(1, damage))
	AudioManager.play_sfx("hurt")
	invulnerable = GameSettings.hit_invulnerability_duration()
	_set_invulnerability_collision_suppressed(invulnerable > 0.0)
	hurt_flash = 0.3
	hurt_animation_active = true
	animation_clock = 0.0
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("combat_feedback"):
		current_scene.combat_feedback(
			_marker_global_position("HurtOrigin"),
			0.16,
			Color(1.0, 0.18, 0.08, 1.0),
			8
		)
	if GameState.hearts <= 0:
		defeated.emit()
	changed.emit()


func _spawn_dust(dust_position: Vector2) -> void:
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("spawn_dust"):
		current_scene.spawn_dust(dust_position)


func _spawn_player_effect(
	marker_name: String,
	color: Color,
	particle_count: int,
	effect_velocity: float,
	lifetime: float
) -> void:
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("spawn_player_effect"):
		current_scene.spawn_player_effect(
			_marker_global_position(marker_name),
			color,
			particle_count,
			effect_velocity,
			lifetime
		)


func play_life_loss_animation() -> void:
	if life_loss_animation_active:
		return
	life_loss_animation_active = true
	_refresh_player_collision_layer()
	life_loss_animation_time = 0.0
	hurt_animation_active = false
	hurt_flash = 0.0
	invulnerable = 0.0
	dash_active = false
	is_wall_grabbing = false
	is_ledge_grabbing = false
	is_gliding = false
	charging_shot = false
	charging_melee = false
	charge_particles.visible = false
	velocity = Vector2(-facing * LIFE_LOSS_KNOCKBACK.x, LIFE_LOSS_KNOCKBACK.y)
	animation_state = ""
	update_animation(0.0)
	while life_loss_animation_time < LIFE_LOSS_ANIMATION_DURATION:
		await get_tree().physics_frame


func _update_life_loss_animation(delta: float) -> void:
	life_loss_animation_time = minf(
		life_loss_animation_time + delta,
		LIFE_LOSS_ANIMATION_DURATION
	)
	if life_loss_animation_time < LIFE_LOSS_FALL_DURATION:
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		else:
			velocity.y = 0.0
		velocity.x = move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)
		move_and_slide()
		if is_on_floor() or life_loss_animation_time >= LIFE_LOSS_FALL_DURATION:
			velocity = Vector2.ZERO
	else:
		velocity = Vector2.ZERO
	update_animation(delta)


func disable_for_game_over() -> void:
	if _life_loss_collision_disabled:
		return
	_life_loss_collision_layer = _normal_collision_layer
	_life_loss_collision_mask = collision_mask
	_life_loss_collision_disabled = true
	_refresh_player_collision_layer()
	collision_mask = 0
	if is_instance_valid(_collision_shape):
		_collision_shape.set_deferred("disabled", true)
	if is_instance_valid(melee_area):
		melee_area.monitoring = false
		melee_area.monitorable = false


func restore_after_game_over() -> void:
	if _life_loss_collision_disabled:
		_life_loss_collision_disabled = false
		collision_layer = _life_loss_collision_layer
		collision_mask = _life_loss_collision_mask
		if is_instance_valid(_collision_shape):
			_collision_shape.set_deferred("disabled", false)
		if is_instance_valid(melee_area):
			melee_area.monitoring = false
			melee_area.monitorable = true
	_invulnerability_collision_suppressed = false
	life_loss_animation_active = false
	life_loss_animation_time = 0.0
	hurt_animation_active = false
	hurt_flash = 0.0
	invulnerable = 0.0
	_refresh_player_collision_layer()
	velocity = Vector2.ZERO
	sprite.rotation = 0.0
	sprite.scale = _normalized_sprite_scale
	animation_state = ""
	update_animation(0.0)


func update_animation(delta: float) -> void:
	if animation_state == "hurt" and animation_clock >= 0.9 and not life_loss_animation_active:
		hurt_animation_active = false
	var next_state := "idle"
	if life_loss_animation_active:
		next_state = "life_loss"
	elif hurt_flash > 0 or hurt_animation_active:
		next_state = "hurt"
	elif dash_active:
		next_state = "dash"
	elif charging_melee:
		next_state = "melee_charge"
	elif charging_shot:
		next_state = "shoot_charge"
	elif melee_animation_active:
		next_state = "melee"
	elif shoot_animation_active:
		next_state = "shoot"
	elif is_wall_grabbing:
		next_state = "hurt"
	elif is_gliding:
		next_state = "glide"
	elif not is_on_floor():
		next_state = "jump"
	elif absf(velocity.x) > 10:
		next_state = "run" if Input.is_action_pressed("run") else "walk"
	if next_state != animation_state:
		animation_state = next_state
		animation_clock = 0.0
		if next_state == "idle":
			idle_clock = 0.0
	else:
		animation_clock += delta

	var frame_index := 0
	match animation_state:
		"hurt":
			frame_index = mini(int(animation_clock * 10.0), 8)
		"life_loss":
			frame_index = (
				mini(
					int(life_loss_animation_time / (LIFE_LOSS_DAMAGE_ROW_DURATION / 4.0)),
					3
				)
				if life_loss_animation_time < LIFE_LOSS_DAMAGE_ROW_DURATION
				else 4
			)
		"shoot":
			frame_index = mini(int(shoot_animation_clock / SHOOT_FRAME_DURATION), 3)
		"shoot_charge":
			frame_index = mini(int(animation_clock * 8.0), 3)
		"melee":
			frame_index = mini(
				int(melee_animation_clock / (MELEE_ANIMATION_DURATION / float(MELEE_FRAME_COUNT))),
				MELEE_FRAME_COUNT - 1
			)
		"melee_charge":
			frame_index = int(animation_clock * 6.0) % 3
		"dash":
			frame_index = mini(int(animation_clock / DASH_FRAME_DURATION), 5)
		"jump":
			frame_index = int(animation_clock * 8.0) % 4
		"glide":
			frame_index = int(animation_clock * 8.0) % 4
		"walk":
			# Advance the feet with traveled ground distance so they slow with movement.
			frame_index = int(walk_distance / WALK_FRAME_STEP_DISTANCE) % WALK_FRAME_COUNT
		"run":
			frame_index = int(walk_distance / WALK_FRAME_STEP_DISTANCE) % WALK_FRAME_COUNT
		"idle":
			idle_clock += delta
			# Hold the first idle pose until the existing idle clock reaches two seconds.
			frame_index = 0 if idle_clock < 2.0 else int((idle_clock - 2.0) * 4.0) % 4

	var frames: Array = _animation_frames[animation_state]
	if frames.is_empty():
		return
	frame_index = clampi(frame_index, 0, frames.size() - 1)
	sprite.texture = frames[frame_index]
	sprite.modulate.a = (
		1.0
		if GameSettings.reduced_flash
		else (0.45 if invulnerable > 0.0 and int(invulnerable * 12.0) % 2 == 0 else 1.0)
	)
	var normalized_scale := _base_sprite_scale * (CHARACTER_RENDER_HEIGHT / ATLAS_CHARACTER_HEIGHT)
	sprite.offset = ATLAS_FEET_OFFSET
	sprite.flip_h = facing < 0
	sprite.scale = normalized_scale
	if is_crouching:
		sprite.scale.y *= 0.72
		sprite.position.y = 22.0
	else:
		# Nudge the visible boots onto the terrain surface without moving the
		# collision body or changing platforming physics.
		sprite.position.y = 4.0
	_align_sprite_to_collision_bottom()
	_normalized_sprite_scale = sprite.scale
	if ground_alignment_debug:
		queue_redraw()
	if is_instance_valid(blockout_body_visual):
		# Hurt flash and invulnerability blink live on the sprite's modulate, so
		# mirror both onto the flat body.
		blockout_body_visual.color = FLAT.PLAYER.lerp(
			HURT_TINT,
			clampf(hurt_flash / 0.3, 0.0, 1.0)
		)
		blockout_body_visual.modulate = sprite.modulate
		_update_blockout_facing(
			_collision_shape.shape.get_rect().size * _collision_shape.scale.abs()
		)
