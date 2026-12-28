shader_type canvas_item;
// Harflere çizgili kazak giydirir. UV.x = 2 soluk çizgi, 3 canlı çizgi (dokuların UV'si 0-1 arasındadır), UV.y tabandan yükseklik.
// Okunacak yazıda çizgi soluktur, göz yormaz; canlısı yalnızca oyunun adındadır.
// Çizgi kalınlığı sabit olduğu için uzayan harfin çizgisi artar.

uniform vec4 stripe_color : source_color = vec4(0.953, 0.902, 0.776, 1.0);
uniform float band = 12.5;
uniform float soft_strength = 0.22;

void fragment() {
	float h = UV.y / band;
	float soft = fwidth(h);
	float wave = abs(fract(h * 0.5) - 0.5) * 2.0;
	float stripe = smoothstep(0.5 - soft, 0.5 + soft, wave);
	COLOR = mix(COLOR, vec4(stripe_color.rgb, COLOR.a), stripe * step(1.5, UV.x) * mix(soft_strength, 1.0, step(2.5, UV.x)));
}
