shader_type canvas_item;
render_mode unshaded;

uniform sampler2D rune_mask : filter_linear;
uniform vec3 tint_ratio = vec3(1.0);

void fragment() {
	vec4 portrait = COLOR;
	float coverage = texture(rune_mask, UV).r;
	portrait.rgb *= mix(vec3(1.0), tint_ratio, coverage);
	COLOR = portrait;
}
