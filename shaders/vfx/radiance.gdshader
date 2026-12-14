shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Expand around each wedge's own 3D axis. A long beam grows in cross
// section only. Neither the source nor the destination moves.
uniform vec4 fixed_hue : source_color = vec4(0.0);
varying vec3 light_color;
varying float energy;
void vertex() {
	bool fixed_color = fixed_hue.a > 0.5;
	vec3 hue = fixed_color ? fixed_hue.rgb : INSTANCE_CUSTOM.rgb;
	if (!fixed_color && !OUTPUT_IS_SRGB) { hue = pow(hue, vec3(2.2)); }
	vec3 axis = vec3(UV2.x,UV.y,UV2.y);
	vec3 radial = VERTEX - axis;
	float width = fixed_color ? 1.0 : INSTANCE_CUSTOM.a;
	VERTEX = axis + radial * (width * 1.68);
	// View-dependent falloff on the expanded, depth-tested surface.
	vec3 facing = normalize(mat3(MODELVIEW_MATRIX) * radial + vec3(0.00001));
	energy = (0.026 + 0.24 * abs(facing.z)) * step(0.0,UV.x);
	light_color = hue * 1.24 + vec3(0.045);
}
void fragment() {
	ALBEDO = light_color;
	ALPHA = energy;
}
