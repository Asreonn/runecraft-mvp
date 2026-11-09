// Ribbons: projectile trails, beams, lightning bolts, contagion arcs (scripts/vfx.gd builds the strips
// into one ImmediateMesh). UV.x runs tail (0) → head (1), UV.y across the strip; vertex colour = colour × alpha.
// `mode` gives each element its own motion language; the same strip geometry serves all of them.
//   0 plain energy  1 flame (licking tongues)  2 frost (crisp, sparkling)  3 electric (flicker)
//   4 toxic (bubbly edge)  5 water (rolling waves)  6 arcane (rune dashes)  7 blood (thick core)
//   8 dust (soft)  9 light beam (scrolling bands)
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
	} else if (mode == 9) {
		float band = 0.75 + 0.25 * sin(x * 40.0 - t * 30.0);
		m *= band;
		hot = pow(core, 3.0) * 1.5;
	}
#ifdef VFX_MIX
	// Saturated colour body for bright daylight ground: alpha blended, only a hint of whitening.
	ALBEDO = mix(COLOR.rgb, vec3(1.0), clamp(hot, 0.0, 1.0) * 0.3);
	ALPHA = clamp(COLOR.a * m, 0.0, 1.0);
#else
	vec3 col = mix(COLOR.rgb, vec3(1.0), clamp(hot, 0.0, 1.0) * 0.75);
	ALBEDO = col * hdr * COLOR.a * clamp(m, 0.0, 1.6);
	ALPHA = 1.0;
#endif
}
