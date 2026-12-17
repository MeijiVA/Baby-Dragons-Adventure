extends Sprite2D
## Dragon Lady flying past in cutscenes: her pixel sprite drawn as a near-black
## silhouette with one glowing purple gem on her chest that pulses. Frames are
## picked from the dragon_lady_pixelated.png sheet so she reads as gliding.

const SHEET_PATH := "res://assets/sprites/characters/dragon_lady_pixelated.png"
const FRAME_SIZE := Vector2(256.0, 320.0)
## Frame order cycled while she glides.
const FLY_FRAMES: Array[int] = [1, 2, 3, 2]
const FRAME_TIME := 0.14
const SILHOUETTE_SCALE := 0.55
const SILHOUETTE_SHADER := """
shader_type canvas_item;

uniform vec4 body_color : source_color = vec4(0.035, 0.02, 0.07, 1.0);
uniform vec4 gem_color : source_color = vec4(0.72, 0.32, 1.0, 1.0);
uniform vec4 gem_core : source_color = vec4(0.98, 0.86, 1.0, 1.0);
uniform float gem_pulse : hint_range(0.0, 1.5) = 1.0;
uniform vec2 gem_center = vec2(0.42, 0.53);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 d = (UV - gem_center) * vec2(1.0, 320.0 / 256.0);
	float dist = length(d);
	float glow = smoothstep(0.36, 0.0, dist);
	float core = smoothstep(0.07, 0.025, dist);
	vec3 color = body_color.rgb + gem_color.rgb * glow * 0.6 * gem_pulse;
	color = mix(color, gem_core.rgb, clamp(core * gem_pulse, 0.0, 1.0));
	COLOR = vec4(color, tex.a);
}
"""

var _clock := 0.0
var _material: ShaderMaterial
static var _sheet_texture: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _sheet_texture == null:
		_sheet_texture = load(SHEET_PATH) as Texture2D
	texture = _sheet_texture
	region_enabled = true
	region_rect = Rect2(Vector2(FLY_FRAMES[0] * FRAME_SIZE.x, 0.0), FRAME_SIZE)
	scale = Vector2.ONE * SILHOUETTE_SCALE
	_material = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = SILHOUETTE_SHADER
	_material.shader = shader
	material = _material
	_apply_frame()


func _process(delta: float) -> void:
	_clock += delta
	_apply_frame()
	if _material != null:
		# The gem pulses steadily so it reads as glowing even on a still frame.
		_material.set_shader_parameter("gem_pulse", 0.78 + 0.32 * sin(_clock * 7.5))


func _apply_frame() -> void:
	var step := int(_clock / FRAME_TIME) % FLY_FRAMES.size()
	var frame := FLY_FRAMES[step]
	region_rect = Rect2(Vector2(float(frame) * FRAME_SIZE.x, 0.0), FRAME_SIZE)
