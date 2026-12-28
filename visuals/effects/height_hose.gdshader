shader_type spatial;
// Boy aktarımı: iki arkadaşın arasında sallanan hortum. İçinden geçen boğumlar verenden alana akar.
// Mesh, boyu 1 olan bir silindirdir; tepe noktaları burada eğriye oturtulur.
render_mode unshaded, shadows_disabled, world_vertex_coords;

uniform vec3 from_point;
uniform vec3 to_point;
uniform vec3 color_from : source_color = vec3(0.25, 0.85, 0.95);
uniform vec3 color_to : source_color = vec3(1.0, 0.82, 0.25);
// 0 kapalı, 1 açık; açılırken alana doğru uzar.
uniform float reach : hint_range(0.0, 1.0) = 1.0;
uniform float radius = 0.035;
varying float along;
varying float bulge;

vec3 curve(float t) {
	float span = distance(from_point, to_point);
	vec3 middle = mix(from_point, to_point, 0.5) + vec3(0.0, 0.22 + span * 0.16 + sin(TIME * 5.0) * 0.05, 0.0);
	return mix(mix(from_point, middle, t), mix(middle, to_point, t), t);
}

void vertex() {
	// Silindirin yan yüzü dokunun yalnızca üst yarısını kullanır.
	float v = UV.y * 2.0;
	along = v * reach;
	vec3 at = curve(along);
	vec3 forward = normalize(curve(along + 0.01) - curve(along - 0.01));
	vec3 side = normalize(cross(forward, vec3(0.0, 1.0, 0.001)));
	vec3 up = cross(side, forward);
	bulge = pow(0.5 + 0.5 * sin(along * 15.0 - TIME * 11.0), 3.0);
	float ends = smoothstep(0.0, 0.08, v) * smoothstep(1.0, 0.92, v);
	float angle = UV.x * TAU;
	float r = radius * mix(0.35, 1.0, ends) * (1.0 + bulge * 1.9);
	NORMAL = side * cos(angle) + up * sin(angle);
	VERTEX = at + NORMAL * r;
}

void fragment() {
	float rim = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	vec3 color = mix(color_from, color_to, along);
	ALBEDO = color * (0.62 + bulge * 0.55) + vec3(0.18) * smoothstep(0.45, 0.0, rim);
}
