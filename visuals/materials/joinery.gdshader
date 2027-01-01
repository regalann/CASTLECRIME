shader_type spatial;
// Ahşap mobilya: kendi renginde, cilasında ve ışığında kalır, tahtalarının damarı görünür.
#include "joinery.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable; // yeşil: pürüz, mavi: metal
uniform sampler2D glow : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec4 shine = texture(finish, UV);
	ALBEDO = grained(texture(atlas, UV).rgb, UV);
	ROUGHNESS = shine.g;
	METALLIC = shine.b;
	SPECULAR = sheen(UV, shine.g);
	EMISSION = texture(glow, UV).rgb;
}
