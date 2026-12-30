shader_type spatial;
// Ağdan sarkan örümcek: ipinde ağır ağır iner çıkar ve salınır, biri yaklaşınca yukarı çekilir.
render_mode cull_disabled, shadows_disabled;

uniform vec4 feet[5];

void vertex() {
	vec3 odd = INSTANCE_CUSTOM.xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	float hang = 0.55 + 0.35 * sin(TIME * (0.22 + odd.x * 0.2) + odd.y * 6.28) + 0.04 * sin(TIME * 2.4 + odd.z * 6.28);
	for (int i = 0; i < 5; i++) {
		hang *= mix(0.12, 1.0, smoothstep(2.6, 4.2, length((at - feet[i].xyz) * vec3(1.0, 0.5, 1.0))));
	}
	// İp ağa kadar uzar, örümcek ucunda döner.
	if (VERTEX.y > 0.0) {
		VERTEX.y *= hang;
	} else {
		float turn = TIME * 0.35 + odd.y * 6.28;
		VERTEX.xz = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * VERTEX.xz;
		NORMAL.xz = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * NORMAL.xz;
	}
	VERTEX.y -= hang;
	VERTEX.x += 0.06 * sin(TIME * 1.1 + odd.x * 6.28) * (-VERTEX.y);
}

void fragment() {
	// Eski ekran kartlarının çizicisi rengi olduğu gibi ister.
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.6;
}
