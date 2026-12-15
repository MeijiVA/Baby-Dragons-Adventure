shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform int mode = 0;

void fragment() {
	vec4 source = texture(screen_texture, SCREEN_UV);
	vec3 color = source.rgb;
	if (mode == 1) {
		color = vec3(
			0.567 * source.r + 0.433 * source.g,
			0.558 * source.r + 0.442 * source.g,
			0.242 * source.g + 0.758 * source.b
		);
	} else if (mode == 2) {
		color = vec3(
			0.625 * source.r + 0.375 * source.g,
			0.700 * source.r + 0.300 * source.g,
			0.300 * source.g + 0.700 * source.b
		);
	} else if (mode == 3) {
		color = vec3(
			0.950 * source.r + 0.050 * source.g,
			0.433 * source.g + 0.567 * source.b,
			0.475 * source.g + 0.525 * source.b
		);
	}
	COLOR = vec4(color, source.a);
}
