shader_type spatial;
// Odanın ortasına serilen (assets/_build/floor_works.py): kırmızısı şatonun halı rengi, moru ip rengidir. Yakından bakınca
// bezinin dokuması, taşının beneği, demirinin çiziği, tahtasının damarı görünür.
#include "joinery.gdshaderinc"
#include "dyed.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable; // yeşil: pürüz, mavi: metal
uniform vec3 stone : source_color = vec3(1.0);  // şatonun taşı

const int IRON = 5;
const int MARBLE = 6;
const int STONE = 7;
const int CREAM = 9;

void fragment() {
	vec4 shine = texture(finish, UV);
	vec3 color = dyed(grained(texture(atlas, UV).rgb, UV), UV.x);
	int strip = int(UV.x * RAMPS);
	float fine = smoothstep(0.012, 0.002, length(fwidth(spot)));
	float rough = shine.g;
	if (strip == STONE || strip == MARBLE) {
		color = dot(color, vec3(0.3, 0.55, 0.15)) * vec3(1.10, 1.0, 0.86) * stone;
	}
	if (fine > 0.0) {
		if (strip == CREAM || strip == RED) {
			vec2 yarn = spot.xz * 520.0;
			color *= 1.0 + 0.07 * fine * sin(yarn.x) * sin(yarn.y);
		} else if (strip == STONE || strip == MARBLE) {
			color *= 1.0 + fine * ((noise(vec3(spot.xz * 38.0, 3.0)) - 0.5) * 0.16 + (noise(vec3(spot.xz * 130.0, 9.0)) - 0.5) * 0.12);
		} else if (strip == IRON) {
			float scratch = noise(vec3(spot.x * 9.0 + spot.z * 60.0, spot.z * 7.0 - spot.x * 5.0, 1.0));
			color *= 1.0 + 0.20 * fine * (scratch - 0.5);
			rough += 0.18 * (scratch - 0.5);
		}
	}
	ALBEDO = whole(color, vec3(0.1));
	ROUGHNESS = rough < 2.0 ? rough : 1.0;
	METALLIC = shine.b;
	SPECULAR = sheen(UV, shine.g);
}
