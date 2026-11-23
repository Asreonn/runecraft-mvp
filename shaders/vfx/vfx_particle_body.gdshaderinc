// Stateless GPU particles drawn from one MultiMesh ring buffer (scripts/vfx/vfx_batch.gd).
// Per instance (written once when the particle is born, never updated by the CPU):
//   MODEL_MATRIX[0].xyz  initial velocity (world units / s)
//   MODEL_MATRIX[1].xyz  constant acceleration (gravity, buoyancy)
//   MODEL_MATRIX[2].xyz  x = drag, y = wobble amplitude, z = end size ratio
//   MODEL_MATRIX[3].xyz  birth position
//   INSTANCE_CUSTOM      x = birth time, y = life, z = size, w = shape id + seed (fract)
//   COLOR                rgb colour, a = intensity (HDR multiplier for additive, opacity for soft)
// Position, size and colour over life are evaluated here from `vfx_time` (the game-speed-aware VFX clock).
#ifdef VFX_SOFT
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
#else
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
#endif
#include "res://shaders/vfx/vfx_common.gdshaderinc"

uniform float vfx_time = 0.0;
uniform float size_mult = 1.0;          // quality / zoom LOD on the whole batch

// Crisp shape masks shared by the additive batch and the alpha "body" variants (soft shapes 10+k).
// 0 glow  1 spark  2 ember  3 star  4 snow  5 bubble  6 drop  7 glyph  8 shard  9 crackle  10 ring
float vfx_shape_mask(float shape, vec2 p, float d, float k, float seed, out float hot) {
	float m = 0.0;
	hot = 0.0;
	if (shape == 0.0) {
		m = exp(-d * d * 4.5) * (1.0 - smoothstep(0.98, 1.0, d));
		hot = exp(-d * d * 18.0);
	} else if (shape == 1.0) {
		m = exp(-p.x * p.x * 9.0) * (1.0 - smoothstep(0.55, 1.0, abs(p.y)));
		hot = exp(-p.x * p.x * 40.0) * (1.0 - abs(p.y));
	} else if (shape == 2.0) {
		// flame tongue: teardrop pointing up the screen, eroded by streak noise
		vec2 q = vec2(p.x * (1.35 + 0.6 * max(p.y, 0.0)), p.y);
		float body = 1.0 - smoothstep(0.45, 0.95, length(q + vec2(0.0, 0.25)));
		float er = vfx_streak(vec2(p.x * 0.25 + seed, p.y * 0.18 - k * 0.8));
		m = body * smoothstep(k * 0.75, k * 0.75 + 0.35, er + 0.25);
		hot = body * (1.0 - smoothstep(0.0, 0.6, length(q + vec2(0.0, 0.35)))) * (1.0 - k);
	} else if (shape == 3.0) {
		// sharp 4-point glint: astroid |x|^s + |y|^s (after BinbunVFX StylizedHitFX four_point_star, user-supplied pack)
		vec2 a = abs(p);
		float v = pow(a.x, 0.55) + pow(a.y, 0.55);
		m = 1.0 - smoothstep(0.8, 0.98, v);
		hot = 1.0 - smoothstep(0.3, 0.55, v);
	} else if (shape == 4.0) {
		float ang = atan(p.y, p.x);
		float arm = abs(fract(ang * 3.0 / 6.2831 + 0.5) - 0.5);
		m = (1.0 - smoothstep(0.0, 0.09, arm * d * 2.6)) * (1.0 - smoothstep(0.75, 1.0, d)) + exp(-d * d * 14.0) * 0.6;
		hot = exp(-d * d * 22.0);
	} else if (shape == 5.0) {
		float ring = 1.0 - smoothstep(0.0, 0.16, abs(d - 0.72));
		float spec = exp(-dot(p - vec2(-0.28, 0.32), p - vec2(-0.28, 0.32)) * 30.0);
		m = (ring * 0.9 + exp(-d * d * 3.0) * 0.18 + spec) * (1.0 - smoothstep(0.75, 1.0, k * (0.6 + seed * 0.5)));
		hot = spec;
	} else if (shape == 6.0) {
		vec2 q = vec2(p.x * (1.0 + 0.55 * max(p.y, 0.0)), p.y + 0.15);
		m = 1.0 - smoothstep(0.55, 0.75, length(q));
		hot = exp(-dot(p - vec2(-0.2, -0.05), p - vec2(-0.2, -0.05)) * 25.0);
	} else if (shape == 7.0) {
		// rune glyph: diamond frame with a cross bar, crisp lines
		float dia = abs(abs(p.x) + abs(p.y) - 0.62);
		float bar = min(abs(p.x) + step(0.5, abs(p.y)), abs(p.y + 0.12 * sign(seed - 0.5)) + step(0.42, abs(p.x)));
		m = (1.0 - smoothstep(0.03, 0.11, dia)) + (1.0 - smoothstep(0.02, 0.09, bar)) * 0.9;
		m += exp(-d * d * 6.0) * 0.25;
		hot = (1.0 - smoothstep(0.0, 0.06, dia)) * 0.6;
	} else if (shape == 8.0) {
		// shard: lit facet diamond
		vec2 q = abs(p);
		float dia = q.x * 1.7 + q.y;
		m = 1.0 - smoothstep(0.78, 0.9, dia);
		hot = (p.x > 0.0 ? 0.9 : 0.25) * m * (1.0 - smoothstep(0.0, 0.8, dia));
	} else if (shape == 9.0) {
		// crackle: a jagged bright filament along the stretch axis
		float zig = (vfx_grain(vec2(p.y * 0.35 + seed * 5.0, seed)) - 0.5) * 0.9;
		m = exp(-pow(abs(p.x - zig), 1.2) * 14.0) * (1.0 - smoothstep(0.7, 1.0, abs(p.y)));
		hot = exp(-pow(abs(p.x - zig), 1.0) * 40.0);
	} else {
		float r = 0.25 + 0.6 * vfx_ease_out(k);
		m = 1.0 - smoothstep(0.0, 0.12 * (1.0 - k) + 0.04, abs(d - r));
		hot = m * 0.4;
	}
	return m;
}

float vfx_shape_fade(float shape, float k, float seed) {
	if (shape == 5.0 || shape == 6.0 || shape == 8.0) return 1.0 - smoothstep(0.7, 1.0, k);
	if (shape == 2.0) return 1.0 - smoothstep(0.55, 1.0, k);
	if (shape == 9.0) return (1.0 - k) * (0.6 + 0.4 * step(0.5, fract(k * 7.0 + seed)));
	return 1.0 - smoothstep(0.25, 1.0, k);
}

varying vec4 v_col;
varying vec3 v_d;                        // x = life fraction, y = shape, z = seed
varying vec2 v_uv;
varying float v_speed;

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float life = max(cu.y, 1e-3);
	float age = vfx_time - cu.x;
	float k = age / life;
	float shape = floor(cu.w + 1e-4);
	float seed = fract(cu.w);
	if (k < 0.0 || k > 1.0 || cu.z <= 0.0) {
		VERTEX = vec3(0.0);                // degenerate quad: nothing is rasterised
	} else {
		vec3 vel = MODEL_MATRIX[0].xyz;
		vec3 acc = MODEL_MATRIX[1].xyz;
		vec3 prm = MODEL_MATRIX[2].xyz;
		vec3 org = MODEL_MATRIX[3].xyz;
		float drag = prm.x;
		float decay = exp(-drag * age);
		vec3 p = org + (drag > 1e-3 ? vel * (1.0 - decay) / drag : vel * age) + 0.5 * acc * age * age;
		p += vec3(sin(age * 7.0 + seed * 41.0), 0.0, cos(age * 6.0 + seed * 23.0)) * prm.y * min(1.0, age * 5.0);
		vec3 cur = vel * decay + acc * age;
		float grow = smoothstep(0.0, 0.12, k);
		float size = cu.z * size_mult * mix(1.0, prm.z, k) * mix(0.35, 1.0, grow);
		vec3 vp = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
		vec2 corner = VERTEX.xy;           // QuadMesh 1x1: -0.5 .. 0.5
		vec2 sv = (mat3(VIEW_MATRIX) * cur).xy;
		float sl = length(sv);
		vec2 off;
		// shapes 1 (spark) and 9 (crackle) stretch along their screen motion, the rest spin slowly
#ifdef VFX_SOFT
		float sk = shape - 10.0;
#else
		float sk = shape;
#endif
		if ((sk == 1.0 || sk == 9.0) && sl > 1e-3) {
			vec2 dir = sv / sl;
			vec2 nrm = vec2(-dir.y, dir.x);
			float len = size + sl * 0.045;
			off = dir * corner.y * len + nrm * corner.x * size * 0.4;
		} else {
			float spin = (sk == 4.0 || sk == 8.0 || sk == 7.0) ? 2.2 : 0.4;
			off = vfx_rot(corner, seed * 6.2831 + age * spin * (seed > 0.5 ? 1.0 : -1.0)) * size;
		}
		VERTEX = vp + vec3(off, 0.0);
		v_speed = sl;
	}
	v_col = COLOR;
	v_d = vec3(clamp(k, 0.0, 1.0), shape, seed);
	v_uv = UV;
}

void fragment() {
	vec2 p = v_uv * 2.0 - 1.0;
	float d = length(p);
	float k = v_d.x;
	float shape = v_d.y;
	float seed = v_d.z;
	float m = 0.0;            // mask
	float hot = 0.0;          // whitening of the core
#ifdef VFX_SOFT
	// 0 smoke  1 dust  2 goo  3 mist; 10+k = crisp shape k drawn as an alpha-blended colour body
	if (shape >= 10.0) {
		float hb;
		float mb = vfx_shape_mask(shape - 10.0, p, d, k, seed, hb) * vfx_shape_fade(shape - 10.0, k, seed);
#ifdef VFX_TOON
		float bb = vfx_toon(mb, 0.3 + 0.3 * k);
		ALBEDO = mix(v_col.rgb, mix(v_col.rgb, vec3(1.0), 0.35), vfx_toon(hb, 0.55) * bb);
		ALPHA = clamp(bb * v_col.a, 0.0, 1.0);
#else
		ALBEDO = mix(v_col.rgb, vec3(1.0), clamp(hb, 0.0, 1.0) * 0.25);
		ALPHA = clamp(mb * v_col.a, 0.0, 1.0);
#endif
	} else {
	float n = vfx_n(p * 0.35 + vec2(seed * 3.1, seed * 1.7 - k * 0.35));
	float edge = 1.0 - smoothstep(0.35 + 0.35 * n, 1.0, d);
	if (shape == 0.0) {
		m = edge * (0.55 + 0.45 * n) * (1.0 - smoothstep(0.35, 1.0, k)) * smoothstep(0.0, 0.15, k);
	} else if (shape == 1.0) {
		m = edge * (0.4 + 0.6 * n) * (1.0 - k) * smoothstep(0.0, 0.1, k);
	} else if (shape == 2.0) {
		float c = vfx_cells(p * 0.45 + seed);
		m = (1.0 - smoothstep(0.55 + 0.25 * c, 0.85 + 0.15 * c, d)) * (1.0 - smoothstep(0.6, 1.0, k));
		hot = smoothstep(0.55, 0.0, length(p - vec2(-0.3, 0.3))) * 0.6;
	} else {
		m = edge * 0.6 * (1.0 - smoothstep(0.25, 1.0, k)) * smoothstep(0.0, 0.25, k);
	}
#ifdef VFX_TOON
	// stylized puffs: a hard-edged 2-tone silhouette (lit top band) instead of a blurry gradient
	float sm = vfx_toon(m, 0.16 + 0.22 * k);
	float lit = vfx_toon(m * (0.7 + 0.6 * (0.5 - p.y * 0.5)), 0.42);
	ALBEDO = mix(v_col.rgb * 0.82, mix(v_col.rgb, vec3(1.0), 0.18), lit) + vec3(hot * 0.2);
	ALPHA = clamp(sm * v_col.a * 0.85, 0.0, 1.0);
#else
	ALBEDO = mix(v_col.rgb, vec3(1.0), hot * 0.35);
	ALPHA = clamp(m * v_col.a, 0.0, 1.0);
#endif
	}
#else
	float fade = vfx_shape_fade(shape, k, seed);
	m = vfx_shape_mask(shape, p, d, k, seed, hot);
#ifdef VFX_TOON
	if (shape != 0.0) {
		// flat element-coloured body that erodes (threshold rises as fade falls) + a small flat core band
		float body = vfx_toon(m, mix(0.24, 0.7, 1.0 - fade));
		float core = vfx_toon(hot, 0.45 + 0.35 * k) * body;
		vec3 col = mix(v_col.rgb, mix(v_col.rgb, vec3(1.0), 0.35), core);
		ALBEDO = vfx_keep_hue(col * v_col.a * 0.62) * body * (0.6 + 0.4 * fade);
	} else {
		vec3 col = mix(v_col.rgb, vec3(1.0), clamp(hot * (1.0 - k * 0.7), 0.0, 1.0) * 0.5);
		ALBEDO = col * v_col.a * 0.8 * clamp(m, 0.0, 1.0) * fade;
	}
#else
	vec3 col = mix(v_col.rgb, vec3(1.0), clamp(hot * (1.0 - k * 0.7), 0.0, 1.0));
	ALBEDO = col * v_col.a * clamp(m, 0.0, 1.5) * fade;
#endif
	ALPHA = 1.0;
#endif
}
