shader_type spatial;
// Uyuyanın burnundaki balon: kenarı parlak, içi saydam zar. Tedirginken titrer ve kızarır.
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.66, 0.88, 1.0);
uniform vec3 alarmed : source_color = vec3(1.0, 0.42, 0.30);
instance uniform float alarm = 0.0;

void vertex() {
	float shake = alarm * alarm * 0.09;
	VERTEX += NORMAL * shake * (sin(VERTEX.y * 5.0 + TIME * 33.0) + sin(VERTEX.x * 6.0 - TIME * 27.0));
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	// Sol üstte pencere gibi bir parıltı, karşısında küçüğü.
	float shine = smoothstep(0.26, 0.20, length((NORMAL.xy - vec2(-0.45, 0.52)) * vec2(1.0, 0.75)));
	shine = max(shine, smoothstep(0.12, 0.08, length(NORMAL.xy - vec2(0.50, -0.50))));
	ALBEDO = mix(mix(tint, alarmed, alarm * alarm), vec3(1.0), shine);
	ALPHA = clamp(0.13 + rim * 0.80 + shine, 0.0, 0.95);
}
