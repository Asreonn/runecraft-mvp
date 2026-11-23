// Ribbons: projectile trails, beams, lightning bolts, contagion arcs (scripts/vfx.gd builds the strips
// into one ImmediateMesh). UV.x runs tail (0) → head (1), UV.y across the strip; vertex colour = colour × alpha.
// `mode` gives each element its own motion language; the same strip geometry serves all of them.
//   0 plain energy  1 flame (licking tongues)  2 frost (crisp, sparkling)  3 electric (flicker)
//   4 toxic (bubbly edge)  5 water (rolling waves)  6 arcane (rune dashes)  7 blood (thick core)
//   8 dust (soft)  9 light beam (scrolling bands)  10 packets (contagion hops)
#ifdef VFX_MIX
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#else
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#endif
#include "res://shaders/vfx/vfx_common.gdshaderinc"
uniform int mode = 0;
uniform float hdr = 1.6;
uniform float vfx_time = 0.0;

void fragment() {
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float core = 1.0 - abs(y);
	float m = smoothstep(0.0, 0.55, core);
	float hot = pow(core, 5.0);
	float t = vfx_time;
	if (mode == 1) {
		float n = vfx_streak(vec2(x * 0.6 - t * 1.6, y * 0.22));
		m *= smoothstep(0.2, 0.55, n + core * 0.5 - (1.0 - x) * 0.25);
		hot *= 1.3;
	} else if (mode == 2) {
		float s = vfx_grain(vec2(x * 2.0 - t * 0.3, y * 0.3));
		m = smoothstep(0.0, 0.25, core) * 0.8 + smoothstep(0.82, 0.95, s) * core * 2.0;
	} else if (mode == 3) {
		m *= 0.65 + 0.35 * step(0.5, fract(t * 23.0 + x * 3.0));
		hot = pow(core, 3.0) * 1.4;
	} else if (mode == 4) {
		float c = vfx_cells(vec2(x * 0.8 - t * 0.5, y * 0.25));
		m *= smoothstep(0.25, 0.6, c + core * 0.6);
	} else if (mode == 5) {
		float w = sin(x * 18.0 - t * 14.0) * 0.18;
		m = smoothstep(0.0, 0.5, 1.0 - abs(y + w)) * (0.8 + 0.2 * sin(x * 30.0 - t * 20.0));
		hot = pow(max(0.0, 1.0 - abs(y + w)), 6.0);
	} else if (mode == 6) {
		float dash = smoothstep(0.35, 0.5, fract(x * 6.0 - t * 4.0)) * (1.0 - smoothstep(0.75, 0.9, fract(x * 6.0 - t * 4.0)));
		m = m * 0.55 + dash * smoothstep(0.3, 0.8, core) * 0.9;
	} else if (mode == 7) {
		m = smoothstep(0.0, 0.35, core);
		hot = pow(core, 8.0) * 0.6;
	} else if (mode == 8) {
		m *= 0.55 * (0.6 + 0.4 * vfx_n(vec2(x - t * 0.4, y * 0.3)));
		hot = 0.0;
	} else if (mode == 10) {
		// packets: separated blobs travelling tail -> head (contagion / status hops), no continuous hose
		// critic r20: tapered teardrops (thin tail, round head toward the target), not rounded blocks
		float ph = fract(x * 4.5 - t * 6.5);
		float pp = ph / 0.55;                                       // 0 tail .. 1 head of one packet
		float w = pp < 0.72 ? pp / 0.72 : sqrt(max(0.0, 1.0 - pow((pp - 0.72) / 0.28, 2.0)));
		m = step(abs(y), w * 0.92) * step(pp, 1.0) * 1.3;
		hot = step(abs(y), w * 0.3) * step(0.45, pp) * step(pp, 0.95);
	} else if (mode == 9) {
		// beam (after BinbunVFX beam_outer / beam_core, user-supplied pack): noise twisted along the beam and
		// scrolled toward the target, cut hard; a travelling pulse; a thin flat core line.
		vec2 bu = vec2(x * 5.0 - t * 3.5 + y * 0.35, y * 0.45 + x * 1.2);
		float n = vfx_n(bu * 0.6);
		float pulse = 0.82 + 0.18 * sin(x * 34.0 - t * 32.0);
		m = smoothstep(0.42, 0.58, (n * 0.9 + 0.35) * core * 1.5 * pulse) * smoothstep(0.0, 0.03, x);
		hot = smoothstep(0.72, 0.8, core) * 1.2;
	}
#ifdef VFX_TOON
	// toon ribbon: crisp flat body (element colour) + a thin flat core line, no soft halo
	float rb = vfx_toon(m, 0.3);
	hot = vfx_toon(hot, 0.45) * 0.55;
	m = rb * (0.8 + 0.2 * clamp(m, 0.0, 1.0));
#endif
#ifdef VFX_MIX
	// Saturated colour body for bright daylight ground: alpha blended, only a hint of whitening.
	ALBEDO = COLOR.rgb * (0.85 + clamp(hot, 0.0, 1.0) * 0.15);
	ALPHA = clamp(COLOR.a * m, 0.0, 1.0);
#else
	vec3 col = COLOR.rgb * (0.85 + clamp(hot, 0.0, 1.0) * 0.15);
	ALBEDO = vfx_keep_hue(col * hdr * COLOR.a) * clamp(m, 0.0, 1.6);
	ALPHA = 1.0;
#endif
}
