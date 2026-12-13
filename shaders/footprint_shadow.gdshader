// Pre-rendered sun shadow of a moving thing (tower body, enemy) in baked shadow mode: one quad on its base plane
// textured with the footprint tools/model_perf flattened offline (scripts/world/footprints.gd). Same look and stencil
// as shaders/planar_shadow.gdshader, which drew every part of the model again instead.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, 1;

uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float strength = 0.5;
instance uniform vec4 fp_uv = vec4(-1.0);      // single quads (RenderingServer instance); MultiMesh uses custom data

varying vec2 atlas_uv;

void vertex() {
	vec4 r = fp_uv.x >= 0.0 ? fp_uv : INSTANCE_CUSTOM;
	atlas_uv = r.xy + UV * r.zw;
}

void fragment() {
	if (strength <= 0.0 || texture(atlas, atlas_uv).r < 0.5) discard;
	ALBEDO = vec3(0.006, 0.01, 0.03);              // linear: near-black cool shade (planar_shadow.gdshader)
	ALPHA = strength;
}
