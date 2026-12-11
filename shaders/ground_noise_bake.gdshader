// One-shot bake of the ground's static per-cell noise (scripts/world/ground_noise_bake.gd, 3 Dec perf pass). Exactly the
// same per 2-voxel-cell functions as shaders/ground_tiles.gdshader, evaluated once per cell instead of every frame for
// every pixel: R grain hash, G sparkle hash, B lawn band (0..2)·3 + region tone (0..2) / 8, A hue drift + 0.5.
shader_type canvas_item;
render_mode blend_disabled, unshaded;

uniform vec2 origin_cell;
uniform float band_scale = 0.026;
const float CELL = 0.08;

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

void fragment() {
	vec2 cell = origin_cell + floor(FRAGCOORD.xy);
	vec2 qpos = cell * CELL;
	float band = fbm(qpos * band_scale + 3.7) + (hash(cell + 5.3) - 0.5) * 0.032;
	float bcat = band > 0.56 ? 2.0 : (band < 0.44 ? 0.0 : 1.0);
	float reg = noise(qpos * 0.011 + vec2(41.3, 17.9)) * 0.65 + noise(qpos * 0.023 + vec2(9.1, 53.7)) * 0.35;
	float r_d = (reg - 0.5) + (hash(cell + 29.1) - 0.5) * 0.04;
	float rcat = r_d > 0.10 ? 2.0 : (r_d < -0.10 ? 0.0 : 1.0);
	float hue = fbm2((cell + 0.5) * CELL * 0.02 + 19.0) - 0.5;
	COLOR = vec4(hash(cell), hash(cell + 17.31), (bcat * 3.0 + rcat) / 8.0, clamp(hue + 0.5, 0.0, 1.0));
}
