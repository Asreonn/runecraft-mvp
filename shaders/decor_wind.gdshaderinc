// The same local displacement is applied before the sun projection.
// The instance origin supplies phase, local height anchors the base.
// Biome wind (scripts/world/biome_atmos.gd, 2026-12-18): global rc_wind = (world dir x, world dir z, amplitude
// multiplier, gust strength). The default (1, 0, 1, 0) gives exactly the old bend: along +x, a little along z.
global uniform vec4 rc_wind;

vec3 wind_vertex(vec3 p, vec2 at, float seconds, float amplitude, mat3 basis) {
	float t = seconds * 1.3 + at.x * 0.37 + at.y * 0.23;
	vec2 wdir = rc_wind.xy;
	// gusts roll across the map along the wind: a slow wave in world space, never negative
	float gust = 1.0 + rc_wind.w * max(0.0, sin(seconds * 0.9 - dot(at, wdir) * 0.21) * 1.6 - 0.35);
	float bend = amplitude * rc_wind.z * gust * max(p.y, 0.0);
	// world wind direction in the instance's local space (props are quarter-turned)
	vec3 lx = transpose(basis) * vec3(wdir.x, 0.0, wdir.y);
	vec2 along = normalize(lx.xz + vec2(1e-5, 0.0));
	vec2 perp = vec2(-along.y, along.x);
	float a = (sin(t) * 0.7 + sin(t * 2.3 + 1.7) * 0.3) + rc_wind.w * 0.6 * (gust - 1.0);
	float b = sin(t * 0.8 + 0.9) * 0.4;
	p.xz += (along * a + perp * b) * bend;
	return p;
}
