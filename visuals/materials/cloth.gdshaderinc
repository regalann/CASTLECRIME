// Duvar flamalarının ve sancaklı sütunun kumaşı. Atlastaki kırmızıyı şatonun rengine çevirir, ortasına şatonun armasını basar;
// çubuğu, şeridi ve püskülleri kendi renginde ve parlaklığında kalır (assets/_build/heraldry.py).
// Alt ucu serbesttir, hafifçe dalgalanır. `STILL` tanımlıysa kıpırdamaz: köşesi TIME ile oynayan parça yakınındaki ışıkların
// gölgesini her karede baştan çizdirir, sütunun sancağı ise sütunla tek parçadır.

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable; // yeşil: pürüz, mavi: metal
uniform sampler2D emblem : filter_linear_mipmap, repeat_disable;
uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
// Armanın eni ve ortasının yüksekliği, modelin kendi eksenlerinde (m).
uniform float emblem_size = 0.86;
uniform float emblem_at = 1.90;
const float TOP = 2.98;
uniform float sway = 0.07;    // m
varying vec2 place;

void vertex() {
	place = VERTEX.xy;
#ifndef STILL
	float loose = clamp((TOP - VERTEX.y) / TOP, 0.0, 1.0);
	float phase = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.0, 2.9));
	VERTEX.z += (sin(TIME * 1.1 + phase + VERTEX.x * 1.8) + 1.0) * 0.5 * sway * loose * loose;
#endif
}

void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	// Altın da sıcaktır ama yeşili mavisinden çoktur.
	float high = max(base.r, 0.001);
	float dyed = smoothstep(0.35, 0.60, (base.r - max(base.g, base.b)) / high) * (1.0 - smoothstep(0.10, 0.25, (base.g - base.b) / high));
	vec2 spot = vec2(place.x, emblem_at - place.y) / emblem_size + 0.5;
	float mark = texture(emblem, spot).a * step(abs(spot.x - 0.5), 0.5) * step(abs(spot.y - 0.5), 0.5);
	ALBEDO = mix(base, mix(cloth, thread, mark) * (0.25 + high * high * 0.95), dyed);
	vec4 shine = texture(finish, UV);
	ROUGHNESS = mix(shine.g, 1.0, dyed);
	METALLIC = shine.b * (1.0 - dyed);
	SPECULAR = mix(0.5, 0.1, dyed);
}
