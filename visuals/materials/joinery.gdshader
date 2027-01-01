shader_type spatial;
// Ahşap mobilya: kendi renginde, cilasında ve ışığında kalır, tahtalarının damarı görünür.
#include "joinery.gdshaderinc"
#include "native.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear, repeat_enable;
uniform sampler2D finish : filter_linear, repeat_enable; // yeşil: pürüz, mavi: metal
uniform sampler2D glow : source_color, filter_linear, repeat_enable;
uniform vec3 stain : source_color = vec3(1.0);               // tahtaya sürülen boya
uniform float stained : hint_range(0.0, 1.0) = 0.0;          // ne kadar örtücü; 0 çıplak tahta

const float WOOD_LIGHT = 0.30; // çıplak tahtanın ortalama ışığı

void fragment() {
	vec4 shine = texture(finish, UV);
	vec3 color = grained(texture(atlas, UV).rgb, UV);
	float strip = floor(UV.x * STRIPS);
	if (UV.y > PICTURES && strip >= WOOD && strip < WOOD + 3.0) {
		vec3 bare = linear_color(color);
		color = native(mix(bare, linear_color(stain) * dot(bare, vec3(0.3, 0.55, 0.15)) / WOOD_LIGHT, stained));
	}
	ALBEDO = color;
	ROUGHNESS = shine.g;
	METALLIC = shine.b;
	SPECULAR = sheen(UV, shine.g);
	EMISSION = texture(glow, UV).rgb;
}
