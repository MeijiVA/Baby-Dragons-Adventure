extends CharacterBody2D

const DRAGON_LADY_CONCEPT := preload("res://assets/reference/Dragon Lady Final Boss Concept Sheet.png")
const SPIDER_WALK_SHEET := preload("res://assets/characters/spider_variations_walk.png")
const LARGE_SPIDER_LUNGE_SHEET := preload("res://assets/characters/spider_lunge_large.png")

signal defeated
signal health_changed(current: int)

enum SpiderState { PATROL, CHASE }
enum LargeAttackState { NONE, TELEGRAPH, LUNGE, RECOVER }

@export var hp := 3
@export var patrol := true
@export var speed := 38.0
@export var chase_speed := 86.0
@export var aggro_range := 520.0
@export var patrol_range := 155.0
@export var boss := false
@export_range(1, 4) var spider_variant := 1
@export var debug_test_spawn := false

const GRAVITY := 1100.0
const SPIDER_JUMP := -390.0
const LUNGE_TRIGGER_MIN := 120.0
const LUNGE_TRIGGER_MAX := 200.0
const LUNGE_TELEGRAPH_TIME := 0.40
const LUNGE_ACTIVE_TIME := 0.34
const LUNGE_RECOVERY_TIME := 0.55
const LUNGE_COOLDOWN_TIME := 1.15
const LUNGE_SPEED := 360.0
const WALK_FRAME_COUNT := 6

var home_x := 0.0
var direction := -1.0
var attack_clock := 0.7
var attack_state := 0
var vulnerable := true
var spider_state := SpiderState.PATROL
var walk_distance := 0.0
var large_attack_state := LargeAttackState.NONE
var large_attack_timer := 0.0
var large_attack_cooldown := 0.65
var lunge_direction := 1.0
var hit_flash_time := 0.0
var _walk_frames: Array[AtlasTexture] = []
var _lunge_frames: Array[AtlasTexture] = []
var _current_animation_frame := -1
var _current_animation := ""
var _sprite_rest_position := Vector2.ZERO
var _sprite_rest_rotation := 0.0
var _player: CharacterBody2D
var _foot_probe: RayCast2D

func _ready() -> void:
	home_x = global_position.x
	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	_foot_probe = RayCast2D.new()
	_foot_probe.name = "FootProbe"
	_foot_probe.position = Vector2(44.0, 0.0)
	_foot_probe.target_position = Vector2(0.0, 90.0)
	_foot_probe.collision_mask = 1
	_foot_probe.enabled = true
	add_child(_foot_probe)
	if boss:
		$Name.text = "Dragon Lady"
		var portrait := AtlasTexture.new()
		portrait.atlas = DRAGON_LADY_CONCEPT
		portrait.region = Rect2(1050, 775, 145, 145)
		portrait.filter_clip = true
		$Sprite2D.texture = portrait
		$Sprite2D.scale = Vector2(1.64, 1.64)
		$Sprite2D.position.y = -72.0
	else:
		$Name.text = _spider_name()
		var spider_scale := Vector2(0.09, 0.09) if hp == 3 else Vector2(0.11, 0.11)
		if spider_variant > 0:
			spider_scale = Vector2(0.45, 0.45) if hp == 3 else Vector2(0.70, 0.70)
		else:
			spider_scale = Vector2(0.13, 0.13)
		$Sprite2D.scale = spider_scale
		_build_spider_animation_frames()
		_set_spider_animation("walk", 0)
	_sprite_rest_position = $Sprite2D.position
	_sprite_rest_rotation = $Sprite2D.rotation

func _physics_process(delta: float) -> void:
	if GameState.paused:
		return
	var previous_x := global_position.x
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0
	if not boss:
		_update_spider_ai(delta)
	move_and_slide()
	if not boss:
		_update_spider_walk(delta, absf(global_position.x - previous_x))

func _update_spider_walk(delta: float, traveled: float) -> void:
	if large_attack_state != LargeAttackState.NONE:
		return
	if is_on_floor() and traveled > 0.001:
		walk_distance += traveled
		var stride_length := 24.0 if hp < 5 else 32.0
		var phase := fposmod(walk_distance / stride_length + home_x / stride_length, 1.0) * TAU
		var frame := int(floor(walk_distance / stride_length * WALK_FRAME_COUNT)) % WALK_FRAME_COUNT
		_set_spider_animation("walk", frame)
		$Sprite2D.position.y = _sprite_rest_position.y - absf(sin(phase)) * 1.25
		$Sprite2D.rotation = _sprite_rest_rotation
	else:
		_set_spider_animation("walk", 0)
		$Sprite2D.position.y = move_toward($Sprite2D.position.y, _sprite_rest_position.y, delta * 18.0)
		$Sprite2D.rotation = move_toward($Sprite2D.rotation, _sprite_rest_rotation, delta * 0.5)

func _update_spider_ai(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	var dx := 0.0
	var dy := 99999.0
	if is_instance_valid(_player):
		dx = _player.global_position.x - global_position.x
		dy = _player.global_position.y - global_position.y
	large_attack_cooldown = maxf(0.0, large_attack_cooldown - delta)
	if large_attack_state != LargeAttackState.NONE:
		_update_large_spider_lunge(delta)
		return
	spider_state = SpiderState.CHASE if absf(dx) <= aggro_range and absf(dy) <= 150.0 else SpiderState.PATROL
	if spider_state == SpiderState.CHASE:
		if absf(dx) > 1.0:
			direction = signf(dx)
		if hp >= 5 and is_on_floor() and absf(dx) >= LUNGE_TRIGGER_MIN and absf(dx) <= LUNGE_TRIGGER_MAX and absf(dy) <= 90.0 and large_attack_cooldown <= 0.0:
			_start_large_spider_lunge(signf(dx))
			return
		velocity.x = direction * chase_speed
		_foot_probe.position.x = direction * 48.0
		_foot_probe.force_raycast_update()
		var edge_ahead := is_on_floor() and not _foot_probe.is_colliding()
		var player_close_ahead := absf(dx) < 170.0 and signf(dx) == direction
		if is_on_floor() and (is_on_wall() or (edge_ahead and player_close_ahead)):
			velocity.y = SPIDER_JUMP * 1.3
		elif is_on_floor() and edge_ahead:
			direction *= -1.0
			velocity.x = direction * chase_speed
	else:
		if absf(global_position.x - home_x) >= patrol_range:
			direction = signf(home_x - global_position.x)
		_foot_probe.position.x = direction * 48.0
		_foot_probe.force_raycast_update()
		if is_on_floor() and (is_on_wall() or not _foot_probe.is_colliding()):
			direction *= -1.0
		velocity.x = direction * speed
	var facing_direction := direction
	if is_instance_valid(_player) and absf(dx) > 1.0:
		facing_direction = signf(dx)
	$Sprite2D.flip_h = facing_direction < 0.0

func _start_large_spider_lunge(toward_player: float) -> void:
	lunge_direction = toward_player if toward_player != 0.0 else direction
	direction = lunge_direction
	large_attack_state = LargeAttackState.TELEGRAPH
	large_attack_timer = LUNGE_TELEGRAPH_TIME
	velocity.x = 0.0
	$Sprite2D.flip_h = lunge_direction < 0.0
	_set_spider_animation("lunge", 0)
	_update_spider_name("Lunge!")

func _update_large_spider_lunge(delta: float) -> void:
	large_attack_timer -= delta
	match large_attack_state:
		LargeAttackState.TELEGRAPH:
			velocity.x = 0.0
			_set_spider_animation("lunge", 0 if large_attack_timer > LUNGE_TELEGRAPH_TIME * 0.42 else 1)
			if large_attack_timer <= 0.0:
				large_attack_state = LargeAttackState.LUNGE
				large_attack_timer = LUNGE_ACTIVE_TIME
				velocity.x = lunge_direction * LUNGE_SPEED
				_set_spider_animation("lunge", 2)
				_update_spider_name("Attack!")
		LargeAttackState.LUNGE:
			velocity.x = lunge_direction * LUNGE_SPEED
			_set_spider_animation("lunge", 2 if large_attack_timer > LUNGE_ACTIVE_TIME * 0.45 else 3)
			if large_attack_timer <= 0.0:
				large_attack_state = LargeAttackState.RECOVER
				large_attack_timer = LUNGE_RECOVERY_TIME
				_update_spider_name("Recovering")
		LargeAttackState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1250.0 * delta)
			_set_spider_animation("lunge", 3)
			if large_attack_timer <= 0.0:
				large_attack_state = LargeAttackState.NONE
				large_attack_cooldown = LUNGE_COOLDOWN_TIME
				velocity.x = 0.0
				_set_spider_animation("walk", 0)
				_update_spider_name("")

func _build_spider_animation_frames() -> void:
	_walk_frames.clear()
	_lunge_frames.clear()
	var row := spider_variant - 1
	for frame_index in range(WALK_FRAME_COUNT):
		var walk_region := Rect2(frame_index * 256, row * 256, 256, 256)
		_walk_frames.append(_make_atlas_frame(SPIDER_WALK_SHEET, walk_region))
	if hp >= 5 and spider_variant >= 3:
		var lunge_row := spider_variant - 3
		for frame_index in range(4):
			var lunge_region := Rect2(frame_index * 384, lunge_row * 512, 384, 512)
			_lunge_frames.append(_make_atlas_frame(LARGE_SPIDER_LUNGE_SHEET, lunge_region))

func _make_atlas_frame(sheet: Texture2D, frame_region: Rect2) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = frame_region
	frame.filter_clip = true
	return frame

func _set_spider_animation(animation_name: String, frame_index: int) -> void:
	var frames: Array[AtlasTexture] = _lunge_frames if animation_name == "lunge" and not _lunge_frames.is_empty() else _walk_frames
	if frames.is_empty():
		return
	var clipped_index := clampi(frame_index, 0, frames.size() - 1)
	if _current_animation == animation_name and _current_animation_frame == clipped_index:
		return
	$Sprite2D.texture = frames[clipped_index]
	_current_animation = animation_name
	_current_animation_frame = clipped_index

func _spider_name() -> String:
	var base_name := "Large Spider" if hp >= 5 else "Spider"
	return "TEST " + base_name if debug_test_spawn else base_name

func _update_spider_name(action: String) -> void:
	if boss:
		return
	$Name.text = _spider_name() if action.is_empty() else _spider_name() + " - " + action

func _process(delta: float) -> void:
	if GameState.paused:
		return
	if hit_flash_time > 0.0:
		hit_flash_time = maxf(0.0, hit_flash_time - delta)
		if hit_flash_time == 0.0:
			$Sprite2D.modulate = Color.WHITE
	if boss:
		_update_boss_attack(delta)

func _update_boss_attack(delta: float) -> void:
	attack_clock -= delta
	if attack_clock > 0.0:
		return
	attack_state += 1
	if attack_state == 1:
		attack_clock = 0.7
		vulnerable = false
		$Name.text = "Dragon Lady: Club!"
	elif attack_state == 2:
		attack_clock = 0.55
		if is_instance_valid(_player) and _player.global_position.distance_to(global_position) < 230.0:
			_player.hurt()
		$Name.text = "Dragon Lady"
	else:
		attack_clock = 1.1
		attack_state = 0
		vulnerable = true

func take_hit() -> void:
	if boss and not vulnerable:
		return
	hp -= 1
	$Sprite2D.modulate = Color(1.0, 0.62, 0.62)
	hit_flash_time = 0.12
	health_changed.emit(hp)
	if hp <= 0:
		defeated.emit()
		queue_free()

func _on_contact_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.hurt()
