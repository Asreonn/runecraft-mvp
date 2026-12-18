// Biome weather particles (scripts/world/biome_atmos.gd, asrin 2026-12-18: "kar yağma, çölde rüzgar vs efektler").
// mode 0 (fill): particles live in a box that follows the camera view and wraps around it, so the screen is always
//   covered (panning or zooming never shows an empty patch) while every particle stays anchored in the world.
//   Snow, desert dust, wind streaks, pollen and ash use this.
// mode 1 (points): particles are born at random points of a list (lava channel cells), rise and die. Embers use it.
// One value per particle stays in CUSTOM: x = random, y = life 0..1, z = size, w = phase. Births are spread over the
// lifetime by the emitter itself (explosiveness 0); `preprocess` fills the screen before the first frame.
shader_type particles;
render_mode disable_velocity, disable_force;

uniform int mode = 0;
uniform vec3 box_center = vec3(0.0);
uniform vec3 box_half = vec3(10.0, 4.0, 10.0);   // half size along (box_right, y, box_fwd)
uniform vec2 box_right = vec2(1.0, 0.0);           // world xz of the view's right axis
uniform vec2 box_fwd = vec2(0.0, 1.0);             // world xz of the view's ground-forward axis
uniform float y_floor = 0.0;                       // bottom of the box in world y
uniform vec3 velocity = vec3(0.0, -1.0, 0.0);      // world units per second
uniform float vel_jitter = 0.25;                   // per particle speed spread (fraction)
uniform float sway = 0.3;                          // side wobble amplitude (units)
uniform float sway_freq = 0.6;
uniform float gust = 0.0;                          // speed pulses rolling along the wind
uniform vec2 size_range = vec2(0.06, 0.1);
uniform float size_mul = 1.0;                      // zoom compensation from biome_atmos.gd
uniform float spin = 1.5;                          // radians per second (cubes, flakes)
uniform bool align_velocity = false;               // streaks: the mesh's Y axis follows the velocity
uniform vec4 color_a : source_color = vec4(1.0);
uniform vec4 color_b : source_color = vec4(1.0);
uniform vec4 color_end : source_color = vec4(1.0); // mode 1: colour at the end of life (embers cool down)
uniform float fade = 0.15;                         // fraction of life spent fading in and out
uniform float flicker = 0.0;                       // alpha flicker (embers)
uniform sampler2D points : filter_nearest, repeat_disable;   // mode 1: RGBAF texels, xyz = world point
uniform int point_count = 0;
uniform vec2 point_spread = vec2(0.45, 0.25);      // mode 1: random offset across xz / up

uint hash_u(uint x) {
	x ^= x >> 16u; x *= 0x7feb352du; x ^= x >> 15u; x *= 0x846ca68bu; x ^= x >> 16u;
	return x;
}
float rnd(inout uint s) {
	s = hash_u(s + 0x9e3779b9u);
	return float(s & 0x00ffffffu) / 16777216.0;
}

vec3 to_box(vec3 w) {
	vec3 d = w - box_center;
	return vec3(dot(d.xz, box_right), d.y, dot(d.xz, box_fwd));
}
vec3 from_box(vec3 l) {
	vec2 xz = box_center.xz + box_right * l.x + box_fwd * l.z;
	return vec3(xz.x, box_center.y + l.y, xz.y);
}

mat3 spin_basis(float a, float b, float s) {
	float ca = cos(a), sa = sin(a), cb = cos(b), sb = sin(b);
	mat3 ry = mat3(vec3(ca, 0.0, -sa), vec3(0.0, 1.0, 0.0), vec3(sa, 0.0, ca));
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cb, sb), vec3(0.0, -sb, cb));
	return ry * rx * s;
}

void start() {
	uint s = hash_u(uint(INDEX) * 7919u + RANDOM_SEED + uint(NUMBER) * 104729u);
	float r0 = rnd(s);
	CUSTOM = vec4(r0, 0.0, mix(size_range.x, size_range.y, rnd(s)), rnd(s) * 6.283185);
	vec3 pos;
	if (mode == 1 && point_count > 0) {
		int k = min(int(rnd(s) * float(point_count)), point_count - 1);
		ivec2 ts = textureSize(points, 0);
		vec3 base = texelFetch(points, ivec2(k % ts.x, k / ts.x), 0).xyz;
		pos = base + vec3((rnd(s) - 0.5) * 2.0 * point_spread.x, rnd(s) * point_spread.y, (rnd(s) - 0.5) * 2.0 * point_spread.x);
	} else {
		pos = from_box(vec3((rnd(s) * 2.0 - 1.0) * box_half.x, (rnd(s) * 2.0 - 1.0) * box_half.y, (rnd(s) * 2.0 - 1.0) * box_half.z));
	}
	if (mode == 1 && point_count == 0) pos.y = -1000.0;
	TRANSFORM = mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(pos, 1.0));
	VELOCITY = velocity * (1.0 + (rnd(s) - 0.5) * 2.0 * vel_jitter);
	COLOR = mix(color_a, color_b, rnd(s));
}

void process() {
	CUSTOM.y += DELTA / max(LIFETIME, 0.001);
	float life = CUSTOM.y;
	vec3 pos = TRANSFORM[3].xyz;
	float ph = CUSTOM.w;
	float g = 1.0;
	if (gust > 0.0) {
		float wave = sin(TIME * 0.9 - dot(pos.xz, normalize(velocity.xz + vec2(1e-4))) * 0.21 + ph * 0.15);
		g = 1.0 + gust * max(0.0, wave * 1.6 - 0.35);
	}
	vec3 v = VELOCITY * vec3(g, 1.0, g);
	// side wobble (flakes flutter, motes drift)
	vec2 side = vec2(-v.z, v.x);
	side = length(side) > 1e-4 ? normalize(side) : vec2(1.0, 0.0);
	float w = cos(TIME * sway_freq * 6.283185 * (0.7 + CUSTOM.x * 0.6) + ph);
	vec3 wob = vec3(side.x, 0.0, side.y) * w * sway * sway_freq * 6.283185;
	pos += (v + wob) * DELTA;
	if (mode == 0) {
		vec3 l = to_box(pos);
		l.x = mod(l.x + box_half.x, 2.0 * box_half.x) - box_half.x;
		l.y = mod(l.y + box_half.y, 2.0 * box_half.y) - box_half.y;
		l.z = mod(l.z + box_half.z, 2.0 * box_half.z) - box_half.z;
		pos = from_box(l);
	}
	float sz = CUSTOM.z * size_mul;
	// fade in and out over life; fill particles restart at a new random place after `LIFETIME`
	float a = smoothstep(0.0, fade, life) * (1.0 - smoothstep(1.0 - fade, 1.0, life));
	if (flicker > 0.0) a *= 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 17.0 + ph * 5.0));
	mat3 b;
	if (align_velocity) {
		vec3 y = normalize(v + vec3(0.0, 1e-4, 0.0));
		vec3 x = normalize(cross(y, vec3(0.0, 1.0, 0.0)) + vec3(1e-4, 0.0, 0.0));
		vec3 z = cross(x, y);
		b = mat3(x * sz, y * sz, z * sz);
	} else {
		b = spin_basis(ph + TIME * spin * (0.5 + CUSTOM.x), ph * 1.7 + TIME * spin * 0.6, sz);
	}
	vec4 col = mix(color_a, color_b, CUSTOM.x);
	if (mode == 1) col = mix(col, color_end, smoothstep(0.25, 1.0, life));
	COLOR = vec4(col.rgb, col.a * a);
	// shrink with alpha too: opaque-looking particles never pop
	TRANSFORM = mat4(vec4(b[0] * mix(0.35, 1.0, a), 0.0), vec4(b[1] * mix(0.35, 1.0, a), 0.0), vec4(b[2] * mix(0.35, 1.0, a), 0.0), vec4(pos, 1.0));
	if (life >= 1.0) ACTIVE = false;
}
