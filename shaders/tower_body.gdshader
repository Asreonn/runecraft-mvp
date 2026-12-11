// Tower body models (VN3-6a, 2026-11-19): vertex-coloured voxel GLB + the game's light-stone tint (the same lerp
// scripts/tower.gd _lighten applies to the standard tower) + the reserved GLOW marker colour (#FF00FF in
// production/units/pipeline/tower_bodies_v2.py) painted in the socketed rune's colour and made emissive.
// One shared shader; per tower only the instance uniforms change (no material duplicates).
// Build (Claude 2026-11-26; 6³ macro blocks 2026-11-27): while build_t is small each block of the model is discarded
// until its falling block lands (shaders/vfx/voxel_build.gdshaderinc, scripts/vfx/voxel_build.gd), then warms for a
// moment; rune (GLOW) blocks land last.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/vfx/voxel_build.gdshaderinc"

uniform vec3 light_stone : source_color = vec3(0.93, 0.92, 0.95);
uniform float lighten : hint_range(0.0, 1.0) = 0.42;
instance uniform vec4 rune_color : source_color = vec4(1.0, 0.85, 0.55, 1.0);
instance uniform float glow = 1.0;          // grows with the body's grade; pulses on attack
instance uniform float pulse = 0.0;         // 0..1, set briefly when the tower fires
instance uniform float build_t = 1000000.0; // s since the build started; huge = built
instance uniform float build_layers = 50.0; // model height in voxels
instance uniform float build_y0 = 0.0;      // this mesh's rest height in the model, in voxels

varying float is_glow;
varying vec3 v_local;
varying vec3 v_lnrm;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec3 c = COLOR.rgb;
	// the exporter bakes per-face shading into vertex colours: detect the magenta hue, not its exact value
	is_glow = (c.r > 0.35 && c.b > 0.35 && c.g < 0.12 * max(c.r, c.b) && abs(c.r - c.b) < 0.12) ? 1.0 : 0.0;
	v_local = VERTEX;
	v_lnrm = NORMAL;
}

void fragment() {
	float flash = 0.0;
	if (build_t < 100000.0) {
		vec3 cell = vb_brick(v_local, v_lnrm);                 // the brick behind this face
		float land = is_glow > 0.5 ? vb_land_rune(cell) : vb_land(cell, (cell.y + 0.5) * VB_UNIT + build_y0, build_layers);
		if (build_t < land) {
			discard;
		}
		flash = 1.0 - clamp((build_t - land) / 0.18, 0.0, 1.0);
	}
	vec3 src = COLOR.rgb;                                   // sRGB vertex colour
	vec3 tinted = mix(src, light_stone, lighten);           // same as tower.gd _lighten (sRGB lerp)
	vec3 base = to_linear(tinted);
	vec3 rc = rune_color.rgb;
	if (is_glow > 0.5) {
		base = mix(rc, vec3(1.0), 0.25);
		EMISSION = rc * (0.9 + 1.6 * glow) * (1.0 + 1.5 * pulse);
	}
	ALBEDO = base;
	ROUGHNESS = 0.9;
	EMISSION += base * 0.45 * flash * flash;            // short warm settle, no white flash (contract §3)
}
