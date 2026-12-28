shader_type spatial;
// Duvar flamalarının kumaşı. Atlastaki canlı rengi şatonun rengine çevirir; ortasına şatonun armasını, altına bir şerit basar.
// Alt ucu serbesttir, hafifçe dalgalanır.
render_mode cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D emblem : filter_linear_mipmap, repeat_disable;
uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
// Armanın eni ve ortasının yüksekliği, modelin kendi eksenlerinde (m).
uniform float emblem_size = 0.86;
uniform float emblem_at = 1.90;
const float TOP = 2.98;
const vec2 HEM = vec2(0.70, 0.80);
uniform float sway = 0.07;
varying vec2 place;

void vertex() {
	place = VERTEX.xy;
	float loose = clamp((TOP - VERTEX.y) / TOP, 0.0, 1.0);
	float phase = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.0, 2.9));
	VERTEX.z += (sin(TIME * 1.1 + phase + VERTEX.x * 1.8) + 1.0) * 0.5 * sway * loose * loose;
}

void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	float high = max(base.r, max(base.g, base.b));
	float low = min(base.r, min(base.g, base.b));
	float dyed = smoothstep(0.35, 0.60, (high - low) / max(high, 0.001));
	vec2 spot = vec2(place.x, emblem_at - place.y) / emblem_size + 0.5;
	float mark = texture(emblem, spot).a * step(abs(spot.x - 0.5), 0.5) * step(abs(spot.y - 0.5), 0.5);
	mark = max(mark, step(HEM.x, place.y) * step(place.y, HEM.y));
	ALBEDO = mix(base, mix(cloth, thread, mark) * (0.25 + high * high * 0.95), dyed);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
