shader_type spatial;
// True one-cell footprint. Fire consumes connected patches; lava flows between
// stationary fractured crust islands, with growing/bursting bubble lenses.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform vec4 body_color : source_color;
uniform vec4 hot_color : source_color;
uniform float strength = 1.0;
uniform float seed = 0.0;
uniform float sim_time = 0.0;
uniform int field_mode = 0;
uniform float flow_direction = -1.0;
uniform float flow_anchor = 0.5;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), u.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1)), u.x), u.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = 0.88 - noise(p * 3.0 + seed) * 0.12;
	// Route UV.x follows arc length through actual bends; UV.y spans its width.
	float inside = (field_mode == 2 || field_mode == 3) ? (1.0 - smoothstep(0.86, 1.0, abs(p.y))) : 1.0 - smoothstep(edge - 0.015, edge, r);
	float t = sim_time;
	float hot, mask;
	if (field_mode == 1) {
		// Cellular fracture distance: irregular crust islands separated by channels.
		// R11 (REVIEW_10-3): the channels run FULL hot between a darker crust — a molten
		// pool, not a thin crack web.
		vec2 q = p * 3.5, cell = floor(q);
		float d1 = 10.0, d2 = 10.0;
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				vec2 o = vec2(float(x), float(y));
				vec2 c = o + vec2(hash(cell + o), hash(cell + o + 9.7)) - fract(q);
				float d = dot(c,c);
				if (d < d1) { d2 = d1; d1 = d; } else { d2 = min(d2,d); }
			}
		}
		float channel = 1.0 - smoothstep(0.06, 0.18, d2 - d1);
		float flow = step(0.45, noise(p * 6.0 - vec2(t * 0.45, t * 0.2)));
		vec2 bp = fract(p * 2.2 + seed) - 0.5;
		float phase = fract(t * 0.7 + hash(floor(p * 2.2)));
		float bubble = (1.0 - smoothstep(0.015, 0.04, abs(length(bp) - phase * 0.22))) * (1.0 - step(0.85, phase));
		hot = max(channel * flow, bubble * 1.2);
		mask = 1.0; // opaque dark crust stays visible between hot channels
		ALBEDO = mix(body_color.rgb * 0.30, body_color.rgb, channel);
	} else if (field_mode == 2) {
		// Backward current (R11 / REVIEW_10-3): real CHEVRONS march along the route — each
		// band is an arrow head pointing WITH the travel, opening behind its tip — inside a
		// bright narrow core lane with feathered band edges. A directed flow volume.
		float b = UV.x * 6.0 + flow_direction * t * 1.5;
		float u = fract(b);
		float uu = (flow_direction < 0.0) ? u : 1.0 - u;
		float open = uu * 0.5;
		float chev = (1.0 - smoothstep(open - 0.07, open + 0.02, abs(p.y)))
			* step(0.05, uu) * (1.0 - smoothstep(0.86, 1.0, uu));
		float core = 1.0 - smoothstep(0.16, 0.5, abs(p.y));
		float edging = 1.0 - smoothstep(0.86, 1.0, abs(p.y));
		hot = step(0.5, chev) * (0.6 + 0.4 * core);
		mask = edging * (0.10 + 0.90 * max(chev, 0.16 * core));
		ALBEDO = mix(body_color.rgb * 0.55, body_color.rgb, core);
	} else if (field_mode == 3) {
		// Converging vortex (R11 / REVIEW_10-3): intake fronts feed in from BOTH ends,
		// rotating spiral arms cross the whole band, and a STANDING EYE sits at the real
		// anchor — the field gathers into a distinct volume, it is not one more strip.
		float along = UV.x - flow_anchor;
		float pull = 1.0 - abs(p.y);
		float fronts = fract(abs(along) * 7.0 + t * 1.6 + pull * 0.5);
		float intake = 1.0 - smoothstep(0.12, 0.26, abs(fronts - 0.5));
		vec2 rel = vec2(along * 3.0, p.y * 1.6);
		float arms = step(0.45, sin(atan(rel.y, rel.x) * 2.0 + length(rel) * 10.0 - t * 4.0)) * pull;
		float eye = 1.0 - smoothstep(0.05, 0.16, length(vec2(along * 1.4, p.y * 0.9)));
		hot = max(max(intake * pull * 0.85, arms * 0.7), eye);
		mask = 0.12 + 0.78 * max(max(intake * pull, arms), eye * 1.2);
		ALBEDO = mix(body_color.rgb * 0.5, body_color.rgb, max(max(pull * intake, arms), eye));
	} else if (field_mode == 4) {
		// A separate circular standing eye at the exact anchor, independent of route UVs.
		float ring = step(0.58, sin(atan(p.y, p.x) * 3.0 + r * 12.0 + t * 4.0));
		hot = ring * step(0.20, r);
		mask = step(0.12, r);
		ALBEDO = body_color.rgb * 0.28;
	} else {
		vec2 q = p * 3.1, cell = floor(q);
		float d1 = 10.0, d2 = 10.0;
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				vec2 o = vec2(float(x), float(y));
				vec2 site = o + vec2(hash(cell + o), hash(cell + o + 9.7)) - fract(q);
				float d = dot(site, site);
				if (d < d1) { d2 = d1; d1 = d; } else { d2 = min(d2, d); }
			}
		}
		float crack = 1.0 - smoothstep(0.04, 0.13, d2 - d1);
		float fuel = noise(p * 5.0 - vec2(t * 0.45, t * 0.8));
		hot = crack * step(0.32, fuel);
		mask = 1.0;
		ALBEDO = body_color.rgb * 0.24;
	}
	ALBEDO = mix(ALBEDO, hot_color.rgb, hot);
	float erosion = step(1.0 - strength, noise(p * 7.0 + seed));
	if (field_mode == 0) ALBEDO = mix(vec3(0.16, 0.14, 0.13), ALBEDO, strength);
	ALPHA = inside * mask * erosion;
}
