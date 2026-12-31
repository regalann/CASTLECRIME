shader_type spatial;
// Mobilyanın mavi kumaşı şatonun rengine boyanır; tahtası, yastığı, çarşafı ve pirinç çivisi kendi renginde ve parlaklığında kalır.
#include "joinery.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D finish : filter_linear_mipmap, repeat_disable; // yeşil: pürüz, mavi: metal
uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);

void fragment() {
	vec3 own = texture(atlas, UV).rgb;
	float blue = smoothstep(0.06, 0.20, own.b - own.r);
	float light = dot(own, vec3(0.299, 0.587, 0.114));
	vec3 dyed = cloth * (0.26 + light * 1.75) + max(light - 0.52, 0.0) * 0.5; // biye ve düğme kumaştan açık durur
	ALBEDO = mix(grained(own, UV), dyed, blue);
	vec4 shine = texture(finish, UV);
	ROUGHNESS = mix(shine.g, 1.0, blue);
	METALLIC = shine.b * (1.0 - blue);
	SPECULAR = mix(0.5, 0.12, blue);
}
