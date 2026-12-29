shader_type canvas_item;
// Çizgi filmlerdeki yuvarlak perde: `open` 0 iken her yer siyah, 1 iken hepsi görünür.

uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform vec2 shape = vec2(1.0);

void fragment() {
	float reach = open * open * 0.5 * length(shape) * 1.05;
	COLOR = vec4(vec3(0.02, 0.016, 0.035), step(reach, length((UV - 0.5) * shape)));
}
