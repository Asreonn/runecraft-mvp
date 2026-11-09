shader_type spatial;
// Camera-facing soft glow quad: projectile halos, orbiting grade motes, stun stars (shape 1).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(1.0);
uniform float hdr = 1.5;
uniform int shape = 0;
instance uniform float fade = 1.0;

void vertex() {
	// Billboard, keeping the node's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float m;
	float hot;
	if (shape == 1) {
		m = (exp(-abs(p.x) * 7.0) + exp(-abs(p.y) * 7.0)) * (1.0 - smoothstep(0.4, 1.0, d)) + exp(-d * d * 8.0);
		hot = exp(-d * d * 25.0);
	} else {
		m = exp(-d * d * 4.0) * (1.0 - smoothstep(0.9, 1.0, d));
		hot = exp(-d * d * 20.0);
	}
	ALBEDO = mix(color.rgb, vec3(1.0), hot * 0.7) * hdr * m * fade;
	ALPHA = 1.0;
}
