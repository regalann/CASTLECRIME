shader_type spatial;
// Örgü kilim: kenardan ortaya doğru dolanan örgü sıraları, gövdenin dışında ip saçak. Modelin kendi üst yüzünü izler, dokusu yoktur.
uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
uniform vec3 accent : source_color = vec3(1.0, 0.82, 0.86);
// Kilimin yarı eni ile yarı boyu ve köşesinin yarıçapı (m).
instance uniform vec3 shape = vec3(1.2, 0.8, 0.5);

const float ROW = 0.082;   // m, bir örgü sırasının eni
const float KNOT = 0.095;  // m, bir ilmeğin boyu

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 q = abs(place.xz) - (shape.xy - shape.z);
	float inside = shape.z - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0);
	bool fringe = inside < -0.01;
	float row = max(inside, 0.0) / ROW;
	float ring = floor(row);
	float across = fract(row) - 0.5;
	// Sıra boyunca gidilen yol; her sıraya tam sayıda ilmek sığar.
	vec2 left = max(shape.xy - (ring + 0.5) * ROW, vec2(0.02));
	float knots = max(round(6.2832 * length(left) * 0.7071 / KNOT), 3.0);
	float along = atan(place.z / left.y, place.x / left.x) / 6.2832 * knots;
	// Sıranın iki yarısının ilmekleri birbirine doğru yatar.
	float knot = fract(along + abs(across) * 0.9 + ring * 0.5) - 0.5;
	float detail = clamp(1.4 - (fwidth(place.x) + fwidth(place.z)) / ROW * 2.0, 0.0, 1.0);
	float puffed = (1.0 - 0.55 * smoothstep(0.30, 0.50, abs(across))) * (1.0 - 0.40 * smoothstep(0.28, 0.50, abs(knot)));

	int turn = int(ring) % 6;
	vec3 color = turn == 0 || turn == 3 ? cloth * 0.55 : turn == 1 ? thread : turn == 4 ? accent : cloth;
	ALBEDO = fringe ? thread * 0.9 : color * mix(0.78, puffed, detail);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
