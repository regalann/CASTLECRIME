shader_type spatial;
// "Aranıyor" afişi: eskimiş kâğıt, tepesinde bir çivi, yüzün ardında boy çizgileri. Yüzü ve yazıları `print` resminin
// `INSTANCE_CUSTOM.x` sütunundan alır; `INSTANCE_CUSTOM.y` lekelerin ve yırtıkların tohumudur.
render_mode cull_disabled;
#include "pattern.gdshaderinc"

uniform sampler2D print : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float columns = 5.0;
uniform vec3 paper : source_color = vec3(0.90, 0.80, 0.60);
uniform vec3 ink : source_color = vec3(0.23, 0.14, 0.09);
const vec2 SIZE = vec2(0.71, 0.954);      // m, wanted_posters.gd ile aynı
const vec4 PHOTO = vec4(0.13, 0.235, 0.87, 0.735);
varying flat vec2 odd;

void vertex() {
	odd = INSTANCE_CUSTOM.xy;
}

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(0.0, 1.0, 57.0, 58.0) + dot(cell, vec2(1.0, 57.0)) + odd.y * 91.0) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 at = UV * SIZE;
	float blur = max(fwidth(at.x) + fwidth(at.y), 0.0005) * 0.5;
	vec2 rim = min(at, SIZE - at);
	float torn = min(rim.x, rim.y) - 0.012 * grain(at * 38.0) - 0.020 * smoothstep(0.62, 0.95, grain(at * 9.0));

	vec3 sheet = paper * mix(0.82, 1.04, grain(at * 7.0)) * mix(0.94, 1.0, grain(at * 60.0));
	// Katlandığı yerler ve kararmış kenarlar.
	sheet *= 1.0 - 0.13 * smoothstep(0.006, 0.0, min(abs(at.x - SIZE.x * 0.5), abs(at.y - SIZE.y * 0.34)));
	sheet *= mix(0.62, 1.0, smoothstep(0.0, 0.05, torn));

	// Fotoğrafın çerçevesi ve ardındaki boy çizgileri.
	vec2 inside = min(UV - PHOTO.xy, PHOTO.zw - UV) * SIZE;
	float photo = min(inside.x, inside.y);
	float marks = 0.0045 - abs(fract((UV.y - PHOTO.y) * 9.0) - 0.5) * SIZE.y / 9.0;
	float lines = max(stripe(photo, -0.004, 0.008, blur), on(marks, blur) * on(photo, blur) * 0.45);
	sheet = mix(sheet, sheet * vec3(0.80, 0.76, 0.70), on(photo, blur));
	sheet = mix(sheet, ink, max(lines, stripe(min(rim.x, rim.y), 0.030, 0.006, blur)) * 0.85);

	// Baskı: rengi biraz uçmuş.
	vec4 mark = texture(print, vec2((odd.x + UV.x) / columns, UV.y));
	vec3 faded = mix(vec3(dot(mark.rgb, vec3(0.30, 0.59, 0.11))), mark.rgb, 0.78) * vec3(1.0, 0.94, 0.82);
	vec3 color = sheet * (1.0 - mark.a) + faded;

	float nail = length(at - vec2(SIZE.x * 0.5, 0.038));
	color = mix(color, vec3(0.10, 0.09, 0.10), on(0.013 - nail, blur));
	color = mix(color, vec3(0.45, 0.44, 0.46), on(0.004 - length(at - vec2(SIZE.x * 0.5 - 0.004, 0.034)), blur));
	ALBEDO = FRONT_FACING ? color : paper * 0.7;
	ALPHA = on(torn, blur);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
