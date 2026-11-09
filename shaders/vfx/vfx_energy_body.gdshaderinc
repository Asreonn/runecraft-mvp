// Energy meshes: projectile heads, explosion domes, shockwave bands, swirls, spikes, ice shells, shield bubbles.
// One material per element palette; per node only `progress` / `fade` change (instance uniforms, no duplicates).
//   mode 0 orb (fresnel rim + flowing core)   1 crystal (bright facets, sparkle)   2 dome (eroding blast shell)
//        3 band (rising wall, fades upward)   4 swirl (scrolling spiral)           5 shell (frozen crust)
//        6 shield (cellular bubble)           7 flame head (licking, stretched)
#ifdef VFX_MIX
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#else
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#endif
#include "res://shaders/vfx/vfx_common.gdshaderinc"
uniform int mode = 0;
uniform vec4 c_hot : source_color = vec4(1.0);
uniform vec4 c_core : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform vec4 c_mid : source_color = vec4(0.9, 0.3, 0.1, 1.0);
uniform float hdr = 2.0;
uniform float vfx_time = 0.0;
instance uniform float progress = 0.0;
instance uniform float fade = 1.0;

varying vec3 v_n;
varying vec3 v_v;

void vertex() {
	v_n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_v = normalize(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float fres = 1.0 - clamp(abs(dot(normalize(v_n), normalize(v_v))), 0.0, 1.0);
	float t = vfx_time;
	float m = 1.0;
	float h = 0.0;
	vec3 base = c_core.rgb;
	if (mode == 0) {
		float n = vfx_n(UV * vec2(2.0, 1.0) + vec2(t * 0.8, -t * 0.5));
		m = 0.35 + 0.65 * pow(fres, 1.5) + n * 0.35;
		h = (1.0 - fres) * 0.8;
		base = mix(c_core.rgb, c_mid.rgb, fres);
	} else if (mode == 1) {
		float facet = abs(dot(normalize(v_n), vec3(0.45, 0.75, 0.48)));
		float spark = smoothstep(0.86, 0.97, vfx_grain(UV * 3.0 + vec2(t * 0.2, 0.0)));
		m = 0.3 + 0.55 * pow(fres, 2.0) + facet * 0.35 + spark;
		h = facet * 0.5 + spark;
		base = mix(c_mid.rgb, c_core.rgb, facet);
	} else if (mode == 2) {
		float n = vfx_n(UV * vec2(2.0, 1.2) + vec2(0.0, -progress * 0.6));
		// Blast shell: a bright eroding rim (fresnel) with a faint body; it must never read as a solid bubble.
		float erode = smoothstep(progress * 1.1 - 0.12, progress * 1.1 + 0.05, n);
		float rim = pow(fres, 2.6);
		m = erode * (rim * 1.1 + 0.06 * (1.0 - progress)) * (0.6 + 0.4 * vfx_streak(UV * vec2(3.0, 1.0) + vec2(0.0, -t * 0.6)));
		h = rim * (1.0 - progress) * 0.7;
		base = mix(c_core.rgb, c_mid.rgb, progress);
	} else if (mode == 3) {
		float n = vfx_streak(vec2(UV.x * 3.0, UV.y * 0.5 - t * 0.9));
		m = (1.0 - UV.y) * (0.45 + 0.55 * n) * smoothstep(0.0, 0.08, UV.y + 0.02);
		h = (1.0 - UV.y) * (1.0 - progress) * 0.5;
	} else if (mode == 4) {
		float n = vfx_streak(vec2(UV.x * 1.5 - t * 1.2, UV.y * 0.4));
		float edge = 1.0 - abs(UV.y * 2.0 - 1.0);
		m = smoothstep(0.0, 0.5, edge) * (0.4 + 0.6 * n) * smoothstep(0.0, 0.12, UV.x) * (1.0 - smoothstep(0.8, 1.0, UV.x));
		h = pow(edge, 4.0) * 0.6;
	} else if (mode == 5) {
		float c = vfx_cells(UV * 1.5);
		m = 0.18 + 0.5 * pow(fres, 2.0) + smoothstep(0.8, 0.95, c) * 0.5;
		h = smoothstep(0.85, 0.97, c) * 0.6;
		base = mix(c_core.rgb, c_hot.rgb, fres * 0.5);
	} else if (mode == 6) {
		float c = vfx_cells(UV * vec2(4.0, 2.0));
		float hexl = smoothstep(0.78, 0.95, c);
		m = pow(fres, 2.5) * 0.9 + hexl * 0.25 * (0.6 + 0.4 * sin(t * 3.0));
		h = pow(fres, 6.0) * 0.5;
	} else {
		float n = vfx_streak(vec2(UV.x * 2.0 + t * 0.3, UV.y * 0.7 - t * 2.4));
		m = (0.45 + 0.55 * n) * (0.4 + 0.6 * pow(fres, 0.7));
		h = (1.0 - fres) * n * 0.9;
		base = mix(c_core.rgb, c_mid.rgb, fres);
	}
	vec3 col = mix(base, c_hot.rgb, clamp(h, 0.0, 1.0));
#ifdef VFX_MIX
	// Coloured solid-ish body (ice spikes, crystal shells): opacity from the same mask, no HDR.
	ALBEDO = col;
	ALPHA = clamp((0.55 + 0.45 * clamp(m, 0.0, 1.0)) * fade, 0.0, 1.0);
#else
	ALBEDO = col * hdr * clamp(m, 0.0, 2.0) * fade;
	ALPHA = 1.0;
#endif
}
