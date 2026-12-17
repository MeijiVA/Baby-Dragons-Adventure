extends Area2D

@export var speed := 640.0
@export_range(0.5, 10.0, 0.1) var max_lifetime := 0.75
@export var burst := false
@export var damage := 1
const FLIGHT_FRAME_COUNT := 4
const FLIGHT_FPS := 14.0
var direction := Vector2.RIGHT
var age := 0.0
var hit_count := 0
var hit_limit := 1
var hit_targets: Dictionary = {}
# Shared by the three shots of one Bottle Charge volley: a target hit by any
# shot of the volley is recorded here, so the others vanish on touching it.
var volley_hit_targets: Dictionary = {}
var _flight_clock := 0.0
var _flight_frame := -1

func _ready() -> void:
	# Tagged so the boss fire hoop can burn shots that cross it.
	add_to_group("player_projectiles")
	hit_limit = 999 if burst else 1
	if burst:
		_configure_laser()
	else:
		_add_projectile_trail()
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _add_projectile_trail() -> void:
	var trail := CPUParticles2D.new()
	trail.name = "ProjectileTrail"
	trail.amount = 10
	trail.lifetime = 0.2
	trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINT
	trail.direction = Vector2.LEFT
	trail.spread = 14.0
	trail.initial_velocity_min = 24.0
	trail.initial_velocity_max = 76.0
	trail.gravity = Vector2.ZERO
	trail.scale_amount_min = 1.5
	trail.scale_amount_max = 3.5
	trail.color = Color(0.32, 0.82, 1.0, 0.82)
	trail.local_coords = false
	trail.z_index = -1
	trail.emitting = false
	add_child(trail)
	call_deferred("_start_projectile_trail", trail)


func _start_projectile_trail(trail: CPUParticles2D) -> void:
	if is_instance_valid(trail) and is_inside_tree():
		trail.emitting = true

func _configure_laser() -> void:
	var sprite := get_node_or_null("ProjectileVisual") as CanvasItem
	if sprite:
		sprite.visible = false
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision:
		var laser_shape := RectangleShape2D.new()
		laser_shape.size = Vector2(420.0, 24.0)
		collision.shape = laser_shape
	var laser := Line2D.new()
	laser.name = "LaserLine"
	laser.points = PackedVector2Array([
		Vector2(-210.0, 0.0),
		Vector2(210.0, 0.0)
	])
	laser.width = 14.0
	laser.default_color = Color(0.25, 0.92, 1.0, 1.0)
	laser.begin_cap_mode = Line2D.LINE_CAP_ROUND
	laser.end_cap_mode = Line2D.LINE_CAP_ROUND
	laser.z_index = 2
	add_child(laser)

func _physics_process(delta: float) -> void:
	if GameState.paused:
		return
	age += delta
	_animate_flight(delta)
	if age >= max_lifetime:
		queue_free()
		return
	position += direction * speed * delta
	if _is_outside_camera_view():
		queue_free()


func _animate_flight(delta: float) -> void:
	if burst:
		return
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if sprite == null or sprite.texture == null or not sprite.region_enabled:
		return
	_flight_clock += delta
	var frame := int(_flight_clock * FLIGHT_FPS) % FLIGHT_FRAME_COUNT
	if frame == _flight_frame:
		return
	_flight_frame = frame
	var cell_width := sprite.texture.get_width() / float(FLIGHT_FRAME_COUNT)
	sprite.region_rect = Rect2(
		float(frame) * cell_width, 0.0, cell_width, float(sprite.texture.get_height())
	)

func _is_outside_camera_view() -> bool:
	var screen_position := get_global_transform_with_canvas().origin
	var visible_area := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(64.0)
	return not visible_area.has_point(screen_position)

func _on_body_entered(body: Node2D) -> void:
	if hit_targets.has(body):
		return
	if volley_hit_targets.has(body):
		# Another shot of this volley already hurt it: this one disappears.
		queue_free()
		return
	if body.has_method("take_hit"):
		hit_targets[body] = true
		volley_hit_targets[body] = true
		body.take_hit(damage)
		hit_count += 1
	if hit_count >= hit_limit:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if hit_targets.has(area):
		return
	if volley_hit_targets.has(area):
		queue_free()
		return
	if area.has_method("take_hit"):
		hit_targets[area] = true
		volley_hit_targets[area] = true
		area.take_hit(damage)
		hit_count += 1
	if hit_count >= hit_limit:
		queue_free()
