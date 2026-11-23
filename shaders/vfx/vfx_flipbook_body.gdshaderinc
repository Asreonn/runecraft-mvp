// Toon flipbook card (third-party packs repacked by tools/vfx_packs/build_flipbooks.py; user 2026-11-22).
// Texture channels: A coverage, R core band, G light ramp, B edge / body band. Colours come from the carried
// element's palette, so one flipbook serves every element (fire burst graft on poison draws a poison burst).
// The card faces the camera (billboard keeps the node's scale) unless `ground` is set; `roll` turns the frame.
// R9 (REVIEW_8-1): uv_crop applies only when it is not the identity — single shots can never inherit a status loop's window.
#ifdef VFX_MIX
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#else
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#endif
#include "res://shaders/vfx/vfx_common.gdshaderinc"
uniform sampler2D flip : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 grid = vec2(4.0, 4.0);
uniform float frames = 16.0;
uniform bool ground = false;
uniform vec4 c_hot : source_color = vec4(1.0);
uniform vec4 c_core : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform vec4 c_mid : source_color = vec4(0.9, 0.4, 0.1, 1.0);
uniform vec4 c_body : source_color = vec4(0.6, 0.2, 0.05, 1.0);
uniform float hdr = 1.6;
uniform float alpha_mul = 1.0;
uniform float outline = 0.0;            // > 0: dark ink rim of this width (UV units) around the silhouette
uniform float erosion = 0.0;            // optional area silhouette breakup on its simulation-driven clock
uniform float sim_time = 0.0;
uniform float loop_fps = 0.0;
uniform float align_deg = 999.0;       // < 900: turn the sprite so its drawn travel direction (deg, screen, y up) follows the node's -Z on screen
varying float v_roll;          // > 0: loops on its own clock (projectile heads), progress unused
instance uniform float progress = 0.0;
instance uniform float fade = 1.0;
instance uniform float roll = 0.0;
instance uniform float mirror = 1.0;
instance uniform float loop_phase = 0.0;
instance uniform float loop_first = 0.0;
instance uniform float loop_last = -1.0;
instance uniform vec4 uv_crop = vec4(0.0, 0.0, 1.0, 1.0);

void vertex() {
	v_roll = 0.0;
	if (align_deg < 900.0) {
		vec3 fwd = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, 0.0, -1.0, 0.0))).xyz;
		if (length(fwd.xy) > 1e-4) v_roll = atan(fwd.y, fwd.x) - radians(align_deg);
	}
	if (!ground) {
		vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx.x, INV_VIEW_MATRIX[1] * sx.y, INV_VIEW_MATRIX[2] * sx.z, MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec2 q = vfx_rot(UV - 0.5, roll + v_roll) + 0.5;
	q.x = mirror > 0.0 ? q.x : 1.0 - q.x;
	if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) discard;
	float pr = loop_fps > 0.0 ? fract(sim_time * loop_fps / frames + roll * 0.37) : clamp(progress, 0.0, 0.999);
	float f = min(floor(pr * frames), frames - 1.0);
	if (loop_fps > 0.0 && loop_last >= loop_first) {
		float count = loop_last - loop_first + 1.0;
		f = loop_first + mod(floor(sim_time * loop_fps + loop_phase * count), count);
	}
	// Status loops crop their active atlas window; single shots must never inherit it
	// (take() resets the pool card, and this guard keeps identity crops a no-op).
	if (uv_crop.xy != vec2(0.0) || uv_crop.zw != vec2(1.0)) {
		q = uv_crop.xy + q * uv_crop.zw;
	}
	vec2 cell = vec2(mod(f, grid.x), floor(f / grid.x));
	vec4 t = texture(flip, (cell + clamp(q, vec2(0.004), vec2(0.996))) / grid);
	float ink = 0.0;
	if (outline > 0.0) {
		// toon ink rim: inside the shape but a neighbour sample (outline away) is outside it
		float n0 = texture(flip, (cell + clamp(q + vec2(outline, 0.0), vec2(0.004), vec2(0.996))) / grid).a;
		float n1 = texture(flip, (cell + clamp(q - vec2(outline, 0.0), vec2(0.004), vec2(0.996))) / grid).a;
		float n2 = texture(flip, (cell + clamp(q + vec2(0.0, outline), vec2(0.004), vec2(0.996))) / grid).a;
		float n3 = texture(flip, (cell + clamp(q - vec2(0.0, outline), vec2(0.004), vec2(0.996))) / grid).a;
		ink = step(0.42, t.a) * (1.0 - step(0.42, min(min(n0, n1), min(n2, n3))));
	}
#ifdef VFX_TOON
	float erosion_cut = erosion * smoothstep(0.55, 1.0, progress);
	float cov = vfx_toon(t.a, 0.42 + erosion_cut * 0.5);
	if (erosion > 0.0) {
		// Keep breakup fixed in card UVs; atlas-frame changes must not reseed it.
		cov *= vfx_toon(vfx_n(q * 1.7 + vec2(0.19, 0.43)), erosion_cut * 0.95);
	}
	float core = vfx_toon(t.r, 0.5);
	float light = vfx_toon(t.g, 0.5);
	float edge = vfx_toon(t.b, 0.45);
#else
	float cov = t.a; float core = t.r; float light = t.g; float edge = t.b;
#endif
	// body (element body) -> edge band in mid, light side in core, inner fill core -> a touch of hot
	vec3 col = mix(c_body.rgb, c_mid.rgb, edge);
	col = mix(col, c_core.rgb, light * 0.7);
	col = mix(col, mix(c_core.rgb, c_hot.rgb, 0.15), core);     // hot (near white) only as a hint: inner fill stays the element colour (VFX critic r10)
	col = mix(col, c_body.rgb * 0.6, ink);      // ink = a dark shade of the element, not black
#ifdef VFX_MIX
	ALBEDO = col;
	ALPHA = clamp(cov * fade * alpha_mul, 0.0, 1.0);
#else
	ALBEDO = vfx_keep_hue(col * hdr) * cov * fade;
	ALPHA = 1.0;
#endif
}
