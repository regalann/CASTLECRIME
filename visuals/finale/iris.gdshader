shader_type canvas_item;
// Çizgi filmlerdeki yuvarlak perde: `open` 0 iken her yer siyah, 1 iken hepsi görünür.

uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform vec2 shape = vec2(1.0);
uniform vec2 middle = vec2(0.5);

void fragment() {
	// En uzak köşeye kadar açılır.
	float reach = open * open * length((abs(middle - 0.5) + 0.5) * shape) * 1.05;
	COLOR = vec4(vec3(0.02, 0.016, 0.035), step(reach, length((UV - middle) * shape)));
}
