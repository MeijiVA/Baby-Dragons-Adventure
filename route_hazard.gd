extends Area2D

## Seconds between the warning sign's yellow <-> red flicker. level_builder.gd
## sets sign_flicker_interval, the two sign textures and their highlight colours
## when it spawns the hazard; this script only drives the swap.
const DEFAULT_SIGN_FLICKER_INTERVAL := 1.0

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
## Warning sign art in flicker order: [0] yellow, [1] red.
var sign_textures: Array = []
var sign_glow_colors: Array = []
var sign_ring_colors: Array = []
var sign_flicker_interval := DEFAULT_SIGN_FLICKER_INTERVAL
var sign_flicker_clock := 0.0
var sign_flicker_uses_red := false
var _warning_sign: Sprite2D
var _sign_halo: Polygon2D
var _sign_ring: Line2D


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
	_warning_sign = get_node_or_null("WarningSign") as Sprite2D
	_sign_halo = get_node_or_null("WarningSignHalo") as Polygon2D
	_sign_ring = get_node_or_null("WarningSignHighlight") as Line2D
	sign_flicker_clock = 0.0
	sign_flicker_uses_red = false
	_apply_sign_frame()
	if hazard_type == &"timed":
		_set_active(false)


func _physics_process(delta: float) -> void:
	if GameState.paused:
		return
	_tick_sign_flicker(delta)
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


## Alternates the exclamation mark (and its halo/ring highlight) from yellow to
## red every sign_flicker_interval seconds, forever, whatever the hazard type.
func _tick_sign_flicker(delta: float) -> void:
	if _warning_sign == null or sign_textures.size() < 2:
		return
	sign_flicker_clock += delta
	var interval := maxf(sign_flicker_interval, 0.01)
	if sign_flicker_clock < interval:
		return
	# Count whole intervals so one long frame never skips or stalls the flicker.
	var steps := int(sign_flicker_clock / interval)
	sign_flicker_clock = fmod(sign_flicker_clock, interval)
	if steps % 2 == 1:
		sign_flicker_uses_red = not sign_flicker_uses_red
	_apply_sign_frame()


func _apply_sign_frame() -> void:
	if _warning_sign == null or sign_textures.size() < 2:
		return
	var index := 1 if sign_flicker_uses_red else 0
	_warning_sign.texture = sign_textures[index] as Texture2D
	if _sign_halo != null and index < sign_glow_colors.size():
		_sign_halo.color = sign_glow_colors[index] as Color
	if _sign_ring != null and index < sign_ring_colors.size():
		_sign_ring.default_color = sign_ring_colors[index] as Color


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
