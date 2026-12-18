// Planar sun shadow for moving things (enemies, towers, summons) when the real-time shadow map is off (baked shadow
// mode, scripts/graphics.gd): the model's own mesh, flattened along the sun direction onto the ground just under it,
// drawn as one translucent dark shape. The stencil keeps overlapping parts of one model from darkening twice.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1;

uniform vec3 sun_dir = vec3(0.0, -1.0, 0.0);
uniform float strength = 0.5;
uniform float lift = 0.0;                        // actors stand on the ground surface at their origin
instance uniform float ground_y = -1000.0;       // explicit ground plane (towers on plateaus); default: actor origin

#include "res://shaders/decor_wind.gdshaderinc"
uniform float sway = 0.0;

void vertex() {
	if (sway > 0.0) VERTEX = wind_vertex(VERTEX, MODEL_MATRIX[3].xz, TIME, sway, mat3(MODEL_MATRIX));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float plane = ground_y > -999.0 ? ground_y : MODEL_MATRIX[3].y + lift;
	float h = max(w.y - plane, 0.0);
	w += sun_dir * (h / max(-sun_dir.y, 0.05));
	w.y = plane + 0.004;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	if (strength <= 0.0) discard;
	ALBEDO = vec3(0.006, 0.01, 0.03);              // linear: near-black cool shade
	ALPHA = strength;
}
