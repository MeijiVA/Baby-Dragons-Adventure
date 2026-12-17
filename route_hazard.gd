extends Area2D

var hazard_type: StringName = &"static"
var motion_axis := Vector2.UP
var amplitude := 0.0
var period := 2.5
var active_time := 1.2
var inactive_time := 1.8
var phase := 0.0
var _elapsed := 0.0
var _base_position := Vector2.ZERO
var _was_active := true


func configure(definition: Dictionary) -> void:
	hazard_type = StringName(str(definition.get("type", "static")))
	motion_axis = definition.get("axis", Vector2.UP)
	amplitude = maxf(float(definition.get("amplitude", 0.0)), 0.0)
	period = maxf(float(definition.get("period", 2.5)), 0.1)
	active_time = maxf(float(definition.get("active_time", 1.2)), 0.1)
	inactive_time = maxf(float(definition.get("inactive_time", 1.8)), 0.1)
	phase = maxf(float(definition.get("phase", 0.0)), 0.0)


func _ready() -> void:
	_base_position = position
	_elapsed = 0.0
	if hazard_type == &"timed":
		_set_active(false)


func _physics_process(delta: float) -> void:
	if GameState.paused:
		return
	if hazard_type == &"moving":
		_elapsed += delta
		var angle := _elapsed * TAU / period + phase
		position = _base_position + motion_axis.normalized() * sin(angle) * amplitude
	elif hazard_type == &"timed":
		_elapsed += delta
		var cycle_length := active_time + inactive_time
		var cycle_position := fposmod(_elapsed + phase, cycle_length)
		var should_be_active := cycle_position >= inactive_time
		if should_be_active != _was_active:
			_set_active(should_be_active)


func _set_active(active: bool) -> void:
	_was_active = active
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision:
		collision.set_deferred("disabled", not active)
	set_deferred("monitoring", active)
	var visual := get_node_or_null("HazardVisual") as CanvasItem
	if visual:
		visual.modulate = Color(1.0, 0.42, 0.28, 1.0) if active else Color(0.45, 0.55, 0.68, 0.48)
		visual.scale.y = 1.0 if active else 0.2
	var thorns := get_node_or_null("HazardThorns") as Node2D
	if thorns:
		thorns.scale.y = 1.0 if active else 0.2
	var glow := get_node_or_null("HazardRedGlow") as CanvasItem
	if glow:
		glow.modulate = Color.WHITE if active else Color(0.45, 0.45, 0.55, 0.35)
