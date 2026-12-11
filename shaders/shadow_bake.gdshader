// Baked sun shadows (user 2026-12-03: "the sun, the light and the objects are fixed — render the shadows once instead of
// computing them every frame"). Drawn ONLY inside scripts/world/baked_shadows.gd's one-shot top-down viewport: every
// static caster is flattened along the sun direction onto its own base plane and written white on black. The ground
// shader then reads that mask (shaders/ground_tiles.gdshader `baked_shadow`).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform vec3 sun_dir = vec3(0.0, -1.0, 0.0);   // direction the light travels (y < 0)

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float base = MODEL_MATRIX[3].y;                // the caster's own base (plateau props shade their plateau)
	float h = max(w.y - base, 0.0);
	w += sun_dir * (h / max(-sun_dir.y, 0.05));
	w.y = base;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	ALBEDO = vec3(1.0);
}
