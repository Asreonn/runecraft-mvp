// RuneCraft VFX shader library — shared helpers.
// Noise atlas: assets/vfx/vfx_noise.png (production/vfx/make_vfx_noise.py), every channel tiles.
//   r = fbm (smoke, erosion)   g = cells (ice facets, bubbles, crust)   b = streaks (flames, flow)   a = grain
uniform sampler2D vfx_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

float vfx_n(vec2 uv) { return texture(vfx_noise, uv).r; }
float vfx_cells(vec2 uv) { return texture(vfx_noise, uv).g; }
float vfx_streak(vec2 uv) { return texture(vfx_noise, uv).b; }
float vfx_grain(vec2 uv) { return texture(vfx_noise, uv).a; }

float vfx_ease_out(float k) { return 1.0 - (1.0 - k) * (1.0 - k) * (1.0 - k); }

// Fade in over `a`, hold, fade out over the last `b` of normalized life.
float vfx_envelope(float k, float a, float b) {
	return smoothstep(0.0, max(a, 1e-4), k) * (1.0 - smoothstep(1.0 - b, 1.0, k));
}

vec2 vfx_rot(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
