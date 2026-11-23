// Status skin (Claude 2026-11-23, user: "durumlar için düşmanlara materyal tarzı shader; tick için de shader"):
// one SHARED overlay material on every enemy mesh that carries a status; everything per-enemy comes from instance
// uniforms (mode, element colours, body height, tick pulse), so N enemies never mean N materials.
// R11 (REVIEW_10-1, Claude r10 art note): the patterns run at a readable scale and FULL opacity —
// hard toon edges, two element tones, no soft alpha wash. The DoT tick is a body-wide hot flash.
// View only — gameplay never reads it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

instance uniform float st_mode = 0.0;     // 0 off, 1 burn, 2 poison, 3 wet, 4 charge, 5 bleed, 6 chill, 7 light, 8 rune mark, 9 stun
instance uniform vec4 st_a : source_color = vec4(1.0, 0.45, 0.1, 1.0);   // element core
instance uniform vec4 st_b : source_color = vec4(1.0, 0.85, 0.35, 1.0);  // element hot
instance uniform float st_tick_mode = 0.0;
instance uniform float st_pulse = 0.0;    // 1 at a DoT tick, decays to 0 (scripts/vfx/status_skin.gd)
instance uniform vec4 st_tick : source_color = vec4(1.0, 0.85, 0.35, 1.0);  // the TICKING element's hot tone (R12: a poison tick flares green even on a burning body)
instance uniform float st_h = 0.45;       // drawn body height (world units)
instance uniform float st_seed = 0.0;
instance uniform float st_y0 = 0.0;      // mesh origin height above the body's lowest point
// R12 (REVIEW_11-5): the shared simulation clock from the kit — set once per frame by
// status_skin.step(); patterns freeze on pause and follow the game speed, unlike TIME.
uniform float st_time = 0.0;

varying vec3 lp;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - NODE_POSITION_WORLD;
}

void fragment() {
	float mode = floor(st_mode + 0.5);
	if (mode < 0.5) {
		discard;
	}
	float h = clamp((lp.y + st_y0) / max(st_h, 0.05), 0.0, 1.3);
	vec3 q = lp / max(st_h, 0.05) + vec3(st_seed * 3.1);
	float fres = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = step(0.55, fres);
	float t = st_time;
	vec3 col = st_a.rgb;
	float a = 0.0;
	if (mode < 1.5) {
		// burn: BIG flame tongues climbing the body, hot core tips, charred feet
		// (R11: scale 3.2 not 4.0, full opacity — the pattern reads at the opening zoom).
		float n = vnoise(vec3(q.x * 3.2, q.y * 2.6 - t * 3.2, q.z * 3.2));
		float fl = step(0.48, n * (1.25 - h * 0.55));
		float hot = step(0.60, n * (1.25 - h * 0.55));
		col = mix(st_a.rgb, st_b.rgb, hot);
		a = max(fl, rim * 0.95);
		float charred = step(h, 0.30) * (1.0 - fl);
		col = mix(col, vec3(0.12, 0.06, 0.04), charred);
		a = max(a, charred * 0.6);
	} else if (mode < 2.5) {
		// poison: wide glowing veins + rising bubbles (R11: vein width doubled, full opacity).
		float v = abs(vnoise(q * 4.2 + vec3(0.0, t * 0.5, 0.0)) - 0.5);
		float vein = step(v, 0.11 + 0.04 * sin(t * 4.0));
		float bub = step(0.72, vnoise(q * 8.0 - vec3(0.0, t * 2.4, 0.0)));
		col = mix(st_a.rgb, st_b.rgb, bub);
		a = max(max(vein, bub), rim * 0.6);
	} else if (mode < 3.5) {
		// wet: dark glossy skin with drips running down
		float drip = step(0.72, vnoise(vec3(q.x * 9.0, q.y * 1.6 + t * 1.6, q.z * 9.0)));
		col = mix(st_a.rgb * 0.45, st_b.rgb, max(drip, step(0.8, fres)));
		a = 0.42 + 0.48 * max(drip, step(0.8, fres));
	} else if (mode < 4.5) {
		// charge: violet rim flicker + wide arcs crawling over the body (R11: thicker arcs).
		float fl = step(0.45, fract(t * 11.0 + st_seed));
		float arc = step(abs(vnoise(vec3(q.x * 4.0 + t * 5.0, q.y * 4.0, q.z * 4.0 - t * 3.0)) - 0.5), 0.06);
		col = mix(st_a.rgb, vec3(1.0), arc * 0.6);
		a = max(arc, rim * (0.55 + 0.4 * fl));
	} else if (mode < 5.5) {
		// bleed: crimson veins beating (R11: wider veins, harder beat).
		float beat = 0.5 + 0.5 * sin(t * 7.0);
		float v = abs(vnoise(q * 3.8) - 0.5);
		float vein = step(v, 0.08 + 0.06 * beat);
		col = mix(st_a.rgb, st_b.rgb, beat * vein);
		a = max(vein, rim * 0.5);
	} else if (mode < 6.5) {
		// chill / slow: cold grey-blue coat + big frost crystals + white rim
		float frost = step(0.58, vnoise(q * 5.5));
		col = mix(vec3(0.55, 0.7, 0.85), st_b.rgb, max(frost, rim));
		a = 0.38 + 0.55 * max(frost, rim);
	} else if (mode < 7.5) {
		// light / blind: strong golden rim halo + shimmer bands
		float band = step(0.7, fract(h * 3.0 - t * 0.8));
		col = mix(st_a.rgb, st_b.rgb, band);
		a = max(step(0.4, fres) * 0.95, band * 0.6);
	} else if (mode < 8.5) {
		// rune mark (imprint, mana mark, prime, shred): dashed rune ring turning around the waist + rim
		float ang = atan(lp.z, lp.x) / 6.2831853;
		float dash = step(0.5, fract(ang * 10.0 + t * 0.6));
		float ring = step(abs(h - 0.5), 0.12) * dash;
		col = mix(st_a.rgb, st_b.rgb, ring);
		a = max(ring, rim * 0.7);
	} else {
		// stun: hard yellow flash across the body + rim flicker (R11: full-body, reads far away)
		float flash = step(0.5, fract(t * 8.0));
		a = max(rim * flash, 0.30 * flash);
		col = st_b.rgb;
	}
	// DoT tick pulse (user: "tick için de shader"): the whole body flares for a beat in the
	// TICKING element's hot tone (R12 / REVIEW_11-4) — which status is ticking reads at the
	// opening zoom even when the worn skin is a different, higher-priority status.
	float p = clamp(st_pulse, 0.0, 1.0);
	float tick_pattern = step(0.48, vnoise(q * 4.0 - vec3(0.0, t * 3.0, 0.0)));
	if (st_tick_mode > 1.5 && st_tick_mode < 2.5) tick_pattern = step(abs(vnoise(q * 4.2) - 0.5), 0.12);
	if (st_tick_mode > 3.5 && st_tick_mode < 4.5) tick_pattern = step(abs(vnoise(q * 4.0 + vec3(t * 5.0, 0.0, -t * 3.0)) - 0.5), 0.07);
	if (st_tick_mode > 4.5) tick_pattern = step(abs(vnoise(q * 3.8) - 0.5), 0.14);
	col = mix(col, st_tick.rgb * mix(0.65, 1.2, tick_pattern), p * 0.95);
	a = max(a, p * 0.9);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
