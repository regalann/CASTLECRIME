shader_type spatial;
// Şatonun renklerini giyen küçük eşya (assets/_build/pegs.py): kırmızısı kumaş, moru ip olur, kalanı kendi renginde ve
// cilasında durur.

#include "dyed.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable; // yeşil: pürüz, mavi: metal

void fragment() {
	vec4 shine = texture(finish, UV);
	ALBEDO = dyed(texture(atlas, UV).rgb, UV.x);
	ROUGHNESS = shine.g;
	METALLIC = shine.b;
}
