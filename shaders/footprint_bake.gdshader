// Pre-rendered footprint stamp (scripts/world/footprints.gd, tools/model_perf): drawn ONLY inside
// scripts/world/baked_shadows.gd's one-shot top-down viewport, white where the caster's pre-flattened sun shadow is.
// One quad per static caster replaces drawing its whole mesh with shaders/shadow_bake.gdshader.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform sampler2D atlas : filter_linear, repeat_disable;

varying vec2 atlas_uv;

void vertex() {
	atlas_uv = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;     // MultiMesh custom data = atlas rectangle
}

void fragment() {
	if (texture(atlas, atlas_uv).r < 0.5) discard;
	ALBEDO = vec3(1.0);
}
