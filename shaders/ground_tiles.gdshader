shader_type spatial;
// Ground tiles. The grid stays in the logic, not in the picture (no checker: terrain_view draws every *_b tile with
// its base mesh). User 2026-11-08: "zemin shader blur oluyor, su shader oyun stiline uygun değil, daha canlı" →
// top faces get CRISP voxel-scale texture (2-voxel cells: brightness jitter, sparse light blades / dark grains) over a
// very gentle world-space tone, instead of the soft fbm blotches that read as blur. Water is cartoon water: two flat
// azure that deepens toward mid-channel (from the river model's own colour bands), slow crossing swells and a
// faint crest (simple but moving), no realistic ripples or glints.
render_mode diffuse_burley, specular_disabled;

uniform float hue_strength = 0.035;      // subtle warm/cool sunlit meadow drift
uniform float saturation = 0.92;         // lively fantasy diorama, never neon
uniform float value = 0.98;
uniform float grain_strength = 0.024;    // clean crisp voxel jitter (less noisy)
uniform float roughness_value = 0.92;
uniform bool all_faces = false;          // props: saturation/value on every face, no ground texture
uniform bool perf_skip_noise = false;
// Baked static ground noise (scripts/world/ground_noise_bake.gd): one texel per 2-voxel cell.
uniform sampler2D ground_noise : filter_nearest, repeat_disable;
uniform vec2 noise_origin_cell = vec2(0.0);
uniform vec2 noise_size = vec2(0.0);
uniform bool noise_baked = false;
// Baked sun shadows (scripts/world/baked_shadows.gd): a top-down mask of every static caster flattened along the sun.
uniform sampler2D baked_shadow : filter_linear, repeat_disable;
uniform vec4 baked_rect = vec4(0.0, 0.0, 1.0, 1.0);    // x0, z0, width, depth of the mask in world units
uniform float baked_strength = 0.0;                    // 0 = real-time shadow map mode
uniform vec3 baked_tint = vec3(0.50, 0.55, 0.68);      // what the sun-occluded ground keeps (ambient, cool)   // perf_ablation only: upper bound of a baked ground-noise texture
uniform float tint = 0.0;                 // props: tree tint per batch (-1 cool, 0, +1 warm), set per material
uniform float sway = 0.0;                // props only: wind bend per unit of local height (trees small, plants larger)
// water: calm storybook cerulean-teal river (stays subordinate to road, enemies, towers & castle)
uniform vec3 water_deep = vec3(0.09, 0.34, 0.52);    // sRGB, converted once with the rest of base
uniform vec3 water_light = vec3(0.24, 0.56, 0.66);
uniform vec3 water_glint = vec3(0.82, 0.94, 0.97);
// Run v3 biome overrides (defaults preserve the exact meadow look for legacy & meadow maps)
uniform int water_mode = 0;                          // 0 = meadow blue, 1 = high-chroma blue water, 2 = molten lava
uniform float water_roughness = 0.32;
uniform float water_emissive = 0.0;                  // >0 for subtle molten lava self-glow
uniform vec3 side_tint = vec3(1.04, 1.01, 0.96);     // cliff / bank side lift tint
uniform vec3 highland_tint = vec3(1.0);             // raised plateau tops (world y > 0.5): a separate highland tone (10 Dec 2026)
// foam where the river runs under a bridge (G03, user 2026-11-09: "köprü çevresinde köpük"); world xz of bridge cells
uniform vec4 bridges[8];
uniform int bridge_count = 0;
// lawn tones (G05): three broad sunlit/shaded meadow bands stepped cleanly on the 2-voxel cell
uniform float band_scale = 0.026;
uniform float band_light = 0.06;         // sunlit warm-gold meadow band
uniform float band_dark = 0.05;          // cool lush emerald meadow band

const float CELL = 0.08;                 // two voxels (0.04 unit/voxel)

varying vec3 world_pos;
varying float up;
varying float v_tint;

// Fast ALU hash (Dave Hoskins): zero transcendental sin() calls per pixel.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.03 + 7.1) * 0.3 + noise(p * 4.11 + 3.7) * 0.15; }
float fbm2(vec2 p) { return noise(p) * 0.65 + noise(p * 2.03 + 7.1) * 0.35; }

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
	v_tint = tint;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 emission = vec3(0.0);
	float roughness = roughness_value;
	bool is_water = (water_mode == 0) ? (base.b > base.r && base.b > base.g)
		: (water_mode == 1 ? (base.b > base.r + 0.22 && base.b >= base.g - 0.02)
		: (base.r > 0.72 && base.r - base.b > 0.45));
	if (all_faces) {
		// Consolidated tree foliage variants (-1 = cool emerald, +1 = warm sunlit; bark untouched).
		if (abs(v_tint) > 0.5 && base.g > base.r && base.g > base.b) {
			base *= v_tint < 0.0 ? vec3(0.73, 0.85, 1.03) : vec3(1.42, 1.08, 0.96);
		}
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(vec3(luma), base, saturation) * value;
	} else if (up > 0.5 && is_water) {
		// simple moving water with depth (user 2026-11-09: "ortaya gittikçe derinleşiyor gibi, modelde vardı"):
		// the river voxels already step from a light bank band (luma ~0.70) through a mid band (~0.52) to a dark
		// centre (~0.43); that luma becomes depth, shallow turquoise at the banks to deep blue mid-channel. Two slow
		// crossing swells lighten it softly, a faint crest rides on top; no glints, no pixel noise.
		vec2 p = world_pos.xz;
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		float depth = 1.0 - smoothstep(0.45, 0.68, luma);
		vec3 water = mix(water_light, water_deep, depth);
		float swell = (sin(p.x * 1.1 + p.y * 0.7 + TIME * 1.1) + sin(-p.x * 0.6 + p.y * 1.3 + TIME * 0.8)) * 0.25 + 0.5;
		water = mix(water, water_light, smoothstep(0.48, 0.94, swell) * mix(0.26, 0.14, depth));
		water = mix(water, water_glint, smoothstep(0.92, 0.99, swell) * 0.15);
		// crisp voxel-stepped shore-foam shimmer along the shallow bank rim (disabled on volcanic lava: water_mode == 2)
		if (water_mode != 2 && depth < 0.22) {
			vec2 qbank = floor(p / CELL) * CELL;
			float shore = noise(qbank * 2.1 + vec2(TIME * 0.45, -TIME * 0.35));
			water = mix(water, water_glint, step(0.66, shore) * (1.0 - depth / 0.22) * 0.32);
		}
		if (water_mode != 2 && bridge_count > 0) {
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
		}
		base = water;
		roughness = water_roughness;
		if (water_emissive > 0.0) {
			emission = to_linear(clamp(water, 0.0, 1.0)) * water_emissive;
		}
	} else if (up > 0.5) {
		vec2 p = world_pos.xz;
		vec2 cell = floor(p / CELL);
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(vec3(luma), base, saturation) * value;
		bool green = base.g > base.r && base.g > base.b;
		// per-cell static noise: baked once per map (texelFetch) or computed here (headless / before the bake lands)
		vec2 ti = cell - noise_origin_cell;
		bool baked_cell = noise_baked && ti.x >= 0.0 && ti.y >= 0.0 && ti.x < noise_size.x && ti.y < noise_size.y;
		vec4 nz = baked_cell ? texelFetch(ground_noise, ivec2(ti), 0) : vec4(0.0);
		// crisp voxel texture
		base *= 1.0 + ((baked_cell ? nz.r : hash(cell)) - 0.5) * 2.0 * grain_strength;
		float s = baked_cell ? nz.g : hash(cell + 17.31);
		if (s > 0.978) base *= green ? vec3(1.08, 1.13, 0.94) : vec3(1.08, 1.05, 1.01);      // subtle sunlit blades
		else if (s < 0.018) base *= green ? vec3(0.90, 0.94, 0.88) : vec3(0.89, 0.87, 0.85); // gentle soil grain
		// three faint lawn bands + low-frequency regional meadow tone drift (2026-11-27 §4.2):
		// noise is read per 2-voxel cell (+ a little per-cell dither), so every border stays a crisp voxel step, never a blur.
		vec2 qpos = cell * CELL;
		float codes = floor(nz.b * 8.0 + 0.5);
		float band = perf_skip_noise ? 0.5 : (baked_cell ? (floor(codes / 3.0) == 2.0 ? 1.0 : (floor(codes / 3.0) == 0.0 ? 0.0 : 0.5))
			: fbm(qpos * band_scale + 3.7) + (hash(cell + 5.3) - 0.5) * 0.032);
		if (band > 0.56) base *= green ? vec3(1.0 + band_light * 1.25, 1.0 + band_light, 1.0 - band_light * 0.5) : vec3(1.0 + band_light * 0.7);
		else if (band < 0.44) base *= green ? vec3(1.0 - band_dark * 1.15, 1.0 - band_dark * 0.6, 1.0 - band_dark * 0.1) : vec3(1.0 - band_dark * 0.45);
		if (green && !perf_skip_noise) {
			float r_d;
			if (baked_cell) {
				float rc = codes - floor(codes / 3.0) * 3.0;
				r_d = rc == 2.0 ? 1.0 : (rc == 0.0 ? -1.0 : 0.0);
			} else {
				float reg = noise(qpos * 0.011 + vec2(41.3, 17.9)) * 0.65 + noise(qpos * 0.023 + vec2(9.1, 53.7)) * 0.35;
				r_d = (reg - 0.5) + (hash(cell + 29.1) - 0.5) * 0.04;
			}
			// gentle sunlit warm-sage highlands vs lush cool-emerald meadow valleys
			if (r_d > 0.10) base *= vec3(1.055, 1.028, 0.965);
			else if (r_d < -0.10) base *= vec3(0.945, 0.992, 1.035);
		}
		if (world_pos.y > 0.5) base *= highland_tint;   // plateau tops read as raised land, not lawn behind a wall
		float hue = perf_skip_noise ? 0.0 : (baked_cell ? nz.a - 0.5 : fbm2(p * 0.02 + 19.0) - 0.5);
		base += vec3(hue, hue * 0.35, -hue) * hue_strength * 0.5;
	} else {
		// side faces (cliffs, banks, path rims): warm sunlit height lift so shaded cliff walls stay warm limestone
		vec2 cell = floor(vec2(world_pos.x + world_pos.z, world_pos.y) / CELL);
		base *= 1.0 + (hash(cell) - 0.5) * 2.0 * grain_strength * 0.65;
		float h_lift = mix(0.98, 1.13, clamp((world_pos.y + 0.1) / 1.15, 0.0, 1.0));
		base *= h_lift * side_tint;
	}
	if (!all_faces && baked_strength > 0.0) {
		vec2 uv = (world_pos.xz - baked_rect.xy) / baked_rect.zw;
		vec2 tx = 1.0 / vec2(textureSize(baked_shadow, 0));
		float m = (texture(baked_shadow, uv + vec2(-0.7, -0.7) * tx).r + texture(baked_shadow, uv + vec2(0.7, -0.7) * tx).r
			+ texture(baked_shadow, uv + vec2(-0.7, 0.7) * tx).r + texture(baked_shadow, uv + vec2(0.7, 0.7) * tx).r) * 0.25;
		base *= mix(vec3(1.0), baked_tint, clamp(m, 0.0, 1.0) * baked_strength);
	}
	ALBEDO = to_linear(clamp(base, 0.0, 1.0));
	EMISSION = emission;
	ROUGHNESS = roughness;
}
