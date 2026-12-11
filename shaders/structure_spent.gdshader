shader_type spatial;
// Spent structure look (final polish 2026-11-27): the model keeps its own colours (texture and/or vertex colour),
// desaturated and dimmed, with no emission — "the light went out", not a black silhouette.
render_mode cull_back;
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform bool use_tex = false;
uniform bool use_vcol = true;
uniform vec4 base : source_color = vec4(1.0);
uniform float desat = 0.72;
uniform float value = 0.68;
uniform float cool = 0.05;

void fragment() {
	vec3 c = base.rgb;
	if (use_tex) c *= texture(albedo_tex, UV).rgb;
	if (use_vcol) c *= COLOR.rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l), desat) * value;
	c = mix(c, c * vec3(0.92, 0.95, 1.06), cool);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
