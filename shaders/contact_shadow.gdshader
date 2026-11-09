shader_type spatial;
// Baked contact shadow under small decor (user 2026-11-08: "dekorlara baked gölge ekleyelim"). Small props do not
// cast real shadows (thousands of tufts would cost too much); one soft dark ellipse per item, drawn as a flat quad a
// hair above the ground, grounds them for the price of one MultiMesh per chunk.
// The quad is ~2x the prop footprint and stays dark up to half its radius, so the shade shows around the base
// instead of hiding underneath the prop.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 shadow_color : source_color = vec3(0.04, 0.07, 0.03);
uniform float strength = 0.42;

varying vec2 local;

void vertex() {
	local = VERTEX.xz * 2.0;
}

void fragment() {
	float r = length(local);
	ALBEDO = shadow_color;
	ALPHA = strength * (1.0 - smoothstep(0.55, 1.0, r));
}
