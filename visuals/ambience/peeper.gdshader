shader_type spatial;
// Karanlıktan bakan minik hayvan: göz kırpar, başını merakla yana eğer, kulağını oynatır, arada gider; biri
// yaklaşınca aşağı siner.
render_mode cull_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.85, 0.30);
// Gözlerinin yüksekliği (m); kırpılırken oraya kapanır.
uniform float eye_level = 0.085;
// Başını ne kadar yana eğdiği (radyan).
uniform float tilt = 0.12;
uniform vec4 feet[5];

const float DUCK = 1.0;        // m, sinince indiği yer
const float NECK = -0.12;      // m, bundan aşağısı eğilmez

varying flat float part;

vec2 turned(vec2 v, float angle) {
	return vec2(v.x * cos(angle) - v.y * sin(angle), v.x * sin(angle) + v.y * cos(angle));
}

void vertex() {
	vec3 odd = INSTANCE_CUSTOM.xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 p = VERTEX;
	// Her parçanın ne olduğu saydamlığında yazılıdır (`PeeperMesh`).
	part = COLOR.a;
	float open = smoothstep(0.0, 0.03, abs(fract(TIME / (2.6 + odd.y * 3.0) + odd.x) - 0.5));
	if (part < 0.80) {
		p.y = eye_level + (p.y - eye_level) * max(open, 0.10);
	}
	if (part < 0.25 || part > 0.5 && part < 0.70) {
		// Bebekler arada bir yana kayar.
		p.x += 0.010 * smoothstep(0.5, 0.7, sin(TIME * 0.5 + odd.z * 40.0)) - 0.010 * smoothstep(0.5, 0.7, sin(TIME * 0.37 + odd.y * 40.0));
	}
	if (part > 0.80 && part < 0.94) {
		float twitch = smoothstep(0.93, 0.97, sin(TIME * 0.9 + odd.x * 30.0 + sign(p.x) * 2.0)) * sin(TIME * 26.0);
		p.x += twitch * 0.10 * max(p.y - 0.18, 0.0);
	}
	float lean = tilt * smoothstep(0.2, 0.7, sin(TIME * 0.43 + odd.z * 20.0)) - tilt * smoothstep(0.2, 0.7, sin(TIME * 0.31 + odd.x * 20.0));
	lean *= smoothstep(NECK, NECK + 0.05, p.y);
	p.xy = turned(p.xy - vec2(0.0, NECK), lean) + vec2(0.0, NECK);

	float up = smoothstep(0.06, 0.09, abs(fract(TIME / (19.0 + odd.z * 12.0) + odd.y) - 0.5));
	for (int i = 0; i < 5; i++) {
		up *= smoothstep(4.0, 5.2, length(at - feet[i].xyz));
	}
	at.y -= DUCK * (1.0 - up);
	// İnce çalının yanından taşmasın diye sinerken büzülür, sinince hiç çizilmez.
	p.xz *= mix(0.3, 1.0, up);
	p *= step(0.001, up);
	// Dik durur, bakana döner.
	vec3 toward = normalize(vec3(INV_VIEW_MATRIX[3].x - at.x, 0.0, INV_VIEW_MATRIX[3].z - at.z));
	mat4 facing = mat4(vec4(cross(vec3(0.0, 1.0, 0.0), toward), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(toward, 0.0), vec4(at, 1.0));
	VERTEX = p;
	NORMAL.xy = turned(NORMAL.xy, lean);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	// Eski ekran kartlarının çizicisi rengi olduğu gibi ister.
	vec3 paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	bool eye = part > 0.25 && part < 0.5;
	ALBEDO = eye ? vec3(0.0) : paint;
	// Karanlıkta gözü parlar, kürkü ancak seçilir.
	EMISSION = eye ? tint * 1.4 : paint * (part < 0.25 ? 1.2 : 0.10);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
