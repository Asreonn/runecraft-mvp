// The same local displacement is applied before the sun projection.
// The instance origin supplies phase, local height anchors the base.
vec3 wind_vertex(vec3 p, vec2 at, float seconds, float amplitude) {
	float t = seconds * 1.3 + at.x * 0.37 + at.y * 0.23;
	float bend = amplitude * max(p.y, 0.0);
	p.x += (sin(t) * 0.7 + sin(t * 2.3 + 1.7) * 0.3) * bend;
	p.z += sin(t * 0.8 + 0.9) * 0.4 * bend;
	return p;
}
