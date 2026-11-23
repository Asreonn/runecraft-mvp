shader_type spatial;
// Crossed upright pack silhouettes: fire rises, ice fractures, water curls.
// The normalised outer corner plus sway is < 1, so all horizontal geometry
// remains inside the instantaneous gameplay disk at every progress value.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D flip : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D breakup : filter_linear_mipmap, repeat_enable;
uniform vec2 grid = vec2(4.0);
uniform float frames = 16.0;
uniform vec4 body_color : source_color;
uniform vec4 crest_color : source_color;
uniform int element_mode = 0;
instance uniform float progress = 0.0;
instance uniform float fade = 1.0;
varying float phase;
void vertex() {
	float h = 1.0 - UV.y;
	phase = UV2.x * 7.0 + UV2.y * 11.0;
	float rise = smoothstep(0.0, 0.12, progress);
	if (element_mode == 0) {
		VERTEX.xz += vec2(sin(progress * 15.0 + phase), cos(progress * 13.0 + phase)) * h * h * 0.055;
		VERTEX.y *= rise * (0.65 + 0.3 * sin(phase + progress * 12.0));
	} else if (element_mode == 1) {
		VERTEX.xz += UV2 * h * 0.11;
		VERTEX.y *= rise * (0.55 + 0.4 * abs(sin(phase)));
	} else if (element_mode == 2) {
		// The broken crown already curls in its geometry; keep the real R.
		VERTEX.xz += UV2 * sin(h * 2.6) * 0.05;
		VERTEX.y *= rise * (0.75 - progress * 0.45);
	} else if (element_mode == 3) {
		// Whole bubble pockets rise on staggered phases rather than crushing every
		// vertical card into one green curtain. Horizontal footprint is unchanged.
		VERTEX.y += sin(progress * 10.0 + phase) * 0.16;
		VERTEX.y *= rise;
	} else if (element_mode == 5) {
		// R11 light pillar (TASK 17:00): a straight column rises fast and holds —
		// no sway, the rings of the radial book read as stacked light bands.
		VERTEX.y *= smoothstep(0.0, 0.08, progress) * (0.9 + 0.15 * sin(phase + progress * 18.0));
	} else if (element_mode == 6) {
		// Rotate actual horizontal rune sheets in alternating directions at three heights.
		float angle = progress * (UV2.x == 1.0 ? -5.0 : 4.0);
		VERTEX.xz = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * VERTEX.xz;
		VERTEX.y *= rise;
	} else {
		VERTEX.xz += vec2(-UV2.y, UV2.x) * h * 0.13 * sin(progress * 12.0);
		VERTEX.y *= 0.5;
	}
}
void fragment() {
	float pr = clamp(progress, 0.0, 0.999);
	float frame = min(floor(pr * frames), frames - 1.0);
	vec2 cell = vec2(mod(frame, grid.x), floor(frame / grid.x));
	vec4 stamp = texture(flip, (cell + clamp(UV, vec2(0.004), vec2(0.996))) / grid);
	float mask = smoothstep(0.38, 0.46, stamp.a);
	if (element_mode == 1) {
		// Each slab ends in an asymmetric crystal point; cut facets, not flames.
		float peak = 1.0 - abs(UV.x - 0.4) * 1.8;
		mask = step(1.0 - UV.y, peak) * step(0.08, UV.x) * step(UV.x, 0.9);
	}
	float n = texture(breakup, UV * 1.3 + phase).r;
	mask *= smoothstep(smoothstep(0.55, 1.0, pr) - 0.04, smoothstep(0.55, 1.0, pr) + 0.04, n);
	float light = step(0.68, stamp.r + stamp.g * 0.25);
	if (element_mode == 0 || element_mode == 2 || element_mode == 3) {
		// Geometry owns these open silhouettes, the user's pack owns their animated
		// interior. Faint/empty atlas frames cannot erase every rising tongue or crest.
		float erode = smoothstep(0.60, 1.0, pr);
		mask = smoothstep(erode - 0.025, erode + 0.025, n);
		if (element_mode == 0) light = max(light, step(0.72, UV.x + n * 0.15));
		if (element_mode == 2) light = max(light, 1.0 - step(0.24 + n * 0.12, UV.y));
		if (element_mode == 3) light = max(light, step(0.72, UV.x + UV.y * 0.22));
	}
	if (element_mode == 1) light = step(0.52, UV.x + UV.y * 0.18);
	if (element_mode == 5) {
		// R12 (REVIEW_11-2): the light column reads as ONE full-height silhouette in the
		// game view — the book's rings become bright shimmer bands on a mostly-solid beam,
		// not three faint stamps.
		float h = 1.0 - UV.y;
		float beam = 0.72 + 0.28 * step(0.55, fract(h * 7.0 - pr * 2.5 + n * 0.5));
		ALBEDO = mix(body_color.rgb, crest_color.rgb, max(light, 0.55));
		ALPHA = max(mask, 0.85) * beam * fade * (1.0 - smoothstep(0.86, 1.0, pr));
	} else if (element_mode == 6) {
		// The approved rune-ring atlas supplies every floating ring's silhouette.
		ALBEDO = mix(body_color.rgb, crest_color.rgb, light);
		ALPHA = mask * fade * (1.0 - smoothstep(0.82, 1.0, pr));
	} else {
		ALBEDO = mix(body_color.rgb, crest_color.rgb, light);
		ALPHA = mask * fade * (1.0 - smoothstep(0.86, 1.0, pr));
	}
}
