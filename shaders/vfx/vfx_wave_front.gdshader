shader_type spatial;
// Live combat annulus: ground contact + raised pack-textured shoulder. All
// horizontal geometry lies inside the real damage band; no visual expansion.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 body_color : source_color;
uniform vec4 crest_color : source_color;
uniform sampler2D flip : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(4.0);
uniform float frames = 16.0;
uniform bool raised = false;
uniform int flow = 0;
instance uniform float outer_radius = 1.0;
instance uniform float inner_radius = 0.0;
instance uniform float diameter = 2.0;
instance uniform float progress = 0.0;
instance uniform float crest_height = 0.2;
varying vec2 contact;

void vertex() {
	if (raised) {
		float a = UV.x * 6.2831853;
		float r = mix(inner_radius, outer_radius, UV.y);
		float h = sin(UV.y * 3.14159265);
		float tip;
		if (flow == 1) {
			// Steep broken crystal ridges, with uneven heights and missing gaps.
			float tooth = 1.0 - abs(fract(UV.x * 19.0) * 2.0 - 1.0);
			tip = pow(tooth, 1.8) * (0.5 + 0.5 * abs(sin(a * 4.5)));
		} else if (flow == 0) {
			// Several scales of rising flame tongues; no continuous shoulder.
			tip = pow(max(0.0, sin(a * 11.0 + progress * 16.0)), 2.0)
				* (0.5 + 0.5 * sin(a * 7.0 - progress * 11.0));
		} else {
			// Water crown curls back over its own band.
			tip = pow(max(0.0, sin(a * 8.0 - progress * 10.0)), 0.7);
		}
		VERTEX = vec3(cos(a) * r, h * tip * crest_height, sin(a) * r);
		contact = VERTEX.xz;
	} else {
		contact = (UV - 0.5) * diameter;
	}
}

void fragment() {
	float d = length(contact);
	float aa = max(fwidth(d), 0.001);
	float band = smoothstep(inner_radius - aa, inner_radius + aa, d)
		* (1.0 - smoothstep(outer_radius - aa, outer_radius, d));
	float across = clamp((d - inner_radius) / max(outer_radius - inner_radius, 0.001), 0.0, 1.0);
	float angle = atan(contact.y, contact.x) / 6.2831853 + 0.5;
	// Six broad interlocking pack silhouettes replace the former tiny cards.
	vec2 q = vec2(fract(angle * 6.0 + 0.11), raised ? UV.y : across);
	float f = min(floor(clamp(progress, 0.0, 0.999) * frames), frames - 1.0);
	vec2 cell = vec2(mod(f, grid.x), floor(f / grid.x));
	vec4 stamp = texture(flip, (cell + clamp(q, vec2(0.004), vec2(0.996))) / grid);
	float mask = smoothstep(0.38, 0.46, stamp.a);
	float sweep = sin(angle * 37.6991 + across * 5.0 - progress * 8.0);
	float bright = max(step(0.55, stamp.r + stamp.g * 0.3) * mask, step(0.82, sweep));
	float shoulder = step(0.65, across) * step(0.5, sweep);
	float erosion = smoothstep(0.82, 1.0, progress);
	float retain = step(erosion, fract(sin(floor(angle * 48.0) * 12.9898) * 43758.5453));
	ALBEDO = mix(body_color.rgb, crest_color.rgb, bright);
	float segment = flow == 1 ? step(0.12, fract(angle * 19.0)) : step(-0.3, sin(angle * 69.115 + progress * 16.0));
	ALPHA = band * (raised ? mask * segment * 0.95 : (0.10 + shoulder * 0.3 + mask * 0.16)) * retain;
}
