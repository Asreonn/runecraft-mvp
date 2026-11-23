shader_type spatial;
// Ground tiles. The grid stays in the logic, not in the picture (no checker: terrain_view draws every *_b tile with
// its base mesh). User 2026-11-08: "zemin shader blur oluyor, su shader oyun stiline uygun değil, daha canlı" →
// top faces get CRISP voxel-scale texture (2-voxel cells: brightness jitter, sparse light blades / dark grains) over a
// very gentle world-space tone, instead of the soft fbm blotches that read as blur. Water is cartoon water: two flat
// azure that deepens toward mid-channel (from the river model's own colour bands), slow crossing swells and a
// faint crest (simple but moving), no realistic ripples or glints.
render_mode diffuse_burley, specular_disabled;

uniform float hue_strength = 0.04;       // warm/cool hue drift
uniform float saturation = 0.9;          // top faces: lively but not candy
uniform float value = 0.96;
uniform float grain_strength = 0.035;     // crisp voxel jitter (+/-)
uniform float roughness_value = 0.92;
uniform bool all_faces = false;          // props: saturation/value on every face, no ground texture
uniform float sway = 0.0;                // props only: wind bend per unit of local height (trees small, plants larger)
// water (user 2026-11-09: "daha canlı, sakin bir renk"): clean saturated azure, less bright cyan at the banks,
// softer swell highlights
uniform vec3 water_deep = vec3(0.07, 0.38, 0.70);    // sRGB, converted once with the rest of base
uniform vec3 water_light = vec3(0.24, 0.70, 0.84);
uniform vec3 water_glint = vec3(0.80, 0.95, 1.0);
// foam where the river runs under a bridge (G03, user 2026-11-09: "köprü çevresinde köpük"); world xz of bridge cells
uniform vec4 bridges[8];
uniform int bridge_count = 0;
// lawn tones (G05, user 2026-11-09: "çimen rengini büyük alanlarda çok hafif 2–3 tona ayır; her hücre farklı
// olmasın"): three faint world-space bands many tiles wide, their borders stepped on the 2-voxel cell
uniform float band_scale = 0.022;        // ~1 band per 20 tiles
uniform float band_light = 0.05;         // lighter, warmer band
uniform float band_dark = 0.06;          // darker, cooler band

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
	if (sway > 0.0) {
		// gentle wind: the bend grows with height above the prop's base, each instance on its own phase
		vec2 at = MODEL_MATRIX[3].xz;
		float h = max(VERTEX.y, 0.0);
		float t = TIME * 1.3 + at.x * 0.37 + at.y * 0.23;
		VERTEX.x += (sin(t) * 0.7 + sin(t * 2.3 + 1.7) * 0.3) * sway * h;
		VERTEX.z += sin(t * 0.8 + 0.9) * 0.4 * sway * h;
	}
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
		// simple moving water with depth (user 2026-11-09: "ortaya gittikçe derinleşiyor gibi, modelde vardı"):
		// the river voxels already step from a light bank band (luma ~0.70) through a mid band (~0.52) to a dark
		// centre (~0.43); that luma becomes depth, shallow turquoise at the banks to deep blue mid-channel. Two slow
		// crossing swells lighten it softly, a faint crest rides on top; no glints, no pixel noise.
		vec2 p = world_pos.xz;
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		float depth = 1.0 - smoothstep(0.45, 0.68, luma);
		vec3 water = mix(water_light, water_deep, depth);
		float swell = (sin(p.x * 1.1 + p.y * 0.7 + TIME * 1.1) + sin(-p.x * 0.6 + p.y * 1.3 + TIME * 0.8)) * 0.25 + 0.5;
		water = mix(water, water_light, smoothstep(0.5, 0.95, swell) * mix(0.24, 0.12, depth));
		water = mix(water, water_glint, smoothstep(0.93, 0.99, swell) * 0.12);
		float near = 0.0;
		for (int i = 0; i < bridge_count; i++) {
			near = max(near, 1.0 - smoothstep(1.0, 2.6, length(p - bridges[i].xy)));
		}
		if (near > 0.0) {
			// voxel-sized foam flecks drifting off the piers, densest right at the bridge
			vec2 q = floor(p / CELL) * CELL;
			float f = noise(q * 2.4 + vec2(TIME * 0.9, TIME * 0.55)) * 0.6 + noise(q * 5.1 - vec2(TIME * 0.7, 0.0)) * 0.4;
			water = mix(water, water_glint, step(1.0 - near * 0.62, f) * 0.75);
		}
		base = water;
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
		// three faint lawn bands; the noise is read per 2-voxel cell (+ a little per-cell dither), so a border is a
		// crisp voxel step, never a blur
		float band = fbm((cell * CELL) * band_scale + 3.7) + (hash(cell + 5.3) - 0.5) * 0.035;
		if (band > 0.58) base *= green ? vec3(1.0 + band_light * 1.3, 1.0 + band_light, 1.0 - band_light * 0.6) : vec3(1.0 + band_light);
		else if (band < 0.42) base *= green ? vec3(1.0 - band_dark * 1.2, 1.0 - band_dark * 0.7, 1.0 - band_dark * 0.1) : vec3(1.0 - band_dark * 0.6);
		float hue = fbm(p * 0.02 + 19.0) - 0.5;
		base += vec3(hue, hue * 0.35, -hue) * hue_strength * 0.5;
	} else {
		// side faces (cliffs, banks, path rims): the same crisp jitter, no tone drift
		vec2 cell = floor(vec2(world_pos.x + world_pos.z, world_pos.y) / CELL);
		base *= 1.0 + (hash(cell) - 0.5) * 2.0 * grain_strength * 0.7;
	}
	ALBEDO = to_linear(clamp(base, 0.0, 1.0));
	ROUGHNESS = roughness;
}
