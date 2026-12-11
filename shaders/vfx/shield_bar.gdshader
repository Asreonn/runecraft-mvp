// Enemy shield fill attached to the HP bar, with a screen-pixel edge at every camera zoom.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled;

uniform vec4 fill : source_color;
uniform vec4 edge : source_color;

void vertex() {
	vec2 scale = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * scale.x, INV_VIEW_MATRIX[1] * scale.y,
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 edge_distance = min(UV, vec2(1.0) - UV);
	vec2 pixel = max(fwidth(UV), vec2(0.00001));
	float border = 1.0 - step(1.0, min(edge_distance.x / pixel.x, edge_distance.y / pixel.y));
	vec4 color = mix(fill, edge, border);
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
