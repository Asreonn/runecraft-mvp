shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 body_color : source_color;
uniform vec4 hot_color : source_color;
void fragment(){
	ALBEDO = UV.x > 0.8 ? hot_color.rgb : body_color.rgb * (UV.x > 0.4 ? 1.0 : 0.48);
}
