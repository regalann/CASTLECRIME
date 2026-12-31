shader_type spatial;
// Şatonun renklerini giyen küçük eşya: treasure.png'nin kırmızı şeridi kumaş, mor şeridi ip rengine boyanır, kalanı kendi
// renginde ve cilasında durur (assets/_build/pegs.py).

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable; // yeşil: pürüz, mavi: metal
uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);

const float STRIPS = 32.0;
const int RED = 15;
const int PURPLE = 24;
// Şeridin ortasının parlaklığı: orada boya tam kendi rengidir.
const float RED_AT = 0.60;
const float PURPLE_AT = 0.39;

void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	vec4 shine = texture(finish, UV);
	int strip = int(UV.x * STRIPS);
	float bright = max(base.r, base.b);
	if (strip == RED) {
		base = cloth * (0.25 + 0.75 * bright / RED_AT);
	} else if (strip == PURPLE) {
		base = thread * (0.25 + 0.75 * bright / PURPLE_AT);
	}
	ALBEDO = base;
	ROUGHNESS = shine.g;
	METALLIC = shine.b;
}
