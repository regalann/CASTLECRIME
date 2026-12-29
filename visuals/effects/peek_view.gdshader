shader_type canvas_item;
// Saklananın gözünden: ekranın kenarında sandığın ağzı, yatağın altı, dolabın içi veya perdenin kıvrımları.
// Ortası hep açıktır, oyuncu dışarıyı görür.

const int CHEST = 0;
const int BED = 1;
const int WARDROBE = 2;
const int CURTAIN = 3;

uniform int place = 0;
// 0 ekranın dışında, 1 yerinde.
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float aspect = 1.778;
// Kalbin vuruşu: çerçeve daralır, köşeler kızarır.
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
// Ev sahibinin feneri: ekrandaki yeri (yatayda, ortası 0) ve parlaklığı. Çerçevenin ona bakan kenarı ışır.
uniform vec2 lantern = vec2(0.0);
const vec3 LAMP = vec3(1.0, 0.56, 0.22);

// `inside`: şeklin kenarına uzaklık, içerisi artı. Kenarın dışına hafif gölge de düşürür. `lit`: kenara vuran ışık.
void lay(inout vec4 result, float lit, vec3 color, float inside) {
	color += (color * 1.1 + 0.07) * LAMP * lit * exp(-max(inside, 0.0) * 30.0);
	float shade = smoothstep(-0.07, 0.0, inside) * 0.38;
	result = vec4(mix(result.rgb, vec3(0.02, 0.01, 0.04), shade * (1.0 - result.a)), max(result.a, shade));
	float cover = smoothstep(0.0, 0.0025, inside);
	result = vec4(mix(result.rgb, color, cover), max(result.a, cover));
}

vec3 wood(vec2 p, vec3 base) {
	float plank = floor(p.y * 9.0);
	float line = smoothstep(0.04, 0.0, abs(fract(p.y * 9.0) - 0.5) - 0.46);
	return base * (0.86 + 0.10 * fract(sin(plank * 12.98) * 43.7)) * mix(1.0, 0.72, 1.0 - line);
}

// Kumaşın kıvrımı: dışa bakan yüzü açık, içi koyu.
vec3 cloth(float across, vec3 base) {
	float fold = sin(across) * 0.5 + 0.5;
	return base * mix(0.55, 1.12, smoothstep(0.15, 0.85, fold));
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * aspect, UV.y);
	float side = abs(p.x);
	float wide = aspect * 0.5;
	float breath = sin(TIME * 1.4) * 0.004;
	float away = (1.0 - open) * 0.32 - pulse * 0.014;
	float lit = lantern.y * exp(-pow((p.x - lantern.x) * 1.5, 2.0));
	vec4 result = vec4(0.0);
	if (place == CHEST) {
		float lid = 0.170 + breath - away - p.y;
		float board = p.y - 0.835 - away;
		lay(result, lit, wood(p.yx, vec3(0.21, 0.085, 0.060)), lid);
		lay(result, lit, vec3(0.40, 0.175, 0.105), min(lid, 0.026 - lid));
		lay(result, lit, wood(p, vec3(0.24, 0.095, 0.065)), board);
		lay(result, lit, vec3(0.46, 0.20, 0.12), min(board, 0.022 - board));
		// Demir kuşaklar ve perçinleri.
		float strap = 0.055 - abs(side - 0.60);
		lay(result, lit, vec3(0.13, 0.15, 0.27), min(strap, max(lid + 0.006, board + 0.006)));
		lay(result, lit, vec3(0.23, 0.27, 0.44), min(0.014 - length(vec2(side - 0.60, p.y - (0.120 + breath - away))), 1.0));
	} else if (place == BED) {
		float leg = 0.055 - abs(side - wide + 0.10 - away);
		lay(result, lit, wood(p.yx * 1.6, vec3(0.19, 0.080, 0.058)), leg);
		// Yandan sarkan çarşaf: ucu dalgalı, dikişi açık renk.
		float hem = 0.245 + 0.014 * sin(p.x * 8.0 + TIME * 0.5) + 0.006 * sin(p.x * 21.0) - away - p.y;
		lay(result, lit, cloth(p.x * 26.0 + sin(p.y * 9.0) * 0.5, vec3(0.15, 0.25, 0.38)), hem);
		lay(result, lit, cloth(p.x * 26.0 + sin(p.y * 9.0) * 0.5, vec3(0.42, 0.52, 0.62)), min(hem, 0.022 - hem));
		float rail = 0.085 - away - p.y;
		lay(result, lit, wood(p.yx, vec3(0.20, 0.080, 0.058)), rail);
		lay(result, lit, vec3(0.38, 0.165, 0.10), min(rail, 0.014 - rail));
	} else if (place == WARDROBE) {
		float wall = side - wide + 0.055 - away;
		// Askıdaki giysilerin kolları iki yandan sarkar.
		float sleeve = side - wide + 0.205 + 0.018 * sin(p.y * 6.0 + p.x + TIME * 0.6) - 0.05 * p.y - away;
		vec3 coat = p.x < 0.0 ? vec3(0.17, 0.12, 0.27) : vec3(0.10, 0.20, 0.20);
		lay(result, lit, cloth(side * 44.0 + sin(p.y * 4.0) * 0.8, coat), min(sleeve, 0.90 - p.y));
		lay(result, lit, coat * 1.9, min(min(sleeve, 0.90 - p.y), p.y - 0.865));
		lay(result, lit, wood(p.yx * 1.4, vec3(0.20, 0.080, 0.058)), wall);
		float rod = 0.012 - abs(p.y - 0.045 + away);
		lay(result, lit, vec3(0.24, 0.26, 0.36), rod);
	} else {
		float edge = side - wide + 0.26 + 0.020 * sin(p.y * 4.5 + TIME * 0.7 + p.x) + 0.010 * sin(p.y * 11.0 - TIME * 0.5) - away * 1.2;
		vec3 red = cloth(side * 34.0 + sin(p.y * 3.0) * 0.9, vec3(0.40, 0.065, 0.085));
		lay(result, lit, red, edge);
		lay(result, lit, vec3(0.62, 0.15, 0.13), min(edge, 0.010 - edge));
	}
	// Köşeler karanlıktır: içerisi loş.
	float corner = length(vec2(p.x / wide, (p.y - 0.5) * 2.0)) + pulse * 0.10;
	float dim = smoothstep(0.55, 1.15, corner) * (0.45 + pulse * 0.20) * open;
	vec3 gloom = mix(vec3(0.02, 0.01, 0.04), vec3(0.16, 0.01, 0.02), pulse);
	result = vec4(mix(result.rgb, gloom, dim * mix(1.0, 0.6, result.a)), max(result.a, dim));
	COLOR = result;
}
