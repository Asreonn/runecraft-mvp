shader_type spatial;
// Ground field (fire trail, lava pool, crater): an organic soft blob instead of a square cell slab
// (user, 2026-11-08: the grid stays in the logic, not in the picture). Mechanics still own exactly one cell;
// the blob stays inside that cell's footprint (radius <= 0.92 of the half tile) so it never suggests more.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform vec4 body_color : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 1.0;   // fades with the field's remaining life
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 17.13) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;                        // -1..1 across the cell
	float ang = atan(p.y, p.x);
	float wobble = noise(vec2(ang * 1.6 + seed, TIME * 0.35)) * 0.16 + noise(vec2(ang * 4.0, seed)) * 0.08;
	float edge = 0.92 - wobble;                     // ragged outline
	float d = length(p) / edge;
	if (d > 1.0) discard;
	float grain = noise(p * 5.0 + vec2(seed, TIME * 0.6)) * 0.5 + noise(p * 11.0 - TIME * 0.3) * 0.5;
	float rim = smoothstep(0.62, 0.95, d);           // brighter, hotter edge band
	float core = 1.0 - smoothstep(0.0, 1.0, d);
	vec3 col = mix(body_color.rgb, hot_color.rgb, clamp(rim * 0.9 + grain * 0.35 * core, 0.0, 1.0));
	float flicker = 0.85 + 0.15 * sin(TIME * 5.0 + seed * 6.0 + grain * 3.0);
	ALBEDO = col * flicker;
	ALPHA = strength * (0.32 + 0.38 * rim + 0.18 * grain) * (1.0 - smoothstep(0.93, 1.0, d));
}
