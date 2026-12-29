shader_type spatial;
// Köşeli çizgi film alevi. Işık almaz, kameraya döner, sahneye derinliğiyle oturur.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.65, 0.34);
uniform float brightness = 2.4;
// 1'e yaklaştıkça alev telaşlanır (şato sahibi ayakta).
uniform float alarm : hint_range(0.0, 1.0) = 0.0;
// Elektrik kesilince alev dibine çekilip söner (CastleLights.power).
uniform float power : hint_range(0.0, 1.0) = 1.0;
// Yan yana iki alev birbirinin aynısı yanmasın.
varying flat float phase;

void vertex() {
	mat4 world = MODEL_MATRIX;
	vec3 side = normalize(vec3(VIEW_MATRIX[0].x, 0.0, VIEW_MATRIX[2].x));
	vec3 origin = world[3].xyz;
	phase = dot(origin, vec3(1.7, 3.1, 2.9));
	float size = length(world[0].xyz) * power;
	float wave = sin(TIME * 7.0 + phase) * 0.06 + sin(TIME * 12.7 + phase * 1.7) * 0.04;
	vec3 at = origin + (side * (VERTEX.x + wave * VERTEX.y * VERTEX.y * (1.0 + alarm)) + vec3(0.0, VERTEX.y, 0.0)) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

float tongue(vec2 p, float width, float height) {
	float y = clamp(p.y / height, 0.0, 1.0);
	float w = width * pow(1.0 - y, 0.75) * smoothstep(-0.12, 0.22, p.y / height);
	return w - abs(p.x);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 1.0, 1.0 - UV.y);
	float t = TIME * 5.0 + phase;
	p.x += (sin(p.y * 7.0 - t * 1.6) * 0.045 + sin(p.y * 13.0 - t * 2.3) * 0.02) * p.y;
	float lick = 0.88 + 0.08 * sin(t * 1.3) + 0.05 * sin(t * 2.9);
	float outer = tongue(p, 0.30, lick);
	float middle = tongue(p - vec2(0.0, 0.02), 0.20, lick * 0.70);
	float core = tongue(p - vec2(0.0, 0.03), 0.11, lick * 0.42);
	if (outer < 0.0) {
		discard;
	}
	vec3 color = tint * vec3(1.0, 0.62, 0.45);
	color = mix(color, tint, step(0.0, middle));
	color = mix(color, mix(tint, vec3(1.0, 0.98, 0.85), 0.75), step(0.0, core));
	ALBEDO = color * brightness;
}
