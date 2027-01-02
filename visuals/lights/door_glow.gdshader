shader_type spatial;
// Kapının altından yere sızan ışık. UV.y kapıdan uzaklık, UV.x kapı boyunca.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://visuals/materials/native.gdshaderinc"

instance uniform float strength = 0.0;
instance uniform float width = 1.6;
// Metreyle, kapının ortasından: fener nerede, ışığı ne kadar yayılıyor, ayaklar nerede. Sonuncusu gölgelerinin koyuluğu.
instance uniform vec4 behind = vec4(0.0, 1.0, 0.0, 0.0);
const vec3 LAMP = vec3(1.0, 0.56, 0.22);
const float STANCE = 0.14;   // m, ayakların ortadan uzaklığı

void fragment() {
	float x = (UV.x - 0.5) * width;
	float away = UV.y;
	float beam = exp(-pow((x - behind.x) / behind.y, 2.0));
	float ends = smoothstep(0.0, 0.05 + away * 0.12, UV.x) * smoothstep(1.0, 0.95 - away * 0.12, UV.x);
	float feet = 0.0;
	for (float side = -1.0; side < 2.0; side += 2.0) {
		float foot = behind.z + side * STANCE * (1.0 + away * 0.5);
		feet = max(feet, smoothstep(0.10 + away * 0.07, 0.04, abs(x - foot)));
	}
	float light = pow(1.0 - away, 2.4) * 0.7 + exp(-away * 45.0) * 1.6;
	ALBEDO = added(LAMP * min(light * beam * ends * (1.0 - feet * behind.w) * strength, 1.0));
}
