shader_type spatial;
// Halı ve yolluk: saçaklı uçlar, baklava desenli kenar, ortada madalyon içinde şatonun arması.
// Mesh 1 x 1 m'dir; gerçek boyu dönüşümünden okunur, desen her boyda aynı büyüklükte kalır.
render_mode cull_disabled;

uniform sampler2D emblem : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
const float FRINGE = 0.11;     // m
const float MEDAL_EVERY = 4.6; // m, yollukta madalyonların arası
varying vec2 place;
varying flat vec2 size;

void vertex() {
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	place = VERTEX.xz * size;
}

// Yumuşak kenarlı adım: `d` artıysa 1.
float on(float d, float blur) {
	return smoothstep(-blur, blur, d);
}

// `d` ile `at` arasındaki şerit.
float stripe(float d, float at, float wide, float blur) {
	return on(d - at, blur) * on(at + wide - d, blur);
}

void fragment() {
	float blur = max(fwidth(place.x) + fwidth(place.y), 0.002) * 0.5;
	vec2 left = size * 0.5 - abs(place);
	// Kısa uçlardaki saçak.
	float strand = on(0.30 - abs(fract(place.y * 13.0) - 0.5), clamp(blur * 13.0, 0.02, 0.5));
	float inner = min(left.x - FRINGE, left.y);
	bool fringe = left.x < FRINGE;

	vec3 dark = cloth * 0.42;
	vec3 color = dark;
	// Kenar bordürü.
	float along = left.y < left.x - FRINGE ? place.x : place.y;
	float lozenge = 0.075 - abs(fract(along / 0.30) - 0.5) * 0.30 - abs(inner - 0.255);
	color = mix(color, cloth * 0.72, on(inner - 0.13, blur));
	color = mix(color, thread * 0.92, on(lozenge, blur) * on(0.09 - blur, 0.02));
	color = mix(color, thread, max(stripe(inner, 0.085, 0.045, blur), stripe(inner, 0.38, 0.035, blur)));
	// Orta alan: iki tonlu baklavalar.
	float field = on(inner - 0.415, blur);
	vec2 tile = abs(fract(place / vec2(0.62, 0.62)) - 0.5);
	color = mix(color, mix(cloth * 0.90, cloth * 0.76, on(tile.x + tile.y - 0.5, blur * 1.6)), field);
	// Köşelerde çeyrek halkalar.
	float corner = length(max(vec2(0.0), left - vec2(FRINGE, 0.0) - 0.415));
	color = mix(color, dark, field * on(0.34 - corner, blur));
	color = mix(color, thread, field * stripe(corner, 0.34, 0.04, blur));

	// Madalyonlar.
	float count = max(1.0, round((size.x - 1.0) / MEDAL_EVERY));
	float gap = size.x / count;
	vec2 spot = vec2(mod(place.x + size.x * 0.5, gap) - gap * 0.5, place.y);
	float reach = min(size.y * 0.5 - 0.50, 0.95);
	float medal = length(spot) - reach;
	color = mix(color, dark, on(-medal, blur));
	color = mix(color, thread, max(stripe(-medal, 0.0, 0.05, blur), stripe(-medal, 0.09, 0.02, blur)));
	// Yollukta arma yürüyenin karşısında, halıda uzun kenardan bakana düz durur.
	vec2 facing = size.x > size.y * 2.0 ? vec2(spot.y, -spot.x) : spot;
	vec2 at = facing / (reach * 1.36) + 0.5;
	float mark = texture(emblem, at).a * step(abs(at.x - 0.5), 0.5) * step(abs(at.y - 0.5), 0.5);
	color = mix(color, thread, mark);

	ALBEDO = fringe ? thread * 0.85 : color;
	ALPHA = fringe ? strand : 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	SPECULAR = 0.08;
}
