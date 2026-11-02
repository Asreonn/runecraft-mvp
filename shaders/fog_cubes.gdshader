shader_type spatial;
// Fog of war: a flat, opaque, minimal slab over unexplored ground; only its border is alive — small cubes
// bubble up along the edge, grow, rise and vanish in a loop. Per-instance custom data:
//   r = phase (0..1), g = period scale, b = reveal start + 1 (0 = not revealing), a = kind
//   kind 0 = slab (static), 1 = border bubble (looping), 2 = reveal piece (shrinks away once),
//   kind 3 = edge block (the border tiles themselves: heave up and down, breathe); 3..4 = the transition rings
//   behind the border, motion 4 - kind
// Colour: tile by tile, muted mist tones (cool grey, lavender, sage, warm) blending softly into each other, so
// the flat slab never reads as one dead plane.
render_mode unshaded, cull_back, shadows_disabled;

uniform float fog_time = 0.0;
uniform float reveal_seconds = 0.7;
uniform vec4 tone_a : source_color = vec4(0.75, 0.78, 0.81, 1.0);   // cool grey
uniform vec4 tone_b : source_color = vec4(0.79, 0.75, 0.83, 1.0);   // lavender grey
uniform vec4 tone_c : source_color = vec4(0.74, 0.79, 0.74, 1.0);   // sage grey
uniform vec4 tone_d : source_color = vec4(0.81, 0.78, 0.72, 1.0);   // warm stone grey
uniform float side_shade = 0.78;

varying float v_top;
varying float v_shade;
varying float v_edge;
varying vec3 v_world;

void vertex() {
	float kind = INSTANCE_CUSTOM.a;
	float phase = INSTANCE_CUSTOM.r;
	vec3 extent = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_shade = 1.0;
	v_edge = 0.0;
	if (kind > 2.5) {
		// edge block: bottom stays on the ground, the top heaves; neighbours drift out of step.
		// motion = 4 - kind: 1 on the border tile, less on the two transition rings behind it (calmer and
		// slower), so the moving border fades into the flat slab instead of ending at one line.
		float motion = clamp(4.0 - kind, 0.0, 1.0);
		float ph = phase * 6.2831853;
		float sp = (1.1 + INSTANCE_CUSTOM.g * 0.9) * mix(0.6, 1.0, motion);
		float heave = 0.5 + 0.5 * sin(fog_time * sp + ph);
		float wob = 0.5 + 0.5 * sin(fog_time * sp * 1.7 + ph * 2.3);
		VERTEX.y = (VERTEX.y + 0.5) * mix(1.0 - 0.24 * motion, 1.0 + 0.07 * motion, heave) - 0.5;
		if (motion > 0.99) {
			VERTEX.xz *= mix(0.86, 1.0, wob);      // only the border tile opens gaps (ground is drawn under it)
		}
		v_edge = heave * motion;
	} else if (kind > 0.5 && kind < 1.5) {
		// bubble: 0 -> full size -> 0 while rising, then again (phase-shifted per cube)
		float period = 1.6 + INSTANCE_CUSTOM.g * 1.6;
		float t = fract(fog_time / period + phase);
		float s = sin(3.14159265 * t);
		VERTEX *= s;
		VERTEX.y += t * 0.55 / extent.y;
		v_shade = 1.0 + 0.06 * (1.0 - t);
		v_edge = 1.0 - t;
	} else if (kind > 1.5) {
		float t = clamp((fog_time - (INSTANCE_CUSTOM.b - 1.0)) / reveal_seconds, 0.0, 1.0);
		float e = t * t * (3.0 - 2.0 * t);
		VERTEX *= 1.0 - e;
		VERTEX.y += e * (0.4 + phase * 0.5) / extent.y;
	}
	v_top = NORMAL.y > 0.5 ? 1.0 : 0.0;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// tile-by-tile colour: each 2×2 cell picks its tone from slow world noise (neighbours stay close, so the
	// transitions are soft) plus a small per-tile step, which keeps the grid-aligned, voxel feel
	vec2 cell = floor(v_world.xz * 0.5 + 0.5);
	float n1 = vnoise(cell * 0.21);
	float n2 = vnoise(cell * 0.13 + 17.0);
	vec3 tone = mix(mix(tone_a.rgb, tone_b.rgb, smoothstep(0.25, 0.75, n1)), mix(tone_c.rgb, tone_d.rgb, smoothstep(0.25, 0.75, n1)), smoothstep(0.3, 0.7, n2));
	tone *= 0.97 + 0.06 * hash2(cell);
	vec3 c = tone * mix(side_shade, 1.0, v_top) * v_shade;
	ALBEDO = c * (1.0 + 0.07 * v_edge);         // moving border blocks catch a little more light at the crest
}
