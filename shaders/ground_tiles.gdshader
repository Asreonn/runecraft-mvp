shader_type spatial;
// Ground tiles (user, 2026-11-08: "the grid stays in the logic, not in the picture"). The tiles keep their sRGB vertex
// colours; the old alternating light/dark checker is gone (terrain_view draws every *_b tile with its base mesh) and
// the ground instead gets a slow, world-space tone and hue drift plus a faint fine grain, so large lawns read as
// natural ground rather than a board. Side faces keep their colour.
render_mode diffuse_burley, specular_disabled;

uniform float drift_strength = 0.13;     // large-scale tone variation (+/-)
uniform float hue_strength = 0.07;       // warm/cool hue drift
uniform float saturation = 0.9;          // top faces: lively but not candy (user 2026-11-08: "daha canlı renkler")
uniform float value = 0.96;
uniform float grain_strength = 0.035;    // fine grain
uniform float roughness_value = 0.92;
uniform bool all_faces = false;          // props: mute every face, no ground drift

varying vec3 world_pos;
varying float up;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.03 + 7.1) * 0.3 + noise(p * 4.11 + 3.7) * 0.15; }

vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (all_faces) {
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(vec3(luma), base, saturation) * value;
	} else if (up > 0.5 && base.b > base.r && base.b > base.g) {
		// Water: deeper, calmer teal with slow moving light ripples instead of a flat candy blue.
		vec2 p = world_pos.xz;
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		vec3 deep = mix(vec3(luma), base, 0.88) * vec3(0.66, 0.84, 0.94);
		float r1 = noise(p * 1.3 + vec2(TIME * 0.35, TIME * 0.21));
		float r2 = noise(p * 2.7 - vec2(TIME * 0.27, -TIME * 0.4));
		float ripple = pow(1.0 - abs(r1 - r2), 6.0);
		float depth = fbm(p * 0.35) * 0.18;
		base = deep * (0.92 - depth) + vec3(0.55, 0.75, 0.8) * ripple * 0.22;
	} else if (up > 0.5) {
		vec2 p = world_pos.xz;
		float tone = fbm(p * 0.045) - 0.5;              // ~22-unit blotches (about 11 tiles)
		float hue = fbm(p * 0.02 + 19.0) - 0.5;         // even slower warm/cool drift
		float grain = noise(p * 3.1) - 0.5;
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(vec3(luma), base, saturation) * value;
		base *= 1.0 + tone * 2.0 * drift_strength + grain * 2.0 * grain_strength;
		base += vec3(hue, hue * 0.35, -hue) * hue_strength;
	}
	ALBEDO = to_linear(clamp(base, 0.0, 1.0));
	ROUGHNESS = roughness_value;
}
