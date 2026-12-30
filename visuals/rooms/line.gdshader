shader_type spatial;
// Duvardan duvara gerili ip ve ona dizilenler: esintide kıpırdar, başı değen dev onu iter.
// Köşenin saydamlığı, ipten ne kadar aşağıda durduğudur (m).
render_mode world_vertex_coords, cull_disabled, shadows_disabled;

// Oyuncuların ayağının yeri (xyz) ve boyu (w).
uniform vec4 players[5];
// Açık renklerin kendi ışığı.
uniform float glow = 0.0;

void vertex() {
	float depth = COLOR.a;
	float along = dot(VERTEX.xz, vec2(1.7, 1.3));
	vec2 lean = vec2(sin(TIME * 0.9 + along), cos(TIME * 0.7 + along * 1.3)) * 0.05;
	for (int i = 0; i < 5; i++) {
		vec3 feet = players[i].xyz;
		float tall = players[i].w;
		vec2 away = VERTEX.xz - feet.xz + vec2(0.001, 0.0);
		float rope = VERTEX.y + depth;
		// İpin üstünde duran üst kattadır, değmez.
		float reaches = clamp((feet.y + tall - rope + 0.9) * 2.0, 0.0, 1.0) * step(feet.y, rope);
		lean += normalize(away) * reaches * 0.9 * (1.0 - smoothstep(0.1, tall * 0.09 + 0.45, length(away)));
	}
	float turn = min(length(lean), 1.2);
	VERTEX.xz += normalize(lean + vec2(0.0001, 0.0)) * sin(turn) * depth;
	VERTEX.y += depth * (1.0 - cos(turn));
}

void fragment() {
	// Eski ekran kartlarının çizicisi rengi olduğu gibi ister.
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.9;
	EMISSION = ALBEDO * glow * step(0.9, COLOR.r);
}
