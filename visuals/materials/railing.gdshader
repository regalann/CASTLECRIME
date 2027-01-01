shader_type spatial;
// Balkonların ve merdivenlerin korkuluğu (assets/_build/railings.py): taşı şatonun taşı, kırmızısı kumaşı, moru ipi olur;
// tahtasında damar görünür, alevi ve iksiri kendi ışığını verir.
#include "joinery.gdshaderinc"
#include "dyed.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable; // yeşil: pürüz, mavi: metal
uniform sampler2D glow : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 stone : source_color = vec3(1.0);  // şatonun taşı
uniform float light : hint_range(0.0, 2.0) = 0.55;

const int STONE = 7;

void fragment() {
	vec4 shine = texture(finish, UV);
	vec3 color = dyed(grained(texture(atlas, UV).rgb, UV), UV.x);
	if (int(UV.x * RAMPS) == STONE) {
		float fine = smoothstep(0.012, 0.002, length(fwidth(spot)));
		color = dot(color, vec3(0.3, 0.55, 0.15)) * vec3(1.10, 1.0, 0.86) * stone;
		color *= 1.0 + fine * ((noise(spot * 38.0) - 0.5) * 0.16 + (noise(spot * 130.0) - 0.5) * 0.12);
	}
	ALBEDO = whole(color, vec3(0.1));
	ROUGHNESS = shine.g;
	METALLIC = shine.b;
	SPECULAR = sheen(UV, shine.g);
	EMISSION = texture(glow, UV).rgb * light;
}
