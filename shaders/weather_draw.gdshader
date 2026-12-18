// Draw pass for biome weather particles (shaders/weather_particles.gdshader). Unshaded, flat voxel look:
// `billboard` squares face the camera (dust, pollen, ash, embers); otherwise the mesh keeps the particle's own
// orientation (tumbling snow cubes, wind streaks) with a cheap fixed sun shading so cubes read as 3D.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;

uniform bool billboard = false;
uniform float energy = 1.0;              // >1 pushes the colour past the glow threshold (embers)
uniform vec3 sun_dir = vec3(-0.5, -0.7, -0.5);
uniform float shade = 0.0;               // 0 = flat colour, 1 = full fake sun shading on the cube faces

varying vec3 v_n;

void vertex() {
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
}

void fragment() {
	float lit = 0.74 + 0.30 * max(dot(v_n, -normalize(sun_dir)), 0.0) + 0.08 * v_n.y;
	vec3 c = COLOR.rgb * mix(1.0, lit, shade);
	ALBEDO = c * energy;
	ALPHA = COLOR.a;
}
