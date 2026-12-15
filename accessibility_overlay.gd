extends CanvasLayer

var _filter: ColorRect
var _material: ShaderMaterial


func _ready() -> void:
	layer = 127
	_filter = ColorRect.new()
	_filter.name = "ColorblindFilter"
	_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = load("res://colorblind_filter.gdshader") as Shader
	_filter.material = _material
	add_child(_filter)
	apply_colorblind_mode(GameSettings.colorblind_mode)


func apply_colorblind_mode(mode: int) -> void:
	if not is_instance_valid(_filter) or not is_instance_valid(_material):
		return
	_material.set_shader_parameter("mode", clampi(mode, 0, 3))
	_filter.visible = mode > 0
