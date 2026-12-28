shader_type spatial;
// Karanlıktan bakan minik bir hayvan: kulaklı kara başı ile parlayan bir çift gözü. Göz kırpar, arada gider, biri
// yaklaşınca aşağı siner.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.30);
uniform vec3 fur : source_color = vec3(0.035, 0.03, 0.06);
// Kulağın ortadan uzaklığı, ucunun yüksekliği, tabanının yarı eni.
uniform vec3 ears = vec3(0.44, 0.86, 0.26);
uniform vec4 feet[5];

const float DUCK = 0.75;       // m, sinince indiği yer

varying float open;

void vertex() {
	vec3 odd = INSTANCE_CUSTOM.xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	open = smoothstep(0.0, 0.03, abs(fract(TIME / (2.6 + odd.y * 3.0) + odd.x) - 0.5));
	float up = smoothstep(0.06, 0.09, abs(fract(TIME / (19.0 + odd.z * 12.0) + odd.y) - 0.5));
	for (int i = 0; i < 5; i++) {
		up *= smoothstep(4.0, 5.2, length(at - feet[i].xyz));
	}
	at.y -= DUCK * (1.0 - up);
	// Dik durur, bakana döner.
	vec3 toward = normalize(vec3(INV_VIEW_MATRIX[3].x - at.x, 0.0, INV_VIEW_MATRIX[3].z - at.z));
	mat4 facing = mat4(vec4(cross(vec3(0.0, 1.0, 0.0), toward), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(toward, 0.0), vec4(at, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(2.0, -2.0);
	float across = abs(at.x);
	float head = length((at - vec2(0.0, -0.30)) / vec2(0.72, 0.62));
	// Kulak: tabanı başın içinde kalan üçgen
	bool ear = at.y > -0.1 && abs(across - ears.x - at.y * 0.06) < (1.0 - at.y / ears.y) * ears.z;
	if (head > 1.0 && !ear) {
		discard;
	}
	vec2 one = vec2(across - 0.31, at.y + 0.20);
	float shape = length(one / vec2(0.19, max(0.22 * open, 0.001)));
	float slit = step(length(one / vec2(0.055, 0.17 * open)), 1.0);
	ALBEDO = shape < 1.0 && open > 0.08 ? mix(tint * 1.4, fur, slit) : fur;
}
