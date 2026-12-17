extends Area2D

@export var speed := 240.0
@export_range(1.0, 8.0, 0.1) var max_lifetime := 4.0

var direction := Vector2.ZERO
# Set for the armored spider's lobbed throw: flight is ballistic instead of
# a straight line. gravity == 0.0 keeps the old behaviour.
var velocity := Vector2.ZERO
var arc_gravity := 0.0
var age := 0.0


func _ready() -> void:
	add_to_group("web_projectiles")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if GameState.paused:
		return
	age += delta
	if age >= max_lifetime:
		queue_free()
		return
	if arc_gravity > 0.0:
		velocity.y += arc_gravity * delta
		position += velocity * delta
	else:
		position += direction * speed * delta
	if _is_outside_camera_view():
		queue_free()


func _is_outside_camera_view() -> bool:
	var screen_position := get_global_transform_with_canvas().origin
	var visible_area := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(96.0)
	return not visible_area.has_point(screen_position)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("hurt"):
		body.hurt(global_position)
		queue_free()
