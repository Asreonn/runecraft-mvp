shader_type spatial;
// Ground tiles. TerrainView hashes local grass variants and rotations to avoid a checkerboard.
// User 2026-11-08: "zemin shader blur oluyor, su shader oyun stiline uygun değil, daha canlı" →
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
uniform int water_mode = 0;                          // 0 = meadow blue, 1 = high-chroma blue water, 2 = molten lava, 3 = icy (drifting floes)
uniform sampler2D flow_map : filter_nearest, repeat_disable;
varying float flow_rate;
varying float flow_index;                            // cell's index along the river route (flow_map G)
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
// Biome atmosphere (scripts/world/biome_atmos.gd, asrin 2026-12-18: water/lava shaders, light, weather):
// rc_cloud = (shadow strength, drift speed, cloud scale, unused); wind direction comes from rc_wind (decor_wind).
// rc_fx_detail = 0 on the low preset: no cloud shadows, glints, lava crust detail or lava light.
global uniform vec4 rc_cloud;
global uniform float rc_fx_detail;
uniform vec3 cloud_tint = vec3(0.80, 0.84, 0.95);   // what a cloud shadow leaves of the sunlit colour
uniform vec3 crust_color = vec3(0.20, 0.10, 0.09);  // lava: cooled basalt plates; ice: floe colour (set per biome)
uniform float crust_amount = 0.0;                   // 0 = no plates (water), ~0.45 lava, ~0.3 icy floes
uniform float lava_light = 0.0;                     // >0: ground and banks next to lava glow warm (volcanic)
uniform vec3 lava_light_color = vec3(1.0, 0.45, 0.12);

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
// Noise that repeats every `per` units along x: river tiles span exactly one flow cycle each (terrain_view
// _flow_image), so flow-space patterns built from it meet seamlessly at every tile border.
float pnoise(vec2 p, float per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, per);
	float x1 = mod(i.x + 1.0, per);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), u.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), u.x), u.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.03 + 7.1) * 0.3 + noise(p * 4.11 + 3.7) * 0.15; }
float fbm2(vec2 p) { return noise(p) * 0.65 + noise(p * 2.03 + 7.1) * 0.35; }

vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

#include "res://shaders/decor_wind.gdshaderinc"

// Drifting cloud shadow, read per 2-voxel cell so the edge stays a voxel step. 1 = sunlit, 0 = full shadow.
float cloud_shade(vec2 p) {
	if (rc_cloud.x <= 0.0 || rc_fx_detail < 0.5) return 1.0;
	vec2 q = floor(p / CELL) * CELL;
	vec2 drift = rc_wind.xy * TIME * rc_cloud.y;
	float n = fbm2((q - drift) * rc_cloud.z) * 0.8 + noise((q - drift * 1.3) * rc_cloud.z * 2.7 + 11.0) * 0.2;
	return 1.0 - smoothstep(0.52, 0.66, n) * rc_cloud.x;
}

// Warm light thrown by the lava channel onto nearby ground and banks (flow_map: one texel per 2-unit cell).
float lava_glow(vec2 p) {
	if (lava_light <= 0.0 || rc_fx_detail < 0.5) return 0.0;
	vec2 q = floor(p / CELL) * CELL + CELL * 0.5;
	ivec2 c0 = ivec2(round(q * vec2(0.5, -0.5)));
	ivec2 extent = textureSize(flow_map, 0);
	float riv[9];
	for (int i = 0; i < 9; i++) {
		ivec2 c = c0 + ivec2(i % 3 - 1, i / 3 - 1);
		bool inside = c.x >= 0 && c.y >= 0 && c.x < extent.x && c.y < extent.y;
		riv[i] = inside && abs(texelFetch(flow_map, clamp(c, ivec2(0), extent - 1), 0).r) > 0.01 ? 1.0 : 0.0;
	}
	// distance to the channel centre line: lava cell centres and the segments between neighbouring lava cells
	float best = 9.0;
	for (int i = 0; i < 9; i++) {
		if (riv[i] < 0.5) continue;
		ivec2 c = c0 + ivec2(i % 3 - 1, i / 3 - 1);
		vec2 a = vec2(float(c.x) * 2.0, -float(c.y) * 2.0);
		best = min(best, length(q - a));
		if (i % 3 < 2 && riv[i + 1] > 0.5) {          // neighbour along +x cell (world +x)
			best = min(best, length(q - vec2(clamp(q.x, a.x, a.x + 2.0), a.y)));
		}
		if (i / 3 < 2 && riv[i + 3] > 0.5) {          // neighbour along +y cell (world -z)
			best = min(best, length(q - vec2(a.x, clamp(q.y, a.y - 2.0, a.y))));
		}
	}
	best -= 0.55;    // channel half width
	float flicker = 0.88 + 0.12 * sin(TIME * 2.1 + q.x * 1.7 + q.y * 1.3) * sin(TIME * 3.3 + q.y * 0.9);
	return (1.0 - smoothstep(0.0, 1.25, best)) * flicker * lava_light;
}

// Drifting plates (lava crust, ice floes), 2026-12-18. `s` is the distance along the whole river in flow cycles
// (one per tile, continuous across tile edges), `sv` the signed offset across the channel. Each slot of 1/3 cycle
// may hold one ragged oval plate; slot properties hash on the slot index along the whole river, so no two tiles
// repeat. Returns (inside plate, inside rim ring).
vec2 drift_plates(float s, float sv, float speed, float density) {
	float fs = s * 3.0 - TIME * speed;
	float k = floor(fs);
	float fx = fract(fs) - 0.5;
	float edge = (hash(vec2(floor(fs * 7.0), floor(sv * 14.0)) + 0.37) - 0.5) * 0.28;   // voxel-ragged outline
	float inside = 0.0;
	float rim = 0.0;
	for (int j = -1; j <= 1; j++) {
		float kk = k + float(j);
		if (hash(vec2(kk, 17.3)) > density) continue;
		float h2 = hash(vec2(kk, 53.1));
		float off = (hash(vec2(kk, 91.7)) - 0.5) * 0.18;
		float hw = 0.13 + 0.10 * h2;
		vec2 d = vec2((fx - float(j)) / (0.34 + 0.24 * h2), (sv - off) / hw);
		float r = length(d) + edge;
		inside = max(inside, 1.0 - step(1.0, r));
		rim = max(rim, 1.0 - step(1.28, r));
	}
	return vec2(inside, max(rim - inside, 0.0));
}

void vertex() {
	if (sway > 0.0) VERTEX = wind_vertex(VERTEX, MODEL_MATRIX[3].xz, TIME, sway, mat3(MODEL_MATRIX));
	flow_rate = 0.0;
	flow_index = 0.0;
	// Only the submerged channel top (-3 voxels) carries flow. Pale rock,
	// snow and warm road pixels must never enter the water palette.
	if (!all_faces && VERTEX.y < -0.10 && NORMAL.y > 0.5) {
		ivec2 cell = ivec2(round(MODEL_MATRIX[3].xz * vec2(0.5, -0.5)));
		ivec2 extent = textureSize(flow_map, 0);
		vec2 fl = texelFetch(flow_map, clamp(cell, ivec2(0), extent - 1), 0).rg;
		flow_rate = fl.r;
		flow_index = fl.g;
	}
	v_tint = tint;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 emission = vec3(0.0);
	float roughness = roughness_value;
	if (all_faces) {
		// Consolidated tree foliage variants (-1 = cool emerald, +1 = warm sunlit; bark untouched).
		if (abs(v_tint) > 0.5 && base.g > base.r && base.g > base.b) {
			base *= v_tint < 0.0 ? vec3(0.73, 0.85, 1.03) : vec3(1.42, 1.08, 0.96);
		}
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		base = mix(vec3(luma), base, saturation) * value;
	} else if (up > 0.5 && abs(flow_rate) > 0.01) {
		// UV is constant per voxel. A symmetric cross-channel wave meets
		// either handedness of a bend without flipping its highlights.
		vec2 p = world_pos.xz;
		float luma = dot(base, vec3(0.299, 0.587, 0.114));
		float depth = 1.0 - smoothstep(0.45, 0.68, luma);
		vec3 water = mix(water_light, water_deep, depth);
		float across = abs(UV.y - 0.5);
		// distance along the whole river in flow cycles; increases downstream and is continuous over tile edges
		float flow_s = flow_index + (flow_rate > 0.0 ? UV.x * flow_rate : 1.0 + UV.x * flow_rate);
		float phase = UV.x * flow_rate - TIME * (water_mode == 2 ? 0.19 : 0.38);
		float swell = sin(6.283185 * (phase + 0.38 * across));
		float crest = smoothstep(0.84, 0.995, swell) * (0.55 + 0.45 * cos(21.0 * across));
		water = mix(water, water_light, 0.12 * (1.0 + swell));
		water = mix(water, water_glint, crest * 0.30);
		float hot = 0.0;                      // lava: how much of this pixel is molten (emits), 0 on crust
		if (water_mode == 2) {
			// Lava (2026-12-18): cooled basalt plates ride the flow slowly; bright cracks between plates and a slow
			// heat pulse travelling downstream. Plates live in flow space (phase along, `across`), one value per voxel.
			hot = 1.0;
			if (crust_amount > 0.0 && rc_fx_detail > 0.5) {
				vec2 pr = drift_plates(flow_s, UV.y - 0.5, 0.21, crust_amount * 1.6);
				water = mix(water, crust_color, pr.x * 0.94);
				// a faint warm seam inside each plate, brighter cracks around it
				water = mix(water, water_glint, pr.y * 0.85);
				hot = 1.0 - pr.x * 0.88;
			}
			float pulse = 0.5 + 0.5 * sin(6.283185 * (UV.x * flow_rate * 0.35 - TIME * 0.11));
			water *= 1.0 + 0.10 * pulse * hot;
			// rare bright bubbles that pop on the molten surface
			if (rc_fx_detail > 0.5) {
				vec2 bq = floor(p / (CELL * 1.5));
				float slot = floor(TIME * 1.6 + hash(bq) * 7.0);
				float b = hash(bq + slot * 1.37);
				water = mix(water, water_glint, step(0.985, b) * hot * 0.9);
			}
		} else {
			if (water_mode == 3 && crust_amount > 0.0) {
				// icy water: pale floes drift with the current, a thin wet blue rim around each
				vec2 pr = drift_plates(flow_s, UV.y - 0.5, 0.14, crust_amount * 1.6);
				water = mix(water, crust_color, pr.x);
				water = mix(water, mix(crust_color, water_deep, 0.55), pr.y * 0.6);
			}
			if (rc_fx_detail > 0.5) {
				// sun glints: voxel-sized sparkles that wink on and off, downstream drift with the current
				vec2 gq = floor(vec2((flow_s - TIME * 0.25) * 9.0, across * 7.0));
				float slot = floor(TIME * 2.4 + hash(gq + 3.1) * 5.0);
				float g = hash(gq + slot * 0.73);
				float deep_part = smoothstep(0.08, 0.4, depth);
				water = mix(water, vec3(1.0), step(0.972, g) * deep_part * 0.75);
				// thin foam streaks carried by the current
				float sp = (flow_s - TIME * 0.31) * 4.0;
				float st = noise(vec2(sp, floor(across * 10.0) * 3.1 + 11.7));
				water = mix(water, water_glint, step(0.86, st) * step(0.15, across) * 0.18);
			}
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
		}
		base = water;
		roughness = water_roughness;
		if (water_emissive > 0.0) {
			emission = to_linear(clamp(water, 0.0, 1.0)) * water_emissive * (water_mode == 2 ? hot : 1.0);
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
	// biome atmosphere: drifting cloud shadows on everything this shader draws; warm lava light on ground and banks
	float cloud = cloud_shade(world_pos.xz);
	base *= mix(cloud_tint, vec3(1.0), cloud);
	if (!all_faces && lava_light > 0.0 && abs(flow_rate) <= 0.01) {
		float lg = lava_glow(world_pos.xz);
		base = mix(base, base * lava_light_color * 1.7, lg * 0.55);
		emission += to_linear(lava_light_color) * lg * 0.22;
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
