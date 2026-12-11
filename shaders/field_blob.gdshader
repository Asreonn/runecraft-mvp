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
	float inside = (field_mode == 2 || field_mode == 3 || field_mode == 5 || field_mode == 6) ? (1.0 - smoothstep(0.86, 1.0, abs(p.y))) : 1.0 - smoothstep(edge - 0.015, edge, r);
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
	} else if (field_mode == 5) {
		// G2/G6: continuous bubbling poison strip (or poison puddle) — undulating viscous green liquid + popping acid bubbles.
		float wavy = 0.78 + 0.18 * noise(vec2(UV.x * 5.0 + seed, t * 0.55));
		inside = 1.0 - smoothstep(wavy - 0.12, wavy, abs(p.y));
		vec2 g = vec2(UV.x * 3.8, p.y * 2.1);
		vec2 cid = floor(g);
		vec2 fuv = fract(g) - 0.5;
		float bph = fract(t * 0.95 + hash(cid) * 3.7);
		float brad = bph * 0.34;
		float b_ring = (1.0 - smoothstep(0.025, 0.075, abs(length(fuv) - brad))) * (1.0 - smoothstep(0.75, 0.96, bph));
		float b_fill = (1.0 - smoothstep(0.0, max(0.04, brad), length(fuv))) * 0.35 * (1.0 - step(0.85, bph));
		float sheen = smoothstep(0.52, 0.82, noise(vec2(UV.x * 4.5 - t * 0.35, p.y * 3.2 + seed)));
		hot = clamp(b_ring * 1.15 + b_fill + sheen * 0.32, 0.0, 1.0);
		mask = 0.88;
		ALBEDO = mix(body_color.rgb * 0.42, body_color.rgb * 1.08, sheen * 0.65 + (1.0 - abs(p.y)) * 0.35);
	} else if (field_mode == 6) {
		// G2/G6: continuous fire trail strip — scorched dark core + molten ember veins + licking fire edges.
		float wavy = 0.82 + 0.16 * noise(vec2(UV.x * 6.0 - t * 1.6, seed));
		inside = 1.0 - smoothstep(wavy - 0.10, wavy, abs(p.y));
		float rim = smoothstep(0.45, wavy - 0.05, abs(p.y)) * inside;
		float lick = noise(vec2(UV.x * 7.5 - t * 2.4, abs(p.y) * 4.0 + seed));
		float vein = smoothstep(0.55, 0.82, noise(vec2(UV.x * 5.0 + t * 0.7, p.y * 4.5 - t * 0.5)));
		hot = clamp(rim * smoothstep(0.32, 0.72, lick) * 1.25 + vein * 0.8, 0.0, 1.0);
		mask = 0.92;
		ALBEDO = mix(vec3(0.11, 0.07, 0.06), body_color.rgb * 0.95, max(rim * 0.85, vein * 0.6));
	} else if (field_mode == 7) {
		// G6: rippling water / conductive puddle — translucent deep sheen + concentric ripples + bright glints.
		float ripple = 0.5 + 0.5 * sin(r * 16.0 - t * 4.8 + noise(p * 3.5 + seed) * 2.5);
		float ring = smoothstep(0.70, 0.94, ripple) * (1.0 - smoothstep(0.75, 0.95, r));
		float glint = smoothstep(0.68, 0.88, noise(p * 6.0 + vec2(t * 0.4, -t * 0.35)));
		hot = clamp(ring * 0.85 + glint * 0.6, 0.0, 1.0);
		mask = 0.78;
		ALBEDO = mix(body_color.rgb * 0.45, body_color.rgb * 1.05, 0.45 + 0.55 * (1.0 - r * 0.6));
	} else {
		// G6: scorched fire/impact ground disc — dark charred center, glowing magma cracks, and hot pulsing ember rim.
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
		float crack = 1.0 - smoothstep(0.04, 0.14, d2 - d1);
		float fuel = noise(p * 5.0 - vec2(t * 0.55, t * 0.95));
		float rim_band = smoothstep(0.56, 0.82, r) * (1.0 - smoothstep(edge - 0.04, edge + 0.01, r));
		float rim_flicker = rim_band * smoothstep(0.30, 0.72, noise(vec2(atan(p.y, p.x) * 4.0 + t * 1.8, r * 4.0 + seed)));
		hot = clamp(max(crack * step(0.28, fuel), rim_flicker * 1.15), 0.0, 1.0);
		mask = 1.0;
		ALBEDO = mix(vec3(0.11, 0.08, 0.07), body_color.rgb * 0.65, max(rim_band * 0.85, crack * 0.45));
	}
	ALBEDO = mix(ALBEDO, hot_color.rgb, hot);
	float erosion = (field_mode == 5 || field_mode == 6) ? smoothstep(0.0, 0.18, COLOR.a) * COLOR.a : step(1.0 - strength, noise(p * 7.0 + seed));
	if (field_mode == 0) ALBEDO = mix(vec3(0.16, 0.14, 0.13), ALBEDO, strength);
	ALPHA = inside * mask * erosion;
}
