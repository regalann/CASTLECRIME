shader_type spatial;
// Avizenin gövdesi: kendi lambası yarım metre altındadır, boyasını yakıp bembeyaz ederdi. Işığa yakın ve dönük yüzler o
// kadar koyulur, üstü ve yanları kendi renginde kalır.
#include "joinery.gdshaderinc"
#include "native.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear, repeat_enable;
uniform sampler2D finish : filter_linear, repeat_enable; // yeşil: pürüz, mavi: metal
uniform sampler2D glow : source_color, filter_linear, repeat_enable;
uniform vec3 lamp = vec3(0.0, -1.45, 0.0);               // modelin eksenlerinde

const float TAMED = 1.25; // lambanın boyayı en çok ne kadar açacağı: büyüdükçe söner

void fragment() {
	vec4 shine = texture(finish, UV);
	vec3 way = lamp - spot;
	float near = length(way);
	float burn = max(dot(normalize(spot_normal), way / near), 0.0) / (near * near + 0.05);
	ALBEDO = native(linear_color(grained(texture(atlas, UV).rgb, UV)) / (1.0 + TAMED * burn));
	ROUGHNESS = shine.g;
	METALLIC = shine.b;
	SPECULAR = sheen(UV, shine.g);
	EMISSION = texture(glow, UV).rgb;
}
