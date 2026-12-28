shader_type spatial;
// Kulelerin tepesindeki flama: direğe bağlı kenarı durur, ucu rüzgârda dalgalanır. Ortasında şatonun arması vardır.
render_mode cull_disabled;

uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);
uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
uniform sampler2D emblem : filter_linear_mipmap, repeat_disable;

void vertex() {
	float away = UV.x;
	float beat = TIME * 4.2 + dot(MODEL_MATRIX[3].xz, vec2(1.3, 2.1));
	float wave = beat - away * 5.5;
	VERTEX.z += sin(wave) * 0.20 * away;
	VERTEX.y += (sin(beat * 0.45) * 0.10 - 0.16) * away * away;
	NORMAL = normalize(vec3(cos(wave) * 0.20 * 5.5 / 1.7 * away - sin(wave) * 0.12, 0.0, 1.0));
}

void fragment() {
	vec2 spot = (UV - vec2(0.36, 0.5)) * vec2(1.7, 1.0) / 0.62 + 0.5;
	if (!FRONT_FACING) {
		spot.x = 1.0 - spot.x;
	}
	float mark = texture(emblem, spot).a * step(abs(spot.x - 0.5), 0.5) * step(abs(spot.y - 0.5), 0.5);
	mark = max(mark, step(UV.x, 0.05));
	ALBEDO = mix(cloth, thread, mark);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	// Ay arkadan vurunca kumaş karanlıkta kalmasın.
	BACKLIGHT = ALBEDO * 0.35;
}
