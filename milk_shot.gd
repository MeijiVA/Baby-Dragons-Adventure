extends Area2D

@export var speed := 640.0
@export_range(0.5, 10.0, 0.1) var max_lifetime := 0.75
@export var burst := false
@export var damage := 1
var direction := 1
var age := 0.0
var hit_count := 0
var hit_limit := 1
var hit_targets: Dictionary = {}

func _ready() -> void:
	hit_limit = 2 if burst else 1
	if burst:
		scale = Vector2(1.35, 1.35)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	if GameState.paused:
		return
	age += delta
	if age >= max_lifetime:
		queue_free()
		return
	position.x += speed * direction * delta
	if _is_outside_camera_view():
		queue_free()

func _is_outside_camera_view() -> bool:
	var screen_position := get_global_transform_with_canvas().origin
	var visible_area := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(64.0)
	return not visible_area.has_point(screen_position)

func _on_body_entered(body: Node2D) -> void:
	if hit_targets.has(body):
		return
	if body.has_method("take_hit"):
		hit_targets[body] = true
		body.take_hit(damage)
		hit_count += 1
	if hit_count >= hit_limit:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if hit_targets.has(area):
		return
	if area.has_method("take_hit"):
		hit_targets[area] = true
		area.take_hit(damage)
		hit_count += 1
	if hit_count >= hit_limit:
		queue_free()
