shader_type spatial;
// Fog of war: a flat, opaque, minimal slab over unexplored ground; only its border is alive — small cubes
// bubble up along the edge, grow, rise and vanish in a loop. Per-instance custom data:
//   r = phase (0..1), g = period scale, b = reveal start + 1 (0 = not revealing), a = kind
//   kind 0 = slab (static), 1 = border bubble (looping), 2 = reveal piece (shrinks away once),
//   kind 3 = edge block (the border tiles themselves: heave up and down, breathe); 3..4 = the transition rings
//   behind the border, motion 4 - kind
// Colour (simple, user 2026-11-04: "remove the fog's shading, keep its render simple, a bit lighter"): one light mist
// tone, a tiny per-tile step (one hash, no noise) so the grid still reads, sides barely darker than the top.
render_mode unshaded, cull_back, shadows_disabled;

uniform float fog_time = 0.0;
uniform float reveal_seconds = 0.7;
uniform vec4 tone : source_color = vec4(0.86, 0.86, 0.89, 1.0);    // light mist grey
uniform float side_shade = 0.94;
// soft transition inside the block (user 2026-11-09: "bloğu koru ama blok kendi içinde geçiş yaşayabilir"): near the
// explored border the slab takes a thin green-grey mist tone of the ground it covers and lightens to the plain mist
// over FIELD_CELLS (fog_view.gd); a faint, slow drift of brighter wisps lives only in that border band (G15)
uniform sampler2D field : filter_linear, repeat_disable, hint_default_white;
uniform vec4 field_rect = vec4(0.0, 0.0, 1.0, 1.0);    // cell origin xy, size zw
uniform vec4 border_tone : source_color = vec4(0.66, 0.80, 0.68, 1.0);
uniform float border_mix = 0.5;
uniform float drift = 0.07;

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
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 cell = floor(v_world.xz * 0.5 + 0.5);
	vec2 at = vec2(v_world.x, -v_world.z) * 0.5;                 // continuous cell coordinates
	float dist = texture(field, (at - field_rect.xy + 0.5) / field_rect.zw).r;   // 0 at explored ground, 1 deep inside
	float inner = smoothstep(0.2, 0.95, dist);
	vec3 mist = mix(border_tone.rgb, tone.rgb, mix(1.0 - border_mix, 1.0, inner));
	// Deep-fog pixels (inner >= 0.999) have zero border drift: skip both noise evaluations completely.
	if (inner < 0.999) {
		float wisp = vnoise(at * 0.55 + vec2(fog_time * 0.05, fog_time * 0.032)) * 0.6 + vnoise(at * 1.3 - vec2(fog_time * 0.04, 0.0)) * 0.4;
		mist *= 1.0 + (wisp - 0.5) * 2.0 * drift * (1.0 - inner);
	}
	vec3 c = mist * (0.985 + 0.03 * hash2(cell)) * mix(side_shade, 1.0, v_top) * v_shade;
	ALBEDO = c * (1.0 + 0.04 * v_edge);         // moving border blocks catch a little more light at the crest
}
