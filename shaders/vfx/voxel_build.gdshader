// Falling build blocks (Claude 2026-11-26; 6³ macro blocks 2026-11-27): one MultiMesh box per surface block
// (VB_UNIT³ voxels, cropped to the model voxels it holds) of a tower model (scripts/vfx/voxel_build.gd).
// INSTANCE_CUSTOM = (block cell xyz in its mesh's space, layer in model space; layer < 0 = a rune block that lands
// last); the block drops from above with a slight tilt, lands on vb_land() and disappears — that same frame the
// real model shows the block (shaders/tower_body.gdshader). Colours are the model's sRGB vertex colours.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, world_vertex_coords;   // motion in world units: blocks are scaled per instance (crop)
#include "res://shaders/vfx/voxel_build.gdshaderinc"

instance uniform float build_t = 1000000.0;   // s since the build started (real time)
instance uniform float build_layers = 50.0;

varying float v_u;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float land = cu.w < 0.0 ? vb_land_rune(cu.xyz) : vb_land(cu.xyz, cu.w, build_layers);
	float u = (land - build_t) / VB_FALL;            // 1 = just spawned high up, 0 = landed
	v_u = u;
	if (u > 1.0 || u <= 0.0) {
		VERTEX = vec3(0.0);                          // not spawned yet / already part of the model (zero area)
	} else {
		vec3 centre = MODEL_MATRIX[3].xyz;           // the block centre (its instance origin), world space
		vec3 d = VERTEX - centre;
		float h = vb_hash(cu.xyz + vec3(7.13, 1.7, 3.1));
		float a = (h - 0.5) * 0.9 * u;               // a slight tilt that settles to its rest orientation
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		d.xz = r * d.xz;
		NORMAL.xz = r * NORMAL.xz;
		d *= mix(0.97, 0.88, u);                     // a hair under full size: blocks read as separate stones
		VERTEX = centre + d;
		VERTEX.y += VB_DROP * u * u;                 // accelerating fall
		VERTEX.xz += (vec2(h, fract(h * 7.31)) - 0.5) * 0.05 * u;
	}
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	EMISSION = c * 0.10 * (1.0 - v_u);               // warms up a little as it arrives
}
