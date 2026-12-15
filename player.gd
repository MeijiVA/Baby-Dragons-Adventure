extends CharacterBody2D

signal changed
signal defeated

const SPEED := 180.0
const GROUND_ACCELERATION := 1150.0
const GROUND_FRICTION := 1500.0
const JUMP_VELOCITY := -650.0
const GRAVITY := 1250.0
const SHOT := preload("res://milk_shot.tscn")
const ANIMATION_TEXTURE: Texture2D = preload("res://assets/characters/baby_dragon_all_animations.png")
const ANIMATION_FRAME_WIDTH := 256
const ANIMATION_FRAME_HEIGHT := 224
const SHOOT_ANIMATION_DURATION := 0.36
const SHOOT_FRAME_DURATION := 0.06
const WALK_FRAME_COUNT := 8
const WALK_STRIDE_LENGTH := 128.0
const DASH_DURATION := 0.42
const DASH_FRAME_DURATION := 0.05
const DASH_SPRITE_SCALE := 0.92
const DASH_COOLDOWN := 0.85
const DASH_ACCELERATION_DURATION := 0.08
const DASH_RECOVERY_DURATION := 0.10
const DASH_SPEED := 460.0
const DASH_BOOST_UPGRADE: CombatUpgrade = preload("res://combat_upgrades/dash_boost.tres") as CombatUpgrade
const BOOT_SPEED := 220.0
const BOOT_JUMP_VELOCITY := -715.0
const NORMAL_COLLISION_MASK := 13
const MILK_BURST_CHARGE_TIME := 0.65
const MELEE_COOLDOWN := 0.55
const IDLE_SPRITE_SCALE := 1.026
const IDLE_FRAME_OFFSETS := [Vector2(-5.5, -95.0), Vector2(1.0, -95.0), Vector2(-1.0, -95.0), Vector2(0.0, -95.0)]
const WALK_FRAME_OFFSETS := [Vector2(0, -94.5), Vector2(0, -94.5), Vector2(0, -94.5), Vector2(0, -94.5), Vector2(0, -94.5), Vector2(0, -94.5), Vector2(0, -94.5), Vector2(2, -94.5)]
const JUMP_FRAME_OFFSETS := [Vector2(-10.5, -86), Vector2(-0.5, -86), Vector2(-2.5, -86), Vector2(5.5, -89)]
const HURT_FRAME_OFFSETS := [Vector2(-2, -76.5), Vector2(0, -75.5), Vector2(-1.5, -75.5), Vector2(0, -75.5)]
const SHOOT_FRAME_OFFSETS := [Vector2(0, -84), Vector2(0, -83), Vector2(0, -80), Vector2(0, -80), Vector2(0, -82), Vector2(0, -83)]
const DASH_FRAME_OFFSETS := [Vector2(0, -100), Vector2(0, -100), Vector2(0, -100), Vector2(0, -100), Vector2(0, -100), Vector2(0, -100)]
var facing := 1
var invulnerable := 0.0
var shot_wait := 0.0
var shot_charge := 0.0
var charging_shot := false
var animation_state := ""
var animation_clock := 0.0
var idle_clock := 0.0
var shoot_animation_active := false
var shoot_animation_clock := 0.0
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
var jump_was_down := false
var dash_was_down := false
var drop_down_was_down := false
var shoot_was_down := false
var melee_was_down := false
var jump_buffer_time := 0.0
var coyote_time := 0.0
var knockback_time := 0.0
var drop_down_time := 0.0
var melee_cooldown := 0.0
var melee_charge := 0.0
var melee_area: Area2D
var melee_indicator: Line2D
var debug_flight := false
var debug_invulnerable := false
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	sprite.position = Vector2.ZERO
	_base_sprite_scale = sprite.scale
	_animation_frames["idle"] = _build_atlas_row(0, 4)
	_animation_frames["walk"] = _build_atlas_row(1, WALK_FRAME_COUNT)
	_animation_frames["run"] = _build_atlas_row(2, 8)
	_animation_frames["jump"] = _build_atlas_row(3, 4)
	_animation_frames["hurt"] = _build_atlas_row(4, 4)
	_animation_frames["shoot"] = _build_atlas_row(5, 6)
	_animation_frames["dash"] = _build_atlas_row(6, 6)
	sprite.region_enabled = false
	_create_melee_area()
	if GameState.has_combat_upgrade(&"dash_boost"):
		dash_duration = DASH_BOOST_UPGRADE.value
	update_animation(0.0)

func _build_atlas_row(row: int, frame_count: int) -> Array[Texture2D]:
	var frames: Array[Texture2D] = []
	for index in range(frame_count):
		var frame := AtlasTexture.new()
		frame.atlas = ANIMATION_TEXTURE
		frame.region = Rect2(
			float(index * ANIMATION_FRAME_WIDTH),
			float(row * ANIMATION_FRAME_HEIGHT),
			ANIMATION_FRAME_WIDTH,
			ANIMATION_FRAME_HEIGHT
		)
		frame.filter_clip = true
		frames.append(frame)
	return frames

func _create_melee_area() -> void:
	melee_area = Area2D.new()
	melee_area.name = "MeleeArea"
	melee_area.collision_layer = 0
	melee_area.collision_mask = 2
	melee_area.monitoring = false
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(164.0, 118.0)
	collision.shape = shape
	melee_area.add_child(collision)
	melee_indicator = Line2D.new()
	melee_indicator.name = "MeleeIndicator"
	melee_indicator.points = PackedVector2Array([
		Vector2(-82.0, -59.0),
		Vector2(82.0, -59.0),
		Vector2(82.0, 59.0),
		Vector2(-82.0, 59.0),
		Vector2(-82.0, -59.0)
	])
	melee_indicator.width = 3.0
	melee_indicator.default_color = Color(1.0, 0.18, 0.08, 0.88)
	melee_indicator.visible = false
	melee_indicator.z_index = 4
	melee_area.add_child(melee_indicator)
	add_child(melee_area)

func _physics_process(delta: float) -> void:
	if GameState.paused:
		return
	invulnerable = maxf(0.0, invulnerable - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	knockback_time = maxf(0.0, knockback_time - delta)
	drop_down_time = maxf(0.0, drop_down_time - delta)
	if drop_down_time > 0.0:
		collision_mask = 8
	elif not debug_flight:
		collision_mask = NORMAL_COLLISION_MASK
	if shoot_animation_active:
		shoot_animation_clock += delta
		if shoot_animation_clock >= SHOOT_ANIMATION_DURATION:
			shoot_animation_active = false
	shot_wait = maxf(0.0, shot_wait - delta)
	var shoot_down := Input.is_action_pressed("shoot")
	var shoot_pressed := shoot_down and not shoot_was_down
	var shoot_released := not shoot_down and shoot_was_down
	shoot_was_down = shoot_down
	if shoot_pressed and shot_wait <= 0.0 and GameState.milk > 0:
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
	if drop_down_pressed and is_on_floor():
		collision_mask = 8
		drop_down_time = 0.45
		velocity.y = 180.0
	if debug_flight:
		_update_debug_flight(delta)
		return
	var axis := Input.get_axis("move_left", "move_right")
	var current_speed := (
		BOOT_SPEED
		if GameState.boots_purchased and Input.is_action_pressed("run")
		else SPEED
	)
	if absf(axis) > 0.05 and not dash_active:
		facing = 1 if axis > 0 else -1
		sprite.flip_h = facing < 0
	var dash_down := Input.is_action_pressed("dash")
	var dash_pressed := dash_down and not dash_was_down
	dash_was_down = dash_down
	if dash_pressed and not dash_active and dash_cooldown <= 0.0:
		dash_direction = facing
		dash_start_velocity = velocity.x
		dash_clock = 0.0
		dash_cooldown = DASH_COOLDOWN
		dash_active = true
	if dash_active:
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
		velocity.x = move_toward(velocity.x, axis * current_speed, GROUND_ACCELERATION * delta) if absf(axis) > 0.05 else move_toward(velocity.x, 0.0, GROUND_FRICTION * delta)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	var jump_down := Input.is_action_pressed("jump")
	if jump_down and not jump_was_down:
		jump_buffer_time = 0.14
	else:
		jump_buffer_time = maxf(0.0, jump_buffer_time - delta)
	if is_on_floor():
		coyote_time = 0.12
	else:
		coyote_time = maxf(0.0, coyote_time - delta)
	if jump_buffer_time > 0.0 and coyote_time > 0.0:
		velocity.y = BOOT_JUMP_VELOCITY if GameState.boots_purchased else JUMP_VELOCITY
		jump_buffer_time = 0.0
		coyote_time = 0.0
		AudioManager.play_sfx("jump")
		_spawn_dust(global_position + Vector2(0.0, 46.0))
	if not jump_down and jump_was_down and velocity.y < 0.0:
		# Releasing Z during ascent produces a controllable short hop.
		velocity.y *= 0.5
	jump_was_down = jump_down
	var melee_down := Input.is_action_pressed("melee")
	var melee_pressed := melee_down and not melee_was_down
	var melee_released := not melee_down and melee_was_down
	if melee_pressed:
		melee_charge = 0.0
	if melee_down and GameState.has_combat_upgrade(&"charged_melee"):
		melee_charge += delta
	melee_was_down = melee_down
	if (
		melee_pressed
		and not GameState.has_combat_upgrade(&"charged_melee")
		and melee_cooldown <= 0.0
	):
		perform_melee(false)
	elif (
		melee_released
		and GameState.has_combat_upgrade(&"charged_melee")
		and melee_cooldown <= 0.0
	):
		perform_melee(melee_charge >= 0.35)
	var previous_x := global_position.x
	var floor_before_move := is_on_floor()
	move_and_slide()
	if not floor_before_move and is_on_floor():
		_spawn_dust(global_position + Vector2(0.0, 46.0))
	if is_on_floor():
		walk_distance += absf(global_position.x - previous_x)
	update_animation(delta)
	if global_position.y > 900:
		hit_by_hazard(Vector2.ZERO, true)

func fire(burst: bool = false) -> void:
	var milk_cost := 3 if burst else 1
	if shot_wait > 0 or GameState.milk < milk_cost:
		return
	GameState.milk -= milk_cost
	shot_wait = 0.42
	shoot_animation_active = true
	shoot_animation_clock = 0.0
	if burst or not GameState.has_combat_upgrade(&"multi_shot"):
		_spawn_milk_projectile(burst, 0.0)
	else:
		_spawn_milk_projectile(false, -18.0)
		_spawn_milk_projectile(false, 0.0)
		_spawn_milk_projectile(false, 18.0)
	shot_charge = 0.0
	AudioManager.play_sfx("shoot")
	changed.emit()


func _spawn_milk_projectile(burst: bool, vertical_offset: float) -> void:
	var projectile = SHOT.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + Vector2(48 * facing, -54 + vertical_offset)
	projectile.direction = facing
	projectile.burst = burst
	projectile.damage = 2 if burst else 1
	projectile.speed = 1200.0 if burst else 640.0


func apply_combat_upgrade(upgrade: CombatUpgrade) -> void:
	if upgrade.kind == &"dash_boost":
		dash_duration = upgrade.value


func perform_melee(charged: bool = false) -> void:
	melee_cooldown = MELEE_COOLDOWN
	shoot_animation_active = true
	shoot_animation_clock = 0.0
	melee_area.position = Vector2(74.0 * facing, -64.0)
	melee_area.monitoring = true
	melee_indicator.visible = true
	await get_tree().physics_frame
	for area in melee_area.get_overlapping_areas():
		if area.has_method("take_hit"):
			var enemy := area.get_parent()
			var is_boss: bool = enemy.get("boss") == true
			var boss_tired: bool = (
				enemy.get("boss_tired") == true if is_boss else false
			)
			area.take_hit(2 if boss_tired or charged else 1)
	melee_area.monitoring = false
	melee_indicator.visible = false

func set_debug_flight(enabled: bool) -> void:
	if not OS.is_debug_build():
		debug_flight = false
		return
	debug_flight = enabled
	collision_layer = 0 if enabled else 1
	collision_mask = 0 if enabled else NORMAL_COLLISION_MASK
	velocity = Vector2.ZERO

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
	if Input.is_action_pressed("shoot") and shot_wait <= 0.0:
		fire()
	move_and_slide()
	update_animation(delta)

func hurt(from_position: Vector2 = Vector2.ZERO, knockback_scale: float = 1.0) -> void:
	if debug_invulnerable or invulnerable > 0:
		return
	_register_damage()
	if from_position != Vector2.ZERO:
		var knockback_direction := signf(global_position.x - from_position.x)
		if knockback_direction == 0.0:
			knockback_direction = -facing
		velocity.x = knockback_direction * 340.0 * knockback_scale
		velocity.y = -260.0 * knockback_scale
		knockback_time = 0.24

func bounce_from_enemy() -> void:
	velocity.y = -420.0
	jump_buffer_time = 0.0
	coyote_time = 0.0
	AudioManager.play_sfx("stomp")

func hit_by_hazard(_from_position: Vector2 = Vector2.ZERO, is_fall: bool = false) -> void:
	if debug_invulnerable:
		return
	if invulnerable <= 0:
		_register_damage()
	if GameState.hearts <= 0:
		return
	if not is_fall:
		velocity.y = 0.0
		return
	var safe_position := Vector2(GameState.checkpoint_position, 550.0)
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("find_nearest_safe_position"):
		safe_position = current_scene.find_nearest_safe_position(global_position)
	global_position = safe_position
	velocity = Vector2.ZERO
	dash_active = false
	dash_clock = 0.0

func _register_damage() -> void:
	dash_active = false
	dash_clock = 0.0
	GameState.hearts -= 1
	AudioManager.play_sfx("hurt")
	invulnerable = GameSettings.hit_invulnerability_duration()
	hurt_flash = 0.3
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("combat_feedback"):
		current_scene.combat_feedback(
			global_position,
			0.16,
			Color(1.0, 0.18, 0.08, 1.0),
			8
		)
	if GameState.hearts <= 0:
		defeated.emit()
	changed.emit()


func _spawn_dust(position: Vector2) -> void:
	var current_scene := get_tree().current_scene
	if is_instance_valid(current_scene) and current_scene.has_method("spawn_dust"):
		current_scene.spawn_dust(position)

func update_animation(delta: float) -> void:
	var next_state := "idle"
	if hurt_flash > 0:
		next_state = "hurt"
	elif dash_active:
		next_state = "dash"
	elif shoot_animation_active:
		next_state = "shoot"
	elif not is_on_floor():
		next_state = "jump"
	elif absf(velocity.x) > 10:
		next_state = "walk"
	if next_state != animation_state:
		animation_state = next_state
		animation_clock = 0.0
		if next_state == "idle":
			idle_clock = 0.0
	else:
		animation_clock += delta

	var frame_index := 0
	var offsets: Array = IDLE_FRAME_OFFSETS
	match animation_state:
		"hurt":
			offsets = HURT_FRAME_OFFSETS
			frame_index = mini(int((0.3 - hurt_flash) / 0.075), 3)
		"shoot":
			offsets = SHOOT_FRAME_OFFSETS
			frame_index = mini(int(shoot_animation_clock / SHOOT_FRAME_DURATION), 5)
		"dash":
			offsets = DASH_FRAME_OFFSETS
			frame_index = mini(int(animation_clock / DASH_FRAME_DURATION), 5)
		"jump":
			offsets = JUMP_FRAME_OFFSETS
			# Start on the airborne pose; the first sheet cell is a smaller takeoff pose.
			frame_index = 1 if animation_clock < 0.12 else 2
		"walk":
			offsets = WALK_FRAME_OFFSETS
			# Advance the feet with traveled ground distance so they slow with movement.
			frame_index = int(walk_distance / (WALK_STRIDE_LENGTH / WALK_FRAME_COUNT)) % WALK_FRAME_COUNT
		"idle":
			idle_clock += delta
			var blink_phase := fmod(idle_clock, 3.8)
			# Keep a stable centered pose; blink briefly every few seconds.
			frame_index = 1 if blink_phase >= 3.66 else 0

	var frames: Array = _animation_frames[animation_state]
	sprite.texture = frames[frame_index]
	sprite.modulate.a = (
		1.0
		if GameSettings.reduced_flash
		else (0.45 if invulnerable > 0.0 and int(invulnerable * 12.0) % 2 == 0 else 1.0)
	)
	var anchor: Vector2 = offsets[frame_index]
	# Mirror the small per-frame centering correction along with the character.
	sprite.offset = Vector2(anchor.x * facing, anchor.y)
	# Match idle's visible height and floor alignment to the dash's upright pose.
	var animation_scale := IDLE_SPRITE_SCALE if animation_state == "idle" else 1.0
	if animation_state == "dash":
		animation_scale = DASH_SPRITE_SCALE
	if animation_state == "jump":
		animation_scale = 1.1
	sprite.scale = _base_sprite_scale * animation_scale
