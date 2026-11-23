shader_type spatial;
// Persistent open intake funnel / molten bubble caps, on the simulation clock.
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 body_color : source_color;
uniform vec4 hot_color : source_color;
uniform float sim_time = 0.0;
uniform float strength = 1.0;
uniform int volume_mode = 0;
uniform sampler2D flip : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(4.0);
uniform float frames = 16.0;
varying float phase;
varying float height;
void vertex() {
	height = UV.y;
	phase = UV2.x * 7.0 + UV2.y * 11.0;
	if (volume_mode == 1) {
		// Bubble rise/collapse is driven once per pocket from the field simulation age.
	} else if (volume_mode == 2) {
		float h = 1.0 - UV.y;
		VERTEX.xz += vec2(sin(sim_time * 5.0 + phase), cos(sim_time * 4.0 + phase)) * h * h * 0.035;
		VERTEX.y *= 0.75 + 0.25 * sin(sim_time * 6.0 + phase);
	}
}
void fragment() {
	float band = step(0.58, fract(UV.x * 3.0 + height * 2.5 + sim_time * 1.2));
	float erosion = step(1.0 - strength, fract(UV.x * 17.0 + UV.y * 11.0));
	if (volume_mode == 0) {
		// Large OPEN helical ribs, with empty gaps; the ground eye stays anchored below.
		ALBEDO = mix(body_color.rgb * 0.45, hot_color.rgb, step(0.85, fract(UV.x * 3.0 + height * 2.5 + sim_time * 1.2)));
		ALPHA = band * erosion * 0.92;
	} else if (volume_mode == 2) {
		float frame = mod(floor(sim_time * 13.0 + phase * 3.0), frames);
		vec2 cell = vec2(mod(frame, grid.x), floor(frame / grid.x));
		vec4 stamp = texture(flip, (cell + clamp(UV, vec2(0.004), vec2(0.996))) / grid);
		float hot = max(step(0.72, UV.x + stamp.r * 0.18), step(0.68, stamp.r));
		vec3 fire = mix(body_color.rgb, hot_color.rgb, hot);
		ALBEDO = mix(vec3(0.16, 0.14, 0.13), fire, strength);
		ALPHA = erosion;
	} else {
		ALBEDO = mix(body_color.rgb * 0.32, hot_color.rgb, (1.0 - step(0.55, UV.y)));
		ALPHA = erosion;
	}
}
