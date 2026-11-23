shader_type spatial;
// Full-radius instantaneous contact: pack silhouette clipped to the real disk.
// R11 (REVIEW_10-2, TASK 17:00): the interior is a PREMIUM toon surface, not a faint wash —
// a bright filled-disk flash opens the area, the element pattern spreads from the centre
// outward, hard-edged lanes run fully opaque with empty gaps, then everything erodes.
// No propagation clock, white core or ink border.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D flip : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D breakup : filter_linear_mipmap, repeat_enable;
uniform vec2 grid = vec2(4.0);
uniform float frames = 16.0;
uniform vec4 body_color : source_color;
uniform vec4 crest_color : source_color;
// 0 combustion, 1 facets/fracture, 2 discharge, 3 liquid, 4 spiral/sigil
uniform int flow = 0;
uniform int liquid_mode = 0; // 1 = sparse poison boil pockets, 0 = broken water fronts
instance uniform float progress = 0.0;
instance uniform float fade = 1.0;

// Nearest/second-nearest cellular sites produce branching, broken junctions, never
// angular sine arms. Sites stay fixed while the heat travels along their channels.
float fracture(vec2 p) {
	vec2 q = p * 3.2;
	vec2 cell = floor(q);
	float d1 = 10.0, d2 = 10.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 o = vec2(float(x), float(y));
			vec2 site = o + texture(breakup, (cell + o) * 0.173 + 0.31).rg - fract(q);
			float d = dot(site, site);
			if (d < d1) { d2 = d1; d1 = d; } else { d2 = min(d2, d); }
		}
	}
	return 1.0 - smoothstep(0.035, 0.12, d2 - d1);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float aa = max(fwidth(r), 0.004);
	float disk = 1.0 - smoothstep(1.0 - aa, 1.0, r);
	float a = atan(p.y, p.x);
	float age = clamp(progress, 0.0, 0.999);
	float f = min(floor(age * frames), frames - 1.0);
	vec2 cell = vec2(mod(f, grid.x), floor(f / grid.x));
	// Stretch the approved pack silhouette across the footprint, then clip it;
	// unlike a small square card its corners do not dictate the disk's coverage.
	vec2 q = clamp(p * 0.4 + 0.5, vec2(0.004), vec2(0.996));
	vec4 stamp = texture(flip, (cell + q) / grid);
	float n = texture(breakup, p * 0.8 + vec2(0.13, 0.37)).r;
	float lane = 0.0;
	if (flow == 0) {
		float broken = step(0.22, texture(breakup, p * 2.4 + 0.2).r);
		lane = fracture(p + vec2(n - 0.5, n * 0.3) * 0.12) * broken;
	} else if (flow == 1) {
		float aw = a + (n - 0.5) * 0.9;
		lane = 1.0 - smoothstep(0.03, 0.075, abs(sin(aw * 5.0 + floor(r * 5.0) * 0.6)) * max(r, 0.12));
	} else if (flow == 2) {
		lane = 1.0 - smoothstep(0.025, 0.065, abs(sin(a * 4.0 + floor(r * 9.0) * 1.3)) * max(r, 0.15));
	} else if (flow == 3) {
		if (liquid_mode == 1) {
			vec2 cells = p * 2.6;
			vec2 pocket = fract(cells) - 0.5;
			float phase = fract(age * 2.5 + texture(breakup, floor(cells) * 0.13).r);
			lane = (1.0 - smoothstep(0.025, 0.07, abs(length(pocket) - phase * 0.3))) * step(0.32, n);
		} else {
			lane = step(0.70, sin(r * 17.0 - age * 8.0 + n * 3.0)) * step(0.3, n);
		}
	} else if (flow == 5) {
		// R12 (REVIEW_11-2): arcane is a MULTI-LAYER turning rune circle, not one spiral
		// stamp — three dashed rings at different radii, each rotating its own way.
		float ring_r[3] = float[3](0.34, 0.64, 0.93);
		float band = 0.0;
		for (int i = 0; i < 3; i++) {
			float w = 0.07 - float(i) * 0.012;
			float on = 1.0 - smoothstep(w - 0.02, w + 0.02, abs(r - ring_r[i]));
			float dir = (i == 1) ? -1.0 : 1.0;
			float dash = step(0.42, fract(a * (6.0 - float(i)) + float(i) * 0.31 + age * (1.8 + 0.5 * float(i)) * dir));
			band = max(band, on * dash);
		}
		lane = band;
	} else {
		lane = step(0.68, sin(a * 3.0 + r * 15.0 - age * 5.0));
	}
	float silhouette = smoothstep(0.38, 0.46, stamp.a);
	// The pattern grows from the centre to the true rim, then erodes away (TASK 17:00).
	float reach = smoothstep(0.0, 0.35, age) * 1.12 + 0.18;
	float spread = 1.0 - smoothstep(reach - 0.10, reach, r);
	float erode = smoothstep(0.62, 1.0, age);
	float remain = smoothstep(erode * 0.95 - 0.04, erode * 0.95 + 0.04, n);
	// Toon contract (R11): lanes run at full opacity, the silhouette body carries the
	// element's darker tone, the gaps stay empty — value contrast against the ground,
	// never a translucent tint wash.
	// R12 (REVIEW_11-2): the crust tone and the silhouette weight are per-flow —
	// combustion/fracture/arcane read as a DARK CRUST with bright cracks or rings (the
	// r11 frames showed a flat orange disk / a turquoise stamp instead), the softer liquid
	// and spiral flows keep the brighter body.
	float crust = 0.72;
	float body_weight = 0.92;
	if (flow == 0 || flow == 1) {
		crust = (flow == 1) ? 0.50 : 0.34;
		body_weight = (flow == 1) ? 0.70 : 0.55;
	} else if (flow == 3) {
		crust = 0.40;
		body_weight = 0.35;
	} else if (flow == 5) {
		crust = 0.40;
		body_weight = 0.35;
	}
	float pattern = max(silhouette * spread * body_weight, lane * spread);
	if (flow == 0) pattern = spread; // opaque charred substrate between the bright fissures
	float bright = max(step(0.55, stamp.r + stamp.g * 0.3) * silhouette, lane) * spread;
	if (flow == 0 || flow == 3) bright = lane * spread; // never let a filled atlas frame erase the dark crust
	ALBEDO = mix(body_color.rgb * crust, crest_color.rgb, clamp(bright, 0.0, 1.0));
	float body_a = pattern * remain * fade;
	// Opening beat: one bright filled disk announces the true radius, then hands the
	// disk over to the pattern (Claude r10: "açılışta 0,1 s parlak dolu disk flaşı").
	float flash = (1.0 - smoothstep(0.04, 0.16, age)) * (1.0 - age * 0.35);
	ALBEDO = mix(ALBEDO, crest_color.rgb * 1.15, flash * 0.8);
	body_a = max(body_a, flash * 0.85 * remain);
	ALPHA = disk * clamp(body_a, 0.0, 1.0);
}
