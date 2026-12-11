shader_type spatial;
// RuneCraft Screen Distortion Ring — GL Compatibility & Forward+ safe shockwave refraction.
// Original implementation using hint_screen_texture with linear filtering (no mipmaps required
// on OpenGL ES 3 / GL Compatibility). Driven by kit simulation clock via instance uniform progress.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 rim_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float distort_strength : hint_range(0.0, 0.08) = 0.022;
uniform float ring_width : hint_range(0.05, 0.6) = 0.24;
uniform float rim_glow : hint_range(0.0, 1.5) = 0.32;
uniform float vfx_time = 0.0;

instance uniform float progress = 0.0;
instance uniform float fade = 1.0;

void fragment() {
	// Project the local radial direction into the actual screen UV basis.
	vec2 p = UV * 2.0 - 1.0;
	vec2 px = dFdx(p);
	vec2 py = dFdy(p);
	vec2 sx = dFdx(SCREEN_UV);
	vec2 sy = dFdy(SCREEN_UV);
	if (fade <= 0.001) {
		discard;
	}
	// Planar disc UV [0..1]x[0..1] -> centered [-1..1]
	float r = length(p);
	if (r > 0.99) {
		discard;
	}
	float k = clamp(progress, 0.0, 1.0);
	float ease_r = 1.0 - (1.0 - k) * (1.0 - k);
	float front = mix(0.16, 0.92, ease_r);
	float half_w = ring_width * mix(1.0, 0.55, k);
	float band = 1.0 - smoothstep(0.0, half_w, abs(r - front));
	float outer_guard = 1.0 - smoothstep(0.88, 0.99, r);
	float n = texture(noise_tex, UV * 2.2 + vec2(vfx_time * 0.4, -vfx_time * 0.3)).r;
	float wave = band * outer_guard * (0.75 + 0.5 * n);
	float env = smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.45, 1.0, k)) * fade;
	float mask = wave * env;
	if (mask <= 0.002) {
		discard;
	}
	float det = px.x * py.y - px.y * py.x;
	vec2 radial = (sx * (p.x * py.y - p.y * py.x) + sy * (px.x * p.y - px.y * p.x)) * sign(det);
	vec2 dir = radial / max(length(radial), 1e-8);
	vec2 offset = dir * distort_strength * mask;
	vec2 uv_sample = clamp(SCREEN_UV + offset, vec2(0.002), vec2(0.998));
	vec3 refracted = texture(screen_tex, uv_sample).rgb;
	// Subtle bright shock-lip accent so the wave reads cleanly even on uniform terrain
	vec3 col = mix(refracted, rim_tint.rgb, clamp(mask * rim_glow, 0.0, 0.55));
	ALBEDO = col;
	ALPHA = clamp(mask * 1.35, 0.0, 1.0);
}
