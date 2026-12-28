shader_type canvas_item;
// Kafaya geçen ganimet çuvalının içi: kaba dokuma, aralarından sızan ışık, dışındaki paranın tersten gölgesi.
uniform sampler2D last : filter_linear, repeat_disable;
uniform bool frozen = false;   // ağzın altında yakalandığı an mı görünür, oyun mu
uniform float rim = 0.0;       // ağzın yeri: 0 ekranın üst kenarı, 1 alt kenarı
uniform float age = 0.0;       // sn
uniform float sway = 1.0;      // baş sallanmasını ayarlardan kapatanda 0
uniform float aspect = 1.778;

const vec3 CLOTH = vec3(0.86, 0.66, 0.42);
const vec3 GLOW = vec3(1.0, 0.90, 0.68);
const vec3 CORD = vec3(0.42, 0.20, 0.13);
const vec3 PAINT = vec3(0.10, 0.27, 0.20);

float random(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// İpler bir üstten bir alttan geçer. x: ipin parlaklığı, y: ipler arasındaki delik.
vec2 weave(vec2 p) {
	p += 0.16 * vec2(sin(p.y * 0.9) + sin(p.y * 0.37 + 2.0), sin(p.x * 0.8 + 1.0) + sin(p.x * 0.41));
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	bool level = mod(cell.x + cell.y, 2.0) < 1.0;
	float across = level ? f.y : f.x;
	float along = level ? f.x : f.y;
	float thread = random(level ? vec2(cell.y, 3.0) : vec2(cell.x, 7.0));
	float wide = 0.40 + 0.09 * thread;
	float body = 1.0 - smoothstep(wide - 0.08, wide + 0.02, abs(across));
	float bright = (0.70 + 0.30 * cos(across / wide * 1.5)) * (0.80 + 0.20 * cos(along * 5.8)) * (0.84 + 0.26 * thread);
	float gap = 0.10 + 0.13 * random(floor(p + 0.5) + 11.0);
	vec2 corner = abs(fract(p + 0.5) - 0.5);
	return vec2(mix(0.50, bright, body), 1.0 - smoothstep(gap * 0.5, gap, max(corner.x, corner.y)));
}

// Halkanın `from` ile `to` arasındaki yayına uzaklık (açılar +x'ten, aşağıya doğru).
float arc(vec2 p, float r, float from, float to) {
	float middle = (from + to) * 0.5;
	float off = abs(mod(atan(p.y, p.x) - middle + PI, TAU) - PI) - (to - from) * 0.5;
	vec2 tip_a = vec2(cos(from), sin(from)) * r;
	vec2 tip_b = vec2(cos(to), sin(to)) * r;
	return off < 0.0 ? abs(length(p) - r) : min(length(p - tip_a), length(p - tip_b));
}

float money(vec2 p) {
	float curve = min(arc(p + vec2(0.0, 0.10), 0.10, 1.35, 5.85), arc(p - vec2(0.0, 0.10), 0.10, -1.79, 2.71));
	return min(curve, max(abs(p.x), abs(p.y) - 0.255) + 0.014);
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * aspect, UV.y - 0.5);
	float edge = rim + 0.045 * cos(at.x * 2.2) + 0.012 * sin(at.x * 9.0 + 1.0);
	float inside = edge - UV.y;
	vec4 behind = frozen ? vec4(texture(last, UV).rgb, 1.0) : vec4(0.0);

	// Taşıyanın adımlarıyla sallanır; dokuma ağızla birlikte iner ve kalkar.
	vec2 bob = vec2(sin(age * 8.5) * 0.02, abs(sin(age * 8.5)) * 0.03) * sway;
	vec2 cloth = vec2(at.x, UV.y - rim) + bob;
	float bend = cloth.x * 5.2 + sin(cloth.y * 3.1 + 0.6) * 0.9 + sin(age * 8.5) * 0.35 * sway;
	float fold = pow(0.5 + 0.5 * sin(bend), 0.8) * 0.7 + 0.3 * (0.5 + 0.5 * sin(bend * 2.3 + 1.7));
	vec2 knit = weave((cloth + vec2(0.030 * cos(bend), 0.0)) * 34.0);

	// Yanından geçilen meşaleler kumaşın arkasında kayar.
	float light = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 torch = at - vec2(1.7 - mod(age * 2.3 + float(i) * 1.7 + 0.8, 3.4), -0.16);
		light += exp(-dot(torch, torch) * 2.6);
	}
	vec3 color = CLOTH * knit.x * mix(0.55, 1.05, fold) * (0.26 + 0.62 * light);
	color = mix(color, PAINT * knit.x * (0.20 + 0.65 * light), 0.86 * (1.0 - smoothstep(0.030, 0.037, money((cloth - vec2(0.36, -0.60)) * vec2(-1.0, 1.0)))));
	color += GLOW * knit.y * (0.10 + 0.85 * light) * mix(0.5, 1.0, fold);
	color *= 1.0 - 0.60 * smoothstep(0.40, 1.05, length(at * vec2(0.85, 1.15)));

	// Ağzı: kıvrılmış kenar, dikişi, üstünde büzgü ipi.
	float turn = clamp(inside / 0.065, 0.0, 1.0);
	float hem = 1.0 - smoothstep(0.062, 0.066, inside);
	color = mix(color, CLOTH * (0.45 + 0.50 * sin(turn * PI)) * (0.85 + 0.15 * knit.x), hem);
	color = mix(color, GLOW * 0.95, hem * step(0.42, fract(at.x * 13.0)) * (1.0 - smoothstep(0.004, 0.007, abs(inside - 0.044))));
	float cord = (inside - 0.098 - 0.006 * sin(at.x * 21.0)) / 0.013;
	color = mix(color, CORD * (0.55 + 0.6 * sqrt(max(0.0, 1.0 - cord * cord))) * (0.8 + 0.35 * step(0.5, fract(at.x * 26.0 + cord * 0.35))), 1.0 - smoothstep(0.92, 1.0, abs(cord)));

	// Çuvalın gölgesi altındaki görüntüye düşer.
	float shade = smoothstep(-0.10, 0.0, inside) * 0.55;
	behind = vec4(behind.rgb * (1.0 - shade), max(behind.a, shade));
	float cover = smoothstep(0.0, 0.003, inside);
	COLOR = vec4(mix(behind.rgb, color, cover), max(behind.a, cover));
}
