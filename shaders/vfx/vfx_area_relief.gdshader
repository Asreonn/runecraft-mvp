shader_type spatial;
// Crossed pack silhouettes: actual raised combustion, fracture and liquid
// crowns. The footprint stays a disk; only height animates above it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D flip : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(4.0);
uniform float frames = 16.0;
uniform vec4 body_color : source_color;
uniform vec4 crest_color : source_color;
uniform int profile = 0;
instance uniform float progress = 0.0;
instance uniform float fade = 1.0;
varying float patch;

void vertex() {
	vec2 center = UV2;
	vec2 side = VERTEX.xz - center;
	float y = VERTEX.y;
	patch = fract(sin(dot(center, vec2(17.13, 93.71))) * 43758.54);
	float phase = progress * 12.0 + patch * 6.28318;
	float rise = smoothstep(0.0, 0.12, progress);
	if (profile == 0 || profile == 10) { // fire/lava: narrow rising tongues
		VERTEX.xz = center + side * (1.0 - y * 0.72)
			+ vec2(sin(phase + y * 3.0), cos(phase * 0.7)) * y * 0.045;
		VERTEX.y = y * (0.44 + patch * 0.35) * rise * (0.85 + sin(phase) * 0.15);
	} else if (profile == 1) { // ice: rigid split facets, lift then fracture down
		float tip = max(0.0, 1.0 - abs(UV.x * 2.0 - 1.0));
		VERTEX.xz = center + side * (1.0 - y * 0.35);
		VERTEX.y = y * (0.25 + tip * 0.56) * rise * (1.0 - smoothstep(0.65, 1.0, progress));
	} else if (profile == 4) { // water: rising curved crowns with overhanging lips
		VERTEX.xz = center + side * (1.0 + y * 0.2) + normalize(center) * sin(y * 2.6) * 0.065;
		VERTEX.y = y * (0.27 + patch * 0.23) * sin(clamp(progress * 1.7, 0.0, 1.0) * 3.14159);
	} else if (profile == 3) { // poison: irregular surface blisters and vents
		VERTEX.xz = center + side * sin((y + 0.12) * 2.6);
		VERTEX.y = y * (0.22 + patch * 0.18) * rise;
	} else if (profile == 12 || profile == 8) { // wind/arcane: separated sweeping fins
		VERTEX.xz = center + side + vec2(-center.y, center.x) * y * sin(phase) * 0.08;
		VERTEX.y = y * 0.35 * rise;
	} else {
		VERTEX.y = y * (profile == 5 ? 0.16 : 0.42) * rise;
	}
}

void fragment() {
	float age = clamp(progress * 0.82 + patch * 0.12, 0.0, 0.999);
	float f = min(floor(age * frames), frames - 1.0);
	vec2 cell = vec2(mod(f, grid.x), floor(f / grid.x));
	vec4 t = texture(flip, (cell + clamp(UV, vec2(0.004), vec2(0.996))) / grid);
	float mask = smoothstep(0.30, 0.40, t.a);
	float erosion = smoothstep(0.65, 1.0, progress);
	float grain = fract(sin(dot(floor(UV * 26.0), vec2(12.9898, 78.233)) + patch) * 43758.5453);
	float bright = step(0.64, t.r + t.g * 0.25);
	ALBEDO = mix(body_color.rgb, crest_color.rgb, bright * 0.7);
	ALPHA = mask * step(erosion, grain) * fade;
}
