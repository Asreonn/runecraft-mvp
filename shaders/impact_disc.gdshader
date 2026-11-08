shader_type spatial;
// Area impact (meteor area, golem slam, frost nova, area blasts): one round shock disc the size of the true impact
// radius instead of a lit square per grid cell (user, 2026-11-08: "there are still square, grid-based areas").
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float t : hint_range(0.0, 1.0) = 0.0;     // 0 → 1 over the effect's life

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (d > 1.0) discard;
	float front = smoothstep(0.0, 0.35, t);                 // shock front sweeps out fast
	float rim = 1.0 - smoothstep(0.0, 0.10, abs(d - front)); // bright expanding ring
	float body = (1.0 - smoothstep(0.0, front + 0.001, d)) * 0.35;
	float edge = 1.0 - smoothstep(0.92, 1.0, d);
	float fade = 1.0 - smoothstep(0.35, 1.0, t);
	ALBEDO = tint.rgb;
	ALPHA = clamp((rim * 0.9 + body) * edge * fade, 0.0, 1.0) * 0.8;
}
