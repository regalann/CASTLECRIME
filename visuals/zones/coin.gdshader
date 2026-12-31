shader_type spatial;
// Yere saçılan sikke: kabarık kenar, ortada şatonun arması, yanında tırtık. Kabartma ışıkla çizilir, üçgen harcamaz.
// Metalin rengi örneğin kendi rengidir (altın, gümüş, bakır).

uniform sampler2D emblem : filter_linear_mipmap, repeat_disable;
uniform float radius = 0.1;
const float SOFT = 0.02;      // armanın eğimi, doku payı
const float REEDS = 40.0;
varying vec2 place;           // yüzde -1..1
varying float height;         // kenarda 0 alt, 1 üst
varying float top;
varying vec3 across;
varying vec3 along;

void vertex() {
	place = VERTEX.xz / radius;
	height = UV.y;
	top = NORMAL.y;
	across = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	along = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}

float stamp(vec2 at) {
	return textureLod(emblem, at * 0.80 + 0.5, 2.0).a;
}

void fragment() {
	float away = length(place);
	float near = 1.0 - smoothstep(0.06, 0.30, fwidth(away));
	vec3 metal = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	if (top > 0.5) {
		vec2 out_ = place / max(away, 0.001);
		float inner = smoothstep(0.72, 0.77, away) * (1.0 - smoothstep(0.79, 0.84, away));
		float outer = smoothstep(0.90, 0.97, away);
		float mark = stamp(place);
		vec2 slope = vec2(mark - stamp(place + vec2(SOFT * 2.0, 0.0)), mark - stamp(place + vec2(0.0, SOFT * 2.0)));
		vec2 lean = (out_ * (outer * 0.8 - inner * 0.9) + slope * 3.2) * near;
		NORMAL = normalize(NORMAL + across * lean.x + along * lean.y);
		float raised = max(smoothstep(0.74, 0.84, away), mark);
		metal *= mix(1.0, mix(0.70, 1.12, raised), near);
	} else {
		float turn = atan(place.y, place.x) / TAU * REEDS;
		metal *= mix(0.42, 0.95, height) * mix(1.0, 0.82 + 0.30 * step(0.5, fract(turn)), near);
	}
	ALBEDO = metal;
	METALLIC = 0.55;
	ROUGHNESS = 0.30;
	EMISSION = metal * metal * 0.16;
}
