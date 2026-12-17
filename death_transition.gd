extends CanvasLayer
class_name DeathTransitionController

const FADE_COLOR := Color(0.0, 0.0, 0.0, 1.0)

var _overlay: ColorRect
var _fade_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 128
	_overlay = ColorRect.new()
	_overlay.name = "ScreenFade"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.visible = false
	add_child(_overlay)


func fade_to_black(duration: float = 1.0) -> void:
	await _fade_to(1.0, duration)


func fade_from_black(duration: float = 0.35) -> void:
	await _fade_to(0.0, duration)


func _fade_to(target_alpha: float, duration: float) -> void:
	if is_instance_valid(_fade_tween) and _fade_tween.is_running():
		_fade_tween.kill()
	_overlay.visible = true
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween = tween
	tween.tween_property(
		_overlay,
		"color:a",
		target_alpha,
		maxf(duration, 0.0)
	).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT if target_alpha > _overlay.color.a else Tween.EASE_OUT
	)
	await tween.finished
	_overlay.color = Color(FADE_COLOR.r, FADE_COLOR.g, FADE_COLOR.b, target_alpha)
	_overlay.visible = target_alpha > 0.0


func reload_current_scene_and_fade_in(duration: float = 0.35) -> void:
	var scene_tree := get_tree()
	var reload_error := scene_tree.reload_current_scene()
	if reload_error != OK:
		push_error("Could not reload the checkpoint scene: %s" % error_string(reload_error))
		await fade_from_black(duration)
		return
	await scene_tree.scene_changed
	await fade_from_black(duration)
