shader_type spatial;
render_mode unshaded, world_vertex_coords, shadows_disabled;
#include "res://shaders/vfx/voxel_build.gdshaderinc"
instance uniform float build_t = 1000000.0;
instance uniform float build_layers = 50.0;
varying float heat;
void vertex(){
	vec4 cell = INSTANCE_CUSTOM;
	float lock = cell.w<0. ? vb_land_rune(cell.xyz) : vb_land(cell.xyz,cell.w,build_layers);
	float t=(lock-build_t)/VB_FALL;
	// Slide each cell in from its own corner and lift to the final course.
	if(t<=0. || t>=1.) VERTEX=MODEL_MATRIX[3].xyz;
	else {
		vec2 corner = sign(cell.xz+vec2(0.5));
		VERTEX.xz += corner*0.42*t*t;
		VERTEX.y += 0.11*sin(t*3.14159)-0.16*t;
	}
	heat = step(t,0.32);
}
void fragment(){
	vec3 c = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	float light = dot(NORMAL,normalize(vec3(0.2,0.8,0.5)));
	ALBEDO = mix(c*(light>0.45 ? 1.0 : 0.68),vec3(1.0,0.84,0.37),heat*0.67);
}
