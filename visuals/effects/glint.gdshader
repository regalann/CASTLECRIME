shader_type spatial;
// Eşyanın üstünde bir an çakan dört köşeli yıldız. INSTANCE_CUSTOM.x: 0 başladı, 1 bitti.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.62);
varying float power;

void vertex() {
	float age = INSTANCE_CUSTOM.x;
	power = sin(clamp(age, 0.0, 1.0) * PI);
	float turn = age * 1.2;
	vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * power;
	vec4 center = VIEW_MATRIX * MODEL_MATRIX[3];
	// Uzaktaki yıldız büyür, böylece salonun öbür ucundan da seçilir.
	float size = 1.0 + clamp((-center.z - 3.0) * 0.12, 0.0, 1.6);
	center.xy += p * size;
	center.z += 0.12;
	POSITION = PROJECTION_MATRIX * center;
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float cross_shape = max(0.0, 1.0 - (p.x * 7.0 + p.y)) + max(0.0, 1.0 - (p.y * 7.0 + p.x));
	float core = max(0.0, 1.0 - length(p) * 3.5);
	ALBEDO = tint * (cross_shape * 1.4 + core) * power;
}
