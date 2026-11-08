shader_type spatial;
// Ground tiles. The grid stays in the logic, not in the picture (no checker: terrain_view draws every *_b tile with
// its base mesh). User 2026-11-08: "zemin shader blur oluyor, su shader oyun stiline uygun değil, daha canlı" →
// top faces get CRISP voxel-scale texture (2-voxel cells: brightness jitter, sparse light blades / dark grains) over a
// very gentle world-space tone, instead of the soft fbm blotches that read as blur. Water is cartoon water: two flat
// azure tones in voxel steps, drifting light streaks and twinkling glints, no realistic ripples.
render_mode diffuse_burley, specular_disabled;

uniform float drift_strength = 0.05;     // large-scale tone variation (+/-), kept faint
uniform float hue_strength = 0.04;       // warm/cool hue drift
uniform float saturation = 0.9;          // top faces: lively but not candy
uniform float value = 0.96;
uniform float grain_strength = 0.035;     // crisp voxel jitter (+/-)
uniform float roughness_value = 0.92;
uniform bool all_faces = false;          // props: saturation/value on every face, no ground texture
uniform vec3 water_deep = vec3(0.16, 0.58, 0.88);    // sRGB, converted once with the rest of base
uniform vec3 water_light = vec3(0.36, 0.86, 0.96);
uniform vec3 water_glint = vec3(0.86, 0.98, 1.0);

const float CELL = 0.08;                 // two voxels (0.04 unit/voxel)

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
	float roughness = roughness_value;
	if (all_faces) {
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(vec3(luma), base, saturation) * value;
	} else if (up > 0.5 && base.b > base.r && base.b > base.g) {
		// cartoon water, everything snapped to the voxel cell so it stays as crisp as the world around it
		vec2 p = world_pos.xz;
		vec2 cell = floor(p / CELL);
		vec2 q = cell * CELL;
		float body = noise(q * 0.55 + vec2(TIME * 0.12, TIME * 0.07));
		float band = floor(body * 3.0) / 2.0;                         // three flat tones, no gradient mush
		vec3 water = mix(water_deep, water_light, clamp(band, 0.0, 1.0) * 0.55);
		// drifting light streaks along the flow, two voxels thick
		float streak = noise(vec2(q.x * 0.9 + q.y * 0.9 + TIME * 0.45, (q.x - q.y) * 3.2));
		water = mix(water, water_light, step(0.80, streak) * 0.8);
		// twinkling glints: a few cells light up for a moment
		float g = hash(cell + floor(TIME * 1.6 + hash(cell) * 7.0));
		water = mix(water, water_glint, step(0.987, g));
		// keep the tile's own darker voxels (banks, depth steps) as a soft shade
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = water * mix(0.82, 1.0, smoothstep(0.15, 0.45, luma));
		roughness = 0.35;
	} else if (up > 0.5) {
		vec2 p = world_pos.xz;
		vec2 cell = floor(p / CELL);
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(vec3(luma), base, saturation) * value;
		bool green = base.g > base.r && base.g > base.b;
		// crisp voxel texture
		base *= 1.0 + (hash(cell) - 0.5) * 2.0 * grain_strength;
		float s = hash(cell + 17.31);
		if (s > 0.97) base *= green ? vec3(1.10, 1.17, 0.92) : vec3(1.12, 1.08, 1.02);    // light blades / grains
		else if (s < 0.025) base *= green ? vec3(0.86, 0.92, 0.84) : vec3(0.84, 0.82, 0.80); // dark specks / pebbles
		// faint large tone so lawns are not perfectly uniform (was the blurry look when strong)
		float tone = fbm(p * 0.045) - 0.5;
		float hue = fbm(p * 0.02 + 19.0) - 0.5;
		base *= 1.0 + tone * 2.0 * drift_strength;
		base += vec3(hue, hue * 0.35, -hue) * hue_strength;
	} else {
		// side faces (cliffs, banks, path rims): the same crisp jitter, no tone drift
		vec2 cell = floor(vec2(world_pos.x + world_pos.z, world_pos.y) / CELL);
		base *= 1.0 + (hash(cell) - 0.5) * 2.0 * grain_strength * 0.7;
	}
	ALBEDO = to_linear(clamp(base, 0.0, 1.0));
	ROUGHNESS = roughness;
}
