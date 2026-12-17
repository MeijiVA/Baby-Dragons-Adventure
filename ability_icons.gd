extends Control

## Code-drawn ability icons for the top-right of the in-game HUD.
##
## Nothing here keeps a timer of its own: every value is read from the live
## player each frame, so the icons can never drift from the real rules. Attack
## (melee and milk share one cooldown) and dash show a radial recharge; jump has
## no cooldown and shows its state instead. The node is drawn, never built out of
## throwaway children, so a retry that reloads the scene leaves nothing behind.

const PLAYER := preload("res://player.gd")
const ICON_SIZE := 64.0
const ICON_GAP := 8.0
const RING_WIDTH := 4.0
const RING_POINTS := 48
const GLYPH_FONT_SIZE := 26
# Shared UiTheme palette: night discs, cream glyphs, gold/cream ready states
# and locked-tone recharging states, matching every other HUD element.
const ICON_BACKDROP := Color(0.063, 0.125, 0.157, 0.85)
const ICON_RING_BASE := Color(0.541, 0.506, 0.459, 0.85)
const GLYPH_COLOR := Color(0.965, 0.906, 0.757, 1.0)
const ATTACK_READY := Color(0.941, 0.706, 0.161, 1.0)
const ATTACK_RECHARGING := Color(0.769, 0.518, 0.114, 1.0)
const DASH_READY := Color(0.965, 0.906, 0.757, 1.0)
const DASH_RECHARGING := Color(0.541, 0.506, 0.459, 1.0)
const JUMP_READY := Color(0.965, 0.906, 0.757, 1.0)
const JUMP_ARMED := Color(0.941, 0.706, 0.161, 1.0)
const JUMP_USED := Color(0.541, 0.506, 0.459, 1.0)
## Jump icon states: ready on the ground, armed while the mid-air double jump is
## still available, used until landing once it is spent.
const JUMP_STATE_READY := "ready"
const JUMP_STATE_ARMED := "double"
const JUMP_STATE_USED := "used"

## Live values read from the player, exposed so the HUD and the tests can see
## exactly what the icons are drawing.
var attack_fill := 1.0
var dash_fill := 1.0
var jump_fill := 1.0
var jump_state := JUMP_STATE_READY
var double_jump_owned := false

var _player: Node


func _ready() -> void:
	# Icons are decoration: they must never eat a click or a touch.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


## Binds the icons to the player whose live state they mirror.
func setup(target: Node) -> void:
	_player = target
	refresh()


func _process(_delta: float) -> void:
	# While paused the player stops ticking, so the icons simply hold still.
	if GameState.paused:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if not is_instance_valid(_player):
			return
	refresh()


## Re-reads the player's cooldowns and jump state. Called every frame, and
## directly by tests that force a state.
func refresh() -> void:
	if not is_instance_valid(_player):
		return
	attack_fill = _recharge(_player.attack_cooldown, PLAYER.ATTACK_COOLDOWN)
	dash_fill = _recharge(_player.dash_cooldown, PLAYER.DASH_COOLDOWN)
	double_jump_owned = GameState.boots_purchased
	if _player.is_on_floor():
		# Landing refills the ground jump and re-arms the double jump.
		jump_state = JUMP_STATE_READY
		jump_fill = 1.0
	elif bool(_player.double_jump_available):
		jump_state = JUMP_STATE_ARMED
		jump_fill = 0.5
	else:
		jump_state = JUMP_STATE_USED
		jump_fill = 0.0
	queue_redraw()


## 1 when the ability is ready, 0 the instant it was used. The cooldown lengths
## are the player's own constants, never a copy kept here.
func _recharge(cooldown: float, full_cooldown: float) -> float:
	if full_cooldown <= 0.0:
		return 1.0
	return 1.0 - clampf(cooldown / full_cooldown, 0.0, 1.0)


func _draw() -> void:
	_draw_icon(
		_icon_origin(0),
		"A",
		attack_fill,
		ATTACK_READY if attack_fill >= 1.0 else ATTACK_RECHARGING,
		""
	)
	_draw_icon(
		_icon_origin(1),
		"D",
		dash_fill,
		DASH_READY if dash_fill >= 1.0 else DASH_RECHARGING,
		""
	)
	_draw_icon(
		_icon_origin(2),
		"J",
		jump_fill,
		_jump_color(),
		"2" if double_jump_owned else ""
	)


func _icon_origin(index: int) -> Vector2:
	return Vector2(float(index) * (ICON_SIZE + ICON_GAP), 0.0)


func _jump_color() -> Color:
	match jump_state:
		JUMP_STATE_ARMED:
			return JUMP_ARMED
		JUMP_STATE_USED:
			return JUMP_USED
		_:
			return JUMP_READY


## One circular icon: dark disc, radial fill up to `fraction`, ring, glyph, and
## an optional corner badge (the double-jump pip).
func _draw_icon(
	origin: Vector2,
	glyph: String,
	fraction: float,
	ring_color: Color,
	badge: String
) -> void:
	var radius := ICON_SIZE * 0.5 - RING_WIDTH
	var center := origin + Vector2(ICON_SIZE * 0.5, ICON_SIZE * 0.5)
	var clamped := clampf(fraction, 0.0, 1.0)
	draw_circle(center, radius, ICON_BACKDROP)
	if clamped > 0.0:
		draw_colored_polygon(
			_pie_points(center, radius - RING_WIDTH, clamped),
			Color(ring_color.r, ring_color.g, ring_color.b, 0.33)
		)
	draw_arc(center, radius, 0.0, TAU, RING_POINTS, ICON_RING_BASE, 2.0, true)
	if clamped > 0.0:
		draw_arc(
			center,
			radius,
			-PI * 0.5,
			-PI * 0.5 + TAU * clamped,
			RING_POINTS,
			ring_color,
			RING_WIDTH,
			true
		)
	var font := ThemeDB.fallback_font
	draw_string(
		font,
		center + Vector2(-radius, float(GLYPH_FONT_SIZE) * 0.36),
		glyph,
		HORIZONTAL_ALIGNMENT_CENTER,
		radius * 2.0,
		GLYPH_FONT_SIZE,
		GLYPH_COLOR
	)
	if not badge.is_empty():
		draw_string(
			font,
			center + Vector2(radius - 18.0, -radius + 16.0),
			badge,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			14,
			GLYPH_COLOR
		)


## Pie slice starting at 12 o'clock and filling clockwise, so a recharge reads
## as a radial fill rather than a shrinking bar.
func _pie_points(center: Vector2, radius: float, fraction: float) -> PackedVector2Array:
	var points := PackedVector2Array([center])
	var sweep := TAU * clampf(fraction, 0.0, 1.0)
	var steps := maxi(2, ceili(float(RING_POINTS) * clampf(fraction, 0.0, 1.0)))
	for step in range(steps + 1):
		var angle := -PI * 0.5 + sweep * float(step) / float(steps)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
