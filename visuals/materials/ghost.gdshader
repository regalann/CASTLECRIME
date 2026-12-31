shader_type spatial;
// Hayalet: ortası yarı saydam, kenarı ışıl ışıl; eteği havada erir. Başlığının çizgisi modelin kendi boyasıdır.
render_mode unshaded, shadows_disabled, depth_draw_always;

uniform sampler2D atlas : source_color, filter_nearest, hint_default_white;
uniform vec3 core : source_color = vec3(0.42, 0.55, 0.95);
uniform vec3 rim : source_color = vec3(0.90, 0.97, 1.0);
// Eteğin eridiği ve bütünüyle göründüğü yükseklik (m).
uniform vec2 hem = vec2(0.10, 0.80);
varying float up;

void vertex() {
	up = VERTEX.y;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	float top = 0.5 + 0.5 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float shine = clamp(edge * 0.8 + top * 0.45, 0.0, 1.0);
	vec3 dye = texture(atlas, UV).rgb;
	ALBEDO = mix(core, rim, shine) * (1.0 + 0.25 * edge) * dye / max(max(dye.r, dye.g), dye.b);
	ALPHA = mix(0.60, 0.96, shine) * smoothstep(hem.x, hem.y, up);
}
