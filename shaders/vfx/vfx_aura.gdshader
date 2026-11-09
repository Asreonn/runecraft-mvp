shader_type spatial;
// Persistent flat aura attached to an actor (mage haste aura, hive focus reticle, trap glyph):
// a thin dashed ring that slowly turns plus a faint fill. Plane 1x1, scaled to the true radius.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 color : source_color = vec4(0.8, 0.6, 1.0, 1.0);
uniform float hdr = 0.6;
uniform float dashes = 24.0;
uniform float fill = 0.08;
uniform float speed = 0.15;
instance uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (d > 1.0) discard;
	float a = atan(p.y, p.x) / 6.2831 + 0.5;
	float dash = step(0.45, fract(a * dashes - TIME * speed * dashes * 0.1));
	float ring = (1.0 - smoothstep(0.0, 0.035, abs(d - 0.95))) * dash;
	float inner = (1.0 - smoothstep(0.0, 0.02, abs(d - 0.8))) * 0.35;
	float body = (1.0 - smoothstep(0.2, 0.95, d)) * fill;
	ALBEDO = color.rgb * hdr * (ring + inner + body) * fade;
	ALPHA = 1.0;
}
