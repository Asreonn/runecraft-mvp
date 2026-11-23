// Tower body models (VN3-6a, 2026-11-19): vertex-coloured voxel GLB + the game's light-stone tint (the same lerp
// scripts/tower.gd _lighten applies to the standard tower) + the reserved GLOW marker colour (#FF00FF in
// production/units/pipeline/tower_bodies_v2.py) painted in the socketed rune's colour and made emissive.
// One shared shader; per tower only the instance uniforms change (no material duplicates).
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 light_stone : source_color = vec3(0.93, 0.92, 0.95);
uniform float lighten : hint_range(0.0, 1.0) = 0.42;
instance uniform vec4 rune_color : source_color = vec4(1.0, 0.85, 0.55, 1.0);
instance uniform float glow = 1.0;          // grows with the body's grade; pulses on attack
instance uniform float pulse = 0.0;         // 0..1, set briefly when the tower fires

varying float is_glow;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec3 c = COLOR.rgb;
	// the exporter bakes per-face shading into vertex colours: detect the magenta hue, not its exact value
	is_glow = (c.r > 0.35 && c.b > 0.35 && c.g < 0.12 * max(c.r, c.b) && abs(c.r - c.b) < 0.12) ? 1.0 : 0.0;
}

void fragment() {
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
}
