extends Control

const AREA_TEXTURES: Array[String] = [
	"res://assets/backgrounds/areas/natnat_forest_01_pixelated.png",
	"res://assets/backgrounds/areas/natnat_forest_02_pixelated.png",
	"res://assets/backgrounds/areas/natnat_forest_03_pixelated.png",
	"res://assets/backgrounds/areas/natnat_forest_04_pixelated.png",
	"res://assets/backgrounds/areas/natnat_forest_05_pixelated.png",
	"res://assets/backgrounds/areas/natnat_forest_06_pixelated.png"
]
const FADE_RATIO := 0.22
const SCROLL_SPEED := 36.0
const SHADE := 0.45
const STRIP_Z_BASE := -3000
## Strips are ordered left to right so the fade edges overlap correctly. The
## ordering is mapped into this many z steps: adding the raw x offset would run
## past Godot's -4096 floor and the assignment would be silently dropped.
const STRIP_Z_SPAN := 900
const BASE_Z := -4000
const FADE_SHADER := """
shader_type canvas_item;

uniform float fade_ratio : hint_range(0.0, 0.5) = 0.22;
uniform vec3 night_color = vec3(0.063, 0.125, 0.157);
uniform float shade : hint_range(0.0, 1.0) = 0.34;

void fragment() {
	vec4 sample_color = texture(TEXTURE, UV);
	vec3 tinted = mix(sample_color.rgb, night_color, shade);
	float edge = smoothstep(0.0, fade_ratio, UV.x);
	COLOR = vec4(tinted, sample_color.a * edge);
}
"""

var _strips: Array[TextureRect] = []
var _scroll := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var base := ColorRect.new()
	base.name = "Base"
	base.color = UiTheme.NIGHT
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.z_index = BASE_Z
	add_child(base)
	var shader := Shader.new()
	shader.code = FADE_SHADER
	var fade_material := ShaderMaterial.new()
	fade_material.shader = shader
	fade_material.set_shader_parameter("fade_ratio", FADE_RATIO)
	fade_material.set_shader_parameter("shade", SHADE)
	fade_material.set_shader_parameter(
		"night_color", Vector3(UiTheme.NIGHT.r, UiTheme.NIGHT.g, UiTheme.NIGHT.b)
	)
	for path in AREA_TEXTURES:
		var texture := load(path) as Texture2D
		for copy in 2:
			var strip := TextureRect.new()
			strip.texture = texture
			strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			strip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			strip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strip.material = fade_material
			add_child(strip)
			_strips.append(strip)


func _process(delta: float) -> void:
	_scroll += delta * SCROLL_SPEED
	var view_size := size
	if view_size.x < 1.0:
		view_size = get_viewport_rect().size
	var span := view_size.x
	var count := AREA_TEXTURES.size()
	if count == 0 or span <= 0.0 or _strips.is_empty():
		return
	var fade := span * FADE_RATIO
	var step := span - fade
	var cycle := step * float(count)
	var offset := fposmod(_scroll, cycle)
	for index in _strips.size():
		var strip := _strips[index]
		var lane := float(index % count)
		var wrap_offset := 0.0 if index < count else -cycle
		var x := fposmod(lane * step - offset, cycle) + wrap_offset
		strip.visible = x <= span and x + span >= 0.0
		if not strip.visible:
			continue
		var order := (x + cycle) / (cycle + span)
		strip.z_index = STRIP_Z_BASE + int(order * float(STRIP_Z_SPAN))
		strip.position = Vector2(x, 0.0)
		strip.size = view_size
