shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

varying vec3 ink;
void vertex() {
	vec3 hue = INSTANCE_CUSTOM.rgb;
	float band = UV.x;
	ink = band > 0.91 ? mix(hue,vec3(1.0),0.93) :
		(band > 0.65 ? mix(hue,vec3(1.0),0.47) :
		(band > 0.39 ? hue : hue * (band > 0.2 ? 0.83 : 0.58)));
	if (band < 0.0) {
		ink = vec3(0.18,0.09,0.13) + (-band)*vec3(0.84,0.42,0.38);
	}
	if (!OUTPUT_IS_SRGB) { ink = pow(ink,vec3(2.2)); }
	if (band > 0.9) { ink *= 1.65; }
	vec3 axis = vec3(UV2.x,UV.y,UV2.y);
	VERTEX = mix(axis,VERTEX,INSTANCE_CUSTOM.a);
}
void fragment() {
	ALBEDO = ink;
}
