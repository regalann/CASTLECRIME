// treasure.png'nin kırmızı şeridi şatonun kumaşına, mor şeridi ip rengine boyanır; kalanı kendi renginde durur.

uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);

const float STRIPS = 32.0;
const int RED = 15;
const int PURPLE = 24;
// Şeridin ortasının parlaklığı: orada boya tam kendi rengidir.
const float RED_AT = 0.60;
const float PURPLE_AT = 0.39;

vec3 dyed(vec3 base, float across) {
	int strip = int(across * STRIPS);
	float bright = max(base.r, base.b);
	if (strip == RED) {
		return cloth * (0.25 + 0.75 * bright / RED_AT);
	}
	if (strip == PURPLE) {
		return thread * (0.25 + 0.75 * bright / PURPLE_AT);
	}
	return base;
}
