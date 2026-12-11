// RuneCraft screen post-process (GL Compatibility / Forward+): stylized sunlit diorama grade —
// warm sunlit highlights, cool airy sky shadows, gentle vibrance, subtle upper-horizon aerial haze,
// and soft framing vignette without muddying screen corners. Put a full-rect ColorRect in CanvasLayer 0.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.13;
uniform float vignette_radius : hint_range(0.2, 1.3) = 0.84;
uniform float vignette_softness : hint_range(0.05, 1.0) = 0.52;
uniform vec3 vignette_tint : source_color = vec3(0.22, 0.27, 0.40);
uniform vec3 shadow_tone : source_color = vec3(0.95, 0.98, 1.05);
uniform vec3 highlight_tone : source_color = vec3(1.03, 1.01, 0.96);
uniform float contrast : hint_range(0.8, 1.3) = 1.04;
uniform float vibrance : hint_range(-0.3, 0.5) = 0.10;
uniform float horizon_mist : hint_range(0.0, 0.2) = 0.045;
uniform vec3 horizon_tint : source_color = vec3(0.86, 0.93, 1.0);
// castle hurt (user 22 Nov: "a red line at the screen edges when an enemy reaches the castle"): 0..1, fades in game.gd
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
uniform vec3 hurt_color : source_color = vec3(0.86, 0.08, 0.1);

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// gentle warm-sun / cool-shadow split toning
	c *= mix(shadow_tone, highlight_tone, smoothstep(0.18, 0.82, l));
	// selective vibrance: enriches muted midtones while protecting already-saturated blues/reds
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = mx - mn;
	c = mix(vec3(l), c, 1.0 + vibrance * (1.0 - sat));
	// clean mid-tone contrast
	c = (c - 0.5) * contrast + 0.5;
	// subtle upper-screen atmospheric depth lift for the 45-degree diorama camera
	float top_fade = smoothstep(0.32, 0.0, SCREEN_UV.y);
	c = mix(c, horizon_tint, top_fade * horizon_mist);
	// soft edge framing vignette (never darkens HUD corners heavily)
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.85);
	float v = smoothstep(vignette_radius, vignette_radius - vignette_softness, length(d) * 1.4142);
	c = mix(c * (vignette_tint * 2.2), c, mix(1.0 - vignette_strength, 1.0, v));
	if (hurt > 0.001) {
		// a crisp red line along all four screen edges + a short red gradient inward ("redline"), pulses with the hit
		float m = min(min(SCREEN_UV.x, 1.0 - SCREEN_UV.x), min(SCREEN_UV.y, 1.0 - SCREEN_UV.y));
		float line = 1.0 - smoothstep(0.006 + 0.006 * hurt, 0.01 + 0.008 * hurt, m);
		float wash = (1.0 - smoothstep(0.0, 0.09 * hurt + 0.02, m)) * 0.55;
		c = mix(c, hurt_color, clamp((line + wash) * hurt, 0.0, 0.92));
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
