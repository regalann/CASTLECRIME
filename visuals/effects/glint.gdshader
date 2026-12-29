shader_type spatial;
// Eşyanın üstünde bir an çakan dört köşeli yıldız. INSTANCE_CUSTOM.x: 0 başladı, 1 bitti.
// INSTANCE_CUSTOM.y > 0 ise yıldız yerine sürekli, yumuşak bir haledir; x o zaman nabzın evresidir.
// INSTANCE_CUSTOM.z 1 ise bir şatonun kapısını açan özel eşyadır, başka renkte parlar.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.92, 0.62);
uniform vec3 rare_tint : source_color = vec3(0.70, 0.52, 1.0);
varying float power;
varying flat vec3 paint;
varying float halo;

void vertex() {
	float age = INSTANCE_CUSTOM.x;
	halo = INSTANCE_CUSTOM.y;
	paint = mix(tint, rare_tint, INSTANCE_CUSTOM.z);
	power = sin(clamp(age, 0.0, 1.0) * PI);
	float turn = age * 1.2;
	vec2 p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * power;
	if (halo > 0.0) {
		power = halo * (0.75 + 0.25 * sin(TIME * 2.4 + age * TAU));
		p = VERTEX.xy * 2.2;
	}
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
	float glow = max(0.0, 1.0 - length(p));
	vec3 star = paint * (cross_shape * 1.4 + core);
	ALBEDO = (halo > 0.0 ? paint * (glow * glow * 0.55 + cross_shape * 0.35) : star) * power;
}
