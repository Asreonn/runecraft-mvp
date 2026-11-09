// Flat ground decals drawn from one MultiMesh (PlaneMesh 1x1, instance transform = position, yaw, diameter).
//   INSTANCE_CUSTOM  x = birth time, y = life, z = shape id, w = seed (0..1) + 2 * param (param 0..1)
//   COLOR            rgb colour, a = intensity (additive) / opacity (soft)
// Shapes (additive): 0 shockwave ring  1 flash disc  2 glowing cracks  3 frost star  4 splash  5 ripples
//                    6 rune circle  7 telegraph (progress = life)  8 soft wave  9 dashed ring  10 hexagram
// Shapes (soft):     0 scorch  1 dust ring  2 wet splat  3 shadow
#ifdef VFX_SOFT
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#else
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#endif
#include "res://shaders/vfx/vfx_common.gdshaderinc"

uniform float vfx_time = 0.0;
// Additive ground shapes, shared with the alpha "body" variants of the soft batch (soft shapes 10+k).
float vfx_ground_mask(float shape, vec2 p, float d, float k, float seed, float ang, float au, out float hot) {
	float m = 0.0;
	hot = 0.0;
	if (shape == 0.0) {
		float r = 0.12 + 0.88 * vfx_ease_out(k);
		float w = 0.16 * (1.0 - k) + 0.035;
		float n = vfx_streak(vec2(au * 4.0 + seed, k * 0.4));
		float ring = 1.0 - smoothstep(0.0, w, abs(d - r));
		m = ring * (0.55 + 0.45 * n) * pow(1.0 - k, 1.3) + (1.0 - smoothstep(0.0, r, d)) * 0.12 * (1.0 - k);
		hot = ring * (1.0 - smoothstep(0.0, 0.35, k));
	} else if (shape == 1.0) {
		m = exp(-d * d * 3.5) * pow(1.0 - k, 2.0);
		hot = exp(-d * d * 14.0) * (1.0 - k);
	} else if (shape == 2.0) {
		float grow = smoothstep(0.0, 0.18, k);
		float n = vfx_streak(vec2(d * 0.6 + seed, au * 2.0));
		float lines = pow(abs(sin((au * 7.0 + n * 0.9 + seed) * 3.14159)), 60.0);
		float branch = pow(abs(sin((au * 13.0 + n * 1.6 - seed) * 3.14159)), 90.0) * step(0.45, d);
		m = (lines + branch * 0.7) * (1.0 - smoothstep(grow * 0.95, grow, d)) * (1.0 - smoothstep(0.35, 1.0, k));
		m += exp(-d * d * 10.0) * 0.5 * (1.0 - smoothstep(0.0, 0.4, k));
		hot = lines * (1.0 - k);
	} else if (shape == 3.0) {
		float grow = vfx_ease_out(min(1.0, k * 2.5));
		float arm = abs(fract(au * 6.0) - 0.5);
		float star = 1.0 - smoothstep(0.0, 0.05 + 0.12 * (1.0 - d), arm * d * 2.2);
		float facets = smoothstep(0.55, 0.9, vfx_cells(p * 0.6 + seed));
		m = (star * 0.9 + facets * 0.35) * (1.0 - smoothstep(grow * 0.9, grow, d)) * (1.0 - smoothstep(0.55, 1.0, k));
		hot = star * (1.0 - k);
	} else if (shape == 4.0) {
		float n = vfx_n(vec2(au * 2.0 + seed, seed));
		float r = (0.45 + 0.4 * n) * vfx_ease_out(min(1.0, k * 4.0));
		float blob = 1.0 - smoothstep(r * 0.85, r, d);
		float drops = smoothstep(0.8, 0.9, vfx_cells(p * 0.55 + seed * 2.0)) * smoothstep(0.35, 0.8, vfx_n(p * 0.7 + seed)) * step(r, d) * (1.0 - smoothstep(0.85, 1.0, d));
		m = (blob * (0.35 + 0.4 * smoothstep(r * 0.5, r, d)) + drops * 0.8) * (1.0 - smoothstep(0.45, 1.0, k));
		hot = blob * smoothstep(r * 0.7, r, d) * (1.0 - k);
	} else if (shape == 5.0) {
		for (int i = 0; i < 3; i++) {
			float kk = clamp(k * 1.4 - float(i) * 0.2, 0.0, 1.0);
			float r = 0.15 + 0.85 * vfx_ease_out(kk);
			m += (1.0 - smoothstep(0.0, 0.06, abs(d - r))) * (1.0 - kk) * step(0.001, kk);
		}
		hot = m * 0.3;
	} else if (shape == 6.0) {
		float spin = vfx_time * 0.6 + seed * 6.0;
		float a2 = fract(au + spin * 0.1);
		float outer = 1.0 - smoothstep(0.0, 0.04, abs(d - 0.86));
		float inner = 1.0 - smoothstep(0.0, 0.03, abs(d - 0.62));
		float ticks = step(0.5, fract(a2 * 16.0)) * (1.0 - smoothstep(0.0, 0.06, abs(d - 0.74)));
		float glyphs = (1.0 - smoothstep(0.0, 0.035, abs(abs(fract(a2 * 3.0) - 0.5) * 2.0 * 0.6 - (d - 0.05)))) * step(d, 0.62);
		m = (outer + inner * 0.8 + ticks * 0.7 + glyphs * 0.6) * vfx_envelope(k, 0.15, 0.35);
		hot = outer * 0.5;
	} else if (shape == 7.0) {
		float pulse = 0.75 + 0.25 * sin(vfx_time * 14.0);
		float rim = 1.0 - smoothstep(0.0, 0.05, abs(d - 0.95));
		float fill = (1.0 - smoothstep(k * 0.98, k, d)) * 0.35;
		m = (rim * pulse + fill + 0.1) * smoothstep(0.0, 0.1, k);
		hot = rim * k;
	} else if (shape == 8.0) {
		float r = 0.1 + 0.9 * vfx_ease_out(k);
		m = (1.0 - smoothstep(0.0, 0.35, abs(d - r))) * (1.0 - k) * 0.7;
		hot = (1.0 - smoothstep(0.0, 0.08, abs(d - r))) * (1.0 - k) * 0.6;
	} else if (shape == 9.0) {
		float dash = step(0.45, fract(au * 24.0 - vfx_time * 0.8));
		m = dash * (1.0 - smoothstep(0.0, 0.045, abs(d - 0.92))) * vfx_envelope(k, 0.2, 0.3);
	} else {
		float rot = vfx_time * 0.4 + seed * 6.0;
		vec2 q = vfx_rot(p, rot);
		float tri1 = max(abs(q.x) * 0.866 + q.y * 0.5, -q.y) - 0.5;
		float tri2 = max(abs(q.x) * 0.866 - q.y * 0.5, q.y) - 0.5;
		float lines = (1.0 - smoothstep(0.0, 0.03, abs(tri1))) + (1.0 - smoothstep(0.0, 0.03, abs(tri2)));
		float circle = 1.0 - smoothstep(0.0, 0.03, abs(d - 0.9));
		m = (lines + circle) * vfx_envelope(k, 0.12, 0.35);
		hot = lines * 0.4;
	}
	return m;
}

varying vec4 v_col;
varying vec4 v_d;   // x = life fraction, y = shape, z = seed, w = param

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float k = (vfx_time - cu.x) / max(cu.y, 1e-3);
	if (k < 0.0 || k > 1.0) VERTEX = vec3(0.0);
	v_col = COLOR;
	float w = cu.w;
	v_d = vec4(clamp(k, 0.0, 1.0), floor(cu.z + 1e-4), fract(w), floor(w * 0.5 + 1e-4) / 64.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (d > 1.0) discard;
	float k = v_d.x;
	float shape = v_d.y;
	float seed = v_d.z;
	float ang = atan(p.y, p.x);
	float au = ang / 6.2831 + 0.5;
	float m = 0.0;
	float hot = 0.0;
#ifdef VFX_SOFT
	if (shape >= 10.0) {
		float hb;
		m = vfx_ground_mask(shape - 10.0, p, d, k, seed, ang, au, hb);
	} else if (shape == 0.0) {
		float n = vfx_n(p * 0.4 + seed);
		m = (1.0 - smoothstep(0.35 + 0.4 * n, 0.95, d)) * (0.55 + 0.45 * n) * (1.0 - smoothstep(0.55, 1.0, k)) * smoothstep(0.0, 0.05, k);
	} else if (shape == 1.0) {
		float r = 0.2 + 0.75 * vfx_ease_out(k);
		float n = vfx_n(vec2(au * 3.0 + seed, d * 0.5 - k * 0.3));
		m = (1.0 - smoothstep(0.0, 0.18 + 0.12 * n, abs(d - r))) * (0.5 + 0.5 * n) * (1.0 - k);
	} else if (shape == 2.0) {
		float n = vfx_n(p * 0.5 + seed);
		m = (1.0 - smoothstep(0.4 + 0.35 * n, 0.8 + 0.2 * n, d)) * (1.0 - smoothstep(0.4, 1.0, k)) * 0.8;
	} else {
		m = (1.0 - smoothstep(0.2, 1.0, d)) * 0.8 * vfx_envelope(k, 0.15, 0.2);
	}
	ALBEDO = v_col.rgb;
	ALPHA = clamp(m * v_col.a, 0.0, 1.0);
#else
	m = vfx_ground_mask(shape, p, d, k, seed, ang, au, hot);
	vec3 col = mix(v_col.rgb, vec3(1.0), clamp(hot, 0.0, 1.0) * 0.6);
	ALBEDO = col * v_col.a * clamp(m, 0.0, 1.5);
	ALPHA = 1.0;
#endif
}
