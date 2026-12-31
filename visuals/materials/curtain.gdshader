shader_type spatial;
// Pencere perdesi. Köşe rengi griyse kumaştır, örneğin kendi rengine boyanır; değilse (kornej, bağ, şerit) olduğu gibi
// kalır. Köşenin saydamlığı bağın kaç metre altında olduğudur: etek, açık pencereden gelen esintiyle kıpırdar.
render_mode world_vertex_coords, cull_disabled;

const float SWAY = 0.075;     // m, bir metre aşağıda

varying flat vec3 dye;

void vertex() {
	dye = INSTANCE_CUSTOM.rgb;
	float phase = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.6, 2.9));
	float breeze = 0.55 + 0.30 * sin(TIME * 0.9 + phase) + 0.15 * sin(TIME * 2.3 + phase + VERTEX.y * 3.0);
	VERTEX += normalize(MODEL_MATRIX[2].xyz) * breeze * SWAY * COLOR.a;
}

void fragment() {
	// Eski ekran kartlarının çizicisi rengi olduğu gibi ister.
	vec3 own = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	vec3 cloth = own * (OUTPUT_IS_SRGB ? pow(dye, vec3(1.0 / 2.2)) : dye);
	float dyed = step(max(abs(COLOR.r - COLOR.g), abs(COLOR.g - COLOR.b)), 0.01);
	ALBEDO = mix(own, cloth, dyed);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
