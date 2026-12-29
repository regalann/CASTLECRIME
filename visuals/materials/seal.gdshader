shader_type spatial;
// Hazine odasının zeminindeki kakma: altın çemberler, mineli kuşakta baklavalar, ortada güneş ışınları ve şatonun arması.
// Mesh 1 x 1 m'dir; gerçek boyu dönüşümünden okunur, çizgiler her boyda aynı kalınlıktadır.
#include "pattern.gdshaderinc"

uniform sampler2D emblem : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 enamel : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 gold : source_color = vec3(0.95, 0.69, 0.24);
const float BELT = 0.44;      // m, mineli kuşağın eni
const float RAYS = 16.0;
varying vec2 place;
varying flat float radius;

void vertex() {
	radius = length(MODEL_MATRIX[0].xyz) * 0.5;
	place = VERTEX.xz * radius * 2.0;
}

void fragment() {
	float blur = max(fwidth(place.x) + fwidth(place.y), 0.002) * 0.5;
	float away = length(place);
	float in_edge = radius - away;
	float turn = atan(place.y, place.x) / TAU;
	float heart = radius * 0.46;

	// Ortadaki güneş: iki tonlu ışınlar, uçları kuşağa değer.
	float ray = abs(fract(turn * RAYS) - 0.5) * TAU * away / RAYS;
	float reach = (radius - BELT - away) / (radius - BELT - heart);
	vec3 color = mix(enamel * 0.30, enamel * 0.62, on(ray - 0.25 * TAU * away / RAYS * (2.0 - reach), blur));
	float inlay = stripe(away, heart + 0.05, 0.03, blur);

	// Kuşak: bir baklava, bir nokta.
	float belt = on(BELT - in_edge, blur);
	color = mix(color, enamel * 0.85, belt);
	float count = round(TAU * (radius - BELT * 0.5) / 0.42);
	vec2 bead = vec2((fract(turn * count) - 0.5) * TAU * away / count, in_edge - BELT * 0.5);
	inlay = max(inlay, on(0.105 - abs(bead.x) * 0.9 - abs(bead.y), blur));
	bead.x = (fract(turn * count + 0.5) - 0.5) * TAU * away / count;
	inlay = max(inlay, on(0.032 - length(bead), blur));
	inlay = max(inlay, max(stripe(in_edge, 0.0, 0.085, blur), stripe(in_edge, BELT - 0.055, 0.055, blur)));

	// Ortadaki altın sikke, armasıyla.
	vec2 at = place / (heart * 1.42) + 0.5;
	float mark = texture(emblem, at).a * step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
	inlay = max(inlay, on(heart - away, blur) * (1.0 - mark));
	color = mix(color, enamel * 0.28, on(heart - away, blur));

	// Altının üstünden ara sıra bir parıltı geçer.
	float sweep = fract((place.x + place.y) * 0.05 - TIME * 0.09);
	float gleam = smoothstep(0.045, 0.0, abs(sweep - 0.5)) * inlay;
	ALBEDO = mix(color, gold, inlay);
	EMISSION = gold * (inlay * 0.05 + gleam * 0.35);
	ROUGHNESS = mix(0.75, 0.32, inlay);
	SPECULAR = mix(0.2, 0.7, inlay);
	ALPHA = on(in_edge, blur);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
