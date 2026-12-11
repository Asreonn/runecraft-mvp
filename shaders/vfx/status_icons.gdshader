// Overhead status badges (Claude 2026-11-26, user: "düşman üstü ikonları geliştirip polish edelim, aynı anda birden
// fazla ikon gözükebilsin, daha iyi dursun, görünürlük"). ONE screen-constant quad per afflicted enemy draws up to four
// round badges in a row above the head: soft drop shadow, dark ink rim, element-coloured duration ring (drains
// clockwise from the top), dark element plate, bright Penpot icon from a runtime atlas. Slot 0 (highest priority) is
// drawn on top. Pop on onset, bounce + white flash on its DoT tick, shrink in the last 0.25 s. All timing runs on the
// VFX kit clock (ic_time) so pause / 3x stay in phase with the status skin. Driven by scripts/vfx/status_skin.gd.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float ic_time = 0.0;
uniform float atlas_cols = 4.0;
uniform float atlas_rows = 3.0;
uniform float cell_fill = 0.75;      // icon area inside an atlas cell (48 px icon in a 64 px cell)
uniform float badge_px = 28.0;       // badge diameter at 1080p
uniform float step_px = 25.0;        // centre spacing (badges overlap slightly)
uniform float lift_px = 17.0;        // row centre above the anchor point
// Zoom LOD (quality pass 2026-11-27, contract §7): 0 = near (full row), 1 = far zoom. A continuous function of the
// camera size (scripts/vfx/status_skin.gd set_zoom), so there is no threshold flicker: badges shrink to FAR_SCALE and
// the row fades from 4 down to FAR_SLOTS slots — the highest-priority statuses always stay. A focused enemy (boss,
// the selected / inspected one) ignores it.
uniform float far_lod = 0.0;
const float FAR_SCALE = 0.68;
const float FAR_SLOTS = 2.0;

instance uniform float ic_count = 0.0;
instance uniform vec4 ic_icon = vec4(0.0);      // atlas cell per slot
instance uniform vec4 ic_tint0 : source_color = vec4(1.0);
instance uniform vec4 ic_tint1 : source_color = vec4(1.0);
instance uniform vec4 ic_tint2 : source_color = vec4(1.0);
instance uniform vec4 ic_tint3 : source_color = vec4(1.0);
instance uniform vec4 ic_onset = vec4(-100.0);  // kit time the status appeared
instance uniform vec4 ic_tick = vec4(-100.0);   // kit time of its last DoT tick
instance uniform vec4 ic_end = vec4(0.0);       // kit time it runs out
instance uniform vec4 ic_total = vec4(0.0);     // its full duration (0 = untimed: full ring, no shrink)
instance uniform float ic_focus = 0.0;          // 1 = boss / selected: always the full row

varying vec2 px;
varying float v_kp;      // badge scale (zoom LOD)
varying float v_slots;   // visible slots (continuous)

float lod_f() {
	return clamp(far_lod, 0.0, 1.0) * (1.0 - clamp(ic_focus, 0.0, 1.0));
}

const float PULSE = 0.30;

void vertex() {
	float f = lod_f();
	v_kp = mix(1.0, FAR_SCALE, f);
	v_slots = mix(4.0, FAR_SLOTS, f);
	vec2 half_px = vec2(step_px * 1.5 + badge_px * 0.8, badge_px * 0.8) * v_kp;
	px = VERTEX.xy * 2.0 * half_px;                       // QuadMesh 1×1: VERTEX.xy in [-0.5, 0.5]
	// offset in VIEW space (y always up, whatever the backend's clip-space flip): one screen pixel at the anchor's
	// depth is 2·w / (|P11|·viewport height) view units, for perspective (w = -z) and orthographic (w = 1) alike.
	vec4 view = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float w = (PROJECTION_MATRIX * view).w;
	float unit = 2.0 * w / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * (VIEWPORT_SIZE.y / 1080.0);
	view.xy += (px + vec2(0.0, lift_px * v_kp)) * unit;
	POSITION = PROJECTION_MATRIX * view;
}

float back_out(float x) {
	float c = 2.2;
	float t = x - 1.0;
	return 1.0 + (c + 1.0) * t * t * t + c * t * t;
}

// straight-alpha "over": src on top of acc (acc premultiplied)
void over(inout vec4 acc, vec3 rgb, float a) {
	acc.rgb = rgb * a + acc.rgb * (1.0 - a);
	acc.a = a + acc.a * (1.0 - a);
}

void badge(inout vec4 acc, vec2 c, float cell, vec4 tint, float onset, float tick, float end_t, float total) {
	float age = max(ic_time - onset, 0.0);
	float s = back_out(clamp(age / 0.22, 0.0, 1.0)) * 0.6 + 0.4;
	if (age >= 0.22) s = 1.0;
	float k = clamp(1.0 - (ic_time - tick) / PULSE, 0.0, 1.0);
	k = k * k;
	s *= 1.0 + 0.32 * k;
	float frac = 1.0;
	if (total > 0.0) {
		float rem = end_t - ic_time;
		frac = clamp(rem / total, 0.0, 1.0);
		s *= mix(0.35, 1.0, smoothstep(0.0, 0.25, rem));
	}
	float r = badge_px * 0.5 * s * v_kp;
	vec2 q = (px - c) / r;                                // unit disc
	float d = length(q);
	float aa = max(fwidth(d), 1e-4) * 1.2;
	// soft drop shadow
	float sd = length((px - c - vec2(0.0, -2.0 * v_kp)) / r);
	over(acc, vec3(0.0), 0.38 * tint.a * (1.0 - smoothstep(0.92, 1.18, sd)));
	float disc = 1.0 - smoothstep(1.0 - aa, 1.0, d);
	vec3 ink = vec3(0.07, 0.055, 0.05);
	vec3 bright = mix(tint.rgb, vec3(1.0), 0.30);
	// duration ring: angle measured clockwise from 12 o'clock
	float ang = fract(atan(q.x, q.y) / (2.0 * PI) + 1.0);
	float ring_in = 1.0 - smoothstep(0.84 - aa, 0.84, d);
	float ring_core = smoothstep(0.66 - aa, 0.66, d) * ring_in;
	float lit = 1.0 - smoothstep(frac - 0.004, frac + 0.004, ang);
	// colours are linear here: small factors stay dark on screen
	vec3 ring = mix(ink + tint.rgb * 0.10, bright, lit);
	// plate: dark element tone with a light top for volume
	vec3 plate = (ink + tint.rgb * 0.06) * (1.0 + 0.45 * clamp(q.y, 0.0, 1.0));
	vec3 rgb = ink;
	rgb = mix(rgb, ring, ring_core);
	rgb = mix(rgb, plate, 1.0 - smoothstep(0.66 - aa, 0.66, d));
	// icon
	vec2 iuv = q * 0.5 / 0.62 + 0.5;
	iuv.y = 1.0 - iuv.y;
	vec2 cuv = (vec2(mod(cell, atlas_cols), floor(cell / atlas_cols)) + 0.5 + (iuv - 0.5) * cell_fill) / vec2(atlas_cols, atlas_rows);
	float inside = step(0.0, iuv.x) * step(iuv.x, 1.0) * step(0.0, iuv.y) * step(iuv.y, 1.0);
	float ia = texture(atlas, cuv).a * inside;
	rgb = mix(rgb, mix(bright, vec3(1.0), 0.15), ia);
	// tick: the plate floods with the saturated element tone, the icon and ring go white-hot
	float plate_m = 1.0 - smoothstep(0.66 - aa, 0.66, d);
	rgb = mix(rgb, tint.rgb * 0.55, 0.85 * k * plate_m * (1.0 - ia));
	rgb = mix(rgb, vec3(1.0), 0.8 * k * max(ia, ring_core));
	over(acc, rgb, disc * tint.a);
}

void fragment() {
	vec4 acc = vec4(0.0);
	float n = floor(ic_count + 0.5);
	float shown = min(n, v_slots);                        // continuous: the row re-centres smoothly while it fades
	float st = step_px * v_kp;
	float x0 = -0.5 * (shown - 1.0) * st;
	vec4 a = clamp(vec4(v_slots) - vec4(0.0, 1.0, 2.0, 3.0), 0.0, 1.0);   // per-slot fade (slot 0 never fades)
	if (n > 3.5 && a.w > 0.0) badge(acc, vec2(x0 + 3.0 * st, 0.0), ic_icon.w, ic_tint3 * vec4(1.0, 1.0, 1.0, a.w), ic_onset.w, ic_tick.w, ic_end.w, ic_total.w);
	if (n > 2.5 && a.z > 0.0) badge(acc, vec2(x0 + 2.0 * st, 0.0), ic_icon.z, ic_tint2 * vec4(1.0, 1.0, 1.0, a.z), ic_onset.z, ic_tick.z, ic_end.z, ic_total.z);
	if (n > 1.5 && a.y > 0.0) badge(acc, vec2(x0 + 1.0 * st, 0.0), ic_icon.y, ic_tint1 * vec4(1.0, 1.0, 1.0, a.y), ic_onset.y, ic_tick.y, ic_end.y, ic_total.y);
	if (n > 0.5) badge(acc, vec2(x0, 0.0), ic_icon.x, ic_tint0, ic_onset.x, ic_tick.x, ic_end.x, ic_total.x);
	if (acc.a < 0.004) discard;
	ALBEDO = acc.rgb / acc.a;
	ALPHA = acc.a;
}
