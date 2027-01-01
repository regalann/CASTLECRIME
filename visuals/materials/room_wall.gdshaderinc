// Duvarın odaya göre kaplaması. Desenler metreyle ölçülür ve yan yana parçalarda sürer; hiçbiri yeni parça eklemez.
// Duvar modelinin düz yüzü ortasından 0,25 m ötededir, taşlar 8 cm çıkıntı yapar; altı ve üstü koyu taş kuşaktır.
#include "native.gdshaderinc"

const int BARE = 0;     // çıplak taş
const int PANEL = 1;    // altı ahşap kaplama, üstü sıva
const int PAPER = 2;    // çizgili duvar kâğıdı
const int TILES = 3;    // çini
const int BAND = 4;     // altı boyalı taş
const int DAMP = 5;     // yosun ve sızıntı
const int RICH = 6;     // hazine odasının yaldızlı kumaşı

const float SKIRT = 0.52;     // m, alttaki koyu kuşağın üstü
const float RAIL = 1.60;      // m, alt kaplamanın bittiği yer; iki taş sırasının arasına gelir
const float CROWN = 3.20;     // m, üst kuşağın altı
const float DARK = 0.13;      // koyu taşın parlaklığı bunun altındadır
const float FACE = 0.262;     // m, bundan dışarıda duran taş düz yüzün parçası değildir
const float LEDGE = 0.36;     // m, bundan dışarı taşan pencere pervazıdır
const float NICHE = 0.062;    // m, kemerli duvarın içerlek yüzü için aynı ölçü

uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
uniform vec3 growth : source_color = vec3(0.39, 0.48, 0.27);
uniform bool arched = false;  // duvarın ortasında kemerli bir niş var
uniform sampler2D emblem : filter_linear_mipmap_anisotropic, repeat_disable;
// x, y: ön yüzün kaplaması ve odanın zemininden kaç metre yukarıda başladığı; z, w: arka yüzünki.
instance uniform vec4 sides = vec4(0.0);
instance uniform vec3 paint_front : source_color = vec3(0.5);
instance uniform vec3 paint_back : source_color = vec3(0.5);

varying flat int kind;
varying flat float wall_seed;
varying flat float lift;
varying flat vec3 paint;
varying float inner_side;     // m, duvar parçasının ortasından yana
varying float inner_height;   // m, duvar parçasının dibinden
varying float facing;         // 1: odaya bakan düz yüz
varying float inner_depth;    // m, duvarın ortasından

struct Coat {
	vec3 color;
	vec3 bend;      // dünyada; yüzeyin eğimi
	float gloss;    // ahşap ya da sır kadar parlak
};

// Kaplamanın altında kalan taşlar yüzün arkasına çekilir. Koyu taş (kapı ve pencere çerçevesi) yerinde kalır.
vec3 tuck_bricks(vec3 at, int coat, float height, float light, float woody) {
	bool covered = coat == PAPER || coat == RICH || ((coat == PANEL || coat == TILES) && height < RAIL + 0.06);
	if (covered && woody < 0.5 && linear_light(light) > DARK && at.y > SKIRT && at.y < CROWN) {
		if (abs(at.z) > FACE) {
			at.z = sign(at.z) * (FACE - 0.03);
		} else if (arched && abs(at.z) > NICHE && abs(at.z) < 0.16) {
			at.z = sign(at.z) * (NICHE - 0.03);
		}
	}
	return at;
}

// Koyu ceviz. Mobilyadan koyudur ki dolaplar ve sandıklar önünde seçilsin.
vec3 walnut(float along, float height) {
	float grain = noise(vec3(along * 9.0, height * 0.9, 3.0)) * 0.5 + noise(vec3(along * 31.0, height * 1.7, 9.0)) * 0.5;
	return native(vec3(0.128, 0.060, 0.032)) * wood * (0.80 + grain * 0.42);
}

// Düz sıva: mala izleri, tek tük ince çatlak, yer yer altındaki örgünün silik çizgisi.
vec3 plaster(vec3 color, vec2 at, float blur) {
	float fine = smoothstep(0.030, 0.006, blur);
	// Döküldüğü yerde taşların arası belli olur.
	float bared = smoothstep(0.46, 0.60, noise(vec3(at * 0.85, 17.0)));
	if (bared > 0.0) {
		float row = floor(at.y / 0.235);
		vec2 brick = vec2(at.x / 0.52 + 0.5 * mod(row, 2.0) + 0.18 * hash(vec3(row, 2.0, 7.0)), at.y / 0.235);
		vec2 left = (0.5 - abs(fract(brick) - 0.5)) * vec2(0.52, 0.235);
		float joint = 1.0 - on(min(left.x, left.y) - 0.009, blur + 0.004);
		color *= 1.0 + bared * ((hash(vec3(floor(brick), 5.0)) - 0.5) * 0.16 - 0.24 * joint);
	}
	// Uzaktan seçilmeyen hiç hesaplanmaz.
	if (fine > 0.0) {
		float bow = at.y + 0.10 * sin(at.x * 2.3 + sin(at.y * 1.7) * 2.0);
		color *= 1.0 + (noise(vec3(at.x * 1.6, bow * 9.0, 6.0)) - 0.5) * 0.13 * fine;
		// Çatlak, geniş bir dalganın sınırında ilerler.
		float where = smoothstep(0.52, 0.66, noise(vec3(at * 0.5, 47.0)));
		if (where > 0.0) {
			float wave = noise(vec3(at * 0.75, 41.0)) + 0.10 * noise(vec3(at * 6.0, 43.0)) + 0.03 * noise(vec3(at * 21.0, 45.0)) - 0.565;
			color *= 1.0 - 0.42 * on(0.0045 * where - abs(wave), blur * 0.8) * fine;
		}
	}
	return color;
}

// Kapı kenarı gibi duvarın kesiti: köşe taşları, bir sıra tek, bir sıra çift. `deep` duvarın ortasından uzaklık, m.
vec3 quoins(vec3 color, float deep, float height, float blur) {
	const float ROW = 0.43;
	float row = floor(height / ROW);
	float up = (0.5 - abs(fract(height / ROW) - 0.5)) * ROW;
	float gap = mod(row, 2.0) > 0.5 ? min(up, deep) : up;
	float tone = hash(vec3(row, mod(row, 2.0) > 0.5 ? sign(inner_side) : 0.0, wall_seed * 9.0));
	color *= 0.90 + 0.24 * tone;
	color *= 1.0 + 0.14 * stripe(gap, 0.024, 0.014, blur);
	return color * (1.0 - 0.42 * on(0.010 - gap, blur + 0.003));
}

// Duvarın dikmesi, payandası, pencere pervazı ve kapısı: damar parçanın uzandığı yöne gider.
vec3 posts(vec3 color, float at_wall) {
	float side = abs(inner_side);
	float seed = hash(vec3(at_wall, sign(inner_side) + 3.0, 5.0));
	vec2 at = vec2(inner_height - 1.85, facing > 0.5 ? side : inner_depth);
	float lean = side + inner_height - 4.05;
	if (inner_depth > 0.07 && side > 0.78 && inner_height > 2.25 && abs(lean) < 0.24) {
		at = vec2(inner_height - side - 1.47, lean) * 0.7071;
		seed = fract(seed + 0.37);
	} else if (side < 1.05 && inner_depth > 0.375) {
		at = vec2(inner_side, inner_height);
	} else if (facing > 0.5) {
		at.y -= side > 1.74 ? 1.875 : 0.8;
	}
	float blur = max(length(fwidth(at)), 0.002) * 0.5;
	return timber(color, at, seed, hash(vec3(seed, 7.0, 2.0)), blur);
}

Coat wall_coat(vec3 stone_color, float light, float is_wood, float patches) {
	Coat coat = Coat(stone_color, vec3(0.0), 0.0);
	if (is_wood > 0.5) {
		coat.color = posts(coat.color, wall_seed);
		return coat;
	}
	vec3 across = abs(world_normal.x) > abs(world_normal.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float along = dot(world_position, across);
	float height = inner_height + lift;
	float blur = max(fwidth(along) + fwidth(height), 0.002) * 0.5;
	light = linear_light(light);
	if (facing > 0.5 && light > DARK && inner_depth < FACE && kind != PAPER && kind != RICH && (height > RAIL - blur || (kind != PANEL && kind != TILES))) {
		coat.color = plaster(coat.color, vec2(along, height), blur);
	} else if (light > DARK && inner_height > SKIRT && inner_height < CROWN) {
		if (inner_depth > FACE) {
			// Öne çıkan taşların her biri başka ocaktandır.
			coat.color *= 0.80 + 0.44 * noise(vec3(along * 1.9, height * 4.1, wall_seed * 40.0));
		} else if (facing < 0.5 && abs(world_normal.y) < 0.3) {
			coat.color = quoins(coat.color, inner_depth, inner_height, blur);
		}
	}
	if (kind == BARE) {
		return coat;
	}
	bool trim = light < DARK && (inner_height < SKIRT || inner_height > CROWN);
	float wear = 1.0 + (patches - 0.5) * 0.22;

	if (kind == DAMP) {
		float wet = smoothstep(1.7, 0.1, height + (noise(vec3(along * 0.9, height * 0.5, 1.0)) - 0.5) * 2.4);
		float streak = smoothstep(0.58, 0.80, noise(vec3(along * 3.2, height * 0.22, 5.0))) * smoothstep(0.6, 3.6, height);
		coat.color *= 1.0 - 0.28 * wet - 0.22 * streak;
		float moss = noise(vec3(along * 1.7, height * 1.9, 2.0)) * 0.7 + noise(vec3(TURNED * vec2(along, height) * 7.0, 4.0)) * 0.3 + wet * 0.12 - 0.65;
		coat.color = overgrown(coat.color, growth, moss - 0.30 * smoothstep(0.5, 2.3, height), vec2(along, height), blur);
		return coat;
	}
	if (kind == BAND) {
		// Boya taşların üstünden geçer, üst kenarı ip çekilmiş gibi düzdür.
		float low = on(RAIL - 0.08 - height, blur) * (trim ? 0.0 : 1.0);
		vec3 tinted = paint * (0.55 + light * 2.1) * wear;
		coat.color = mix(coat.color, tinted, low * (0.88 - 0.30 * smoothstep(0.60, 0.72, noise(vec3(along * 2.6, height * 2.6, 8.0)))));
		coat.color = mix(coat.color, thread * 0.55 * wear, stripe(height, RAIL - 0.02, 0.045, blur) * 0.8);
		return coat;
	}
	if (trim) {
		if (kind == TILES) {
			return coat;
		}
		// Kuşaklar da ahşaba döner: süpürgelik ve tavan pervazı.
		coat.color = walnut(along, height) * wear * mix(0.78, 1.0, facing);
		coat.gloss = 1.0;
		return coat;
	}
	if (facing < 0.5 || light < DARK || inner_depth > LEDGE) {
		return coat;  // pencerenin pervazı ve taş çerçevesi boyanmaz
	}
	vec3 bend = vec3(0.0);
	if (kind == PANEL || kind == TILES) {
		// Üstte odanın renginde badana. Taşlar altından belli olur; mutfakta taş çıplak kalır.
		float above = on(height - RAIL, blur);
		vec3 wash = mix(coat.color, paint * (0.42 + light * 2.4) * wear, kind == PANEL ? 0.62 : 0.0);
		if (above >= 1.0) {
			coat.color = wash;
			return coat;
		}
		if (kind == PANEL) {
			const float EVERY = 0.80;
			vec2 at = vec2((fract(along / EVERY) - 0.5) * EVERY, height - (SKIRT + RAIL - 0.12) * 0.5);
			vec2 half_size = vec2(EVERY * 0.5 - 0.085, (RAIL - 0.12 - SKIRT) * 0.5 - 0.075);
			vec2 edge = half_size - abs(at);
			float inside = min(edge.x, edge.y);
			vec3 plank = walnut(along, height) * wear;
			vec3 color = plank * mix(1.0, 1.35, on(inside - 0.05, blur));
			float cut = stripe(inside, 0.0, 0.05, blur);
			float upright = on(edge.y - edge.x, blur);
			bend = (across * (sign(at.x) * upright) + vec3(0.0, sign(at.y) * (1.0 - upright), 0.0)) * -0.75 * cut;
			color *= 1.0 - 0.45 * stripe(inside, -0.012, 0.016, blur);
			// Üst çıta.
			float rail = height - (RAIL - 0.12);
			float on_rail = on(rail, blur);
			color = mix(color, plank * 1.25, on_rail);
			bend = mix(bend, vec3(0.0, mix(-0.5, 0.7, on(rail - 0.06, blur)), 0.0), on_rail);
			color *= 1.0 - 0.5 * stripe(rail, -0.018, 0.018, blur);
			coat.color = color;
		} else {
			const float SIDE = 0.27;
			vec2 at = vec2(along, height - SKIRT) / SIDE;
			vec2 cell = floor(at);
			vec2 left = 0.5 - abs(fract(at) - 0.5);
			float joint = on(min(left.x, left.y) * SIDE - 0.010, blur);
			float tone = 0.86 + 0.22 * hash(vec3(cell, 4.0));
			vec3 glaze = native(vec3(0.50, 0.47, 0.41)) * tone;
			float top = step(3.0, cell.y);
			glaze = mix(glaze, paint * 1.10 * tone, top);
			// En üst sırada baklava, aralarda tek tük boyalı çini.
			vec2 mid = abs(fract(at) - 0.5);
			float gem = on(0.30 - mid.x - mid.y, blur / SIDE);
			glaze = mix(glaze, thread * 0.62, gem * top);
			float odd = step(0.86, hash(vec3(cell, 11.0))) * (1.0 - top);
			glaze = mix(glaze, paint * 1.15, odd * on(0.36 - length(fract(at) - 0.5), blur / SIDE));
			coat.color = mix(native(vec3(0.10, 0.09, 0.08)), glaze * wear, joint);
			vec2 lean = (fract(at) - 0.5) * smoothstep(0.36, 0.5, max(mid.x, mid.y)) * smoothstep(0.040, 0.012, blur);
			bend = across * lean.x + vec3(0.0, lean.y, 0.0);
		}
		coat.color = mix(coat.color, wash, above);
		coat.bend = bend * (1.0 - above);
		coat.gloss = 1.0 - above;
		return coat;
	}
	if (kind == PAPER) {
		const float WIDE = 0.44;
		float lane = fract(along / WIDE);
		float broad = on(0.25 - abs(lane - 0.5), blur / WIDE);
		vec3 color = paint * mix(0.80, 1.0, broad) * wear;
		color = mix(color, thread * 0.45, 0.55 * stripe(abs(lane - 0.5) * WIDE, 0.112, 0.010, blur));
		// Geniş yolun içinde küçük armalar.
		float row = floor(height / 0.52 + 0.5 * mod(floor(along / WIDE), 2.0));
		vec2 at = vec2(lane - 0.5, 0.5 - fract(height / 0.52 + 0.5 * mod(floor(along / WIDE), 2.0))) * vec2(WIDE, 0.52) / 0.17;
		bool inside = max(abs(at.x), abs(at.y)) < 0.5;
		float mark = inside ? textureLod(emblem, at + 0.5, clamp(log2(blur * 2.0 / 0.17 * 256.0), 0.0, 8.0)).a : 0.0;
		color = mix(color, mix(paint, thread, 0.5) * 0.85, mark * 0.75);
		coat.color = color;
		return coat;
	}
	// RICH: yaldızlı baklava ağı, her gözde şatonun arması.
	vec2 net = vec2(along / 0.90, height / 1.10);
	vec2 turned = vec2(net.x + net.y, net.x - net.y);
	vec2 cell = floor(turned);
	vec2 off = fract(turned) - 0.5;
	float line = 0.5 - max(abs(off.x), abs(off.y));
	vec3 color = paint * mix(0.72, 1.0, on(line - 0.07, blur * 1.6)) * wear;
	color = mix(color, thread * 0.42, stripe(line, 0.0, 0.020, blur * 1.4));
	vec2 centre = vec2(cell.x + cell.y + 1.0, cell.x - cell.y) * 0.5;
	vec2 at = (net - centre) * vec2(0.90, -1.10) / 0.42;
	bool inside = max(abs(at.x), abs(at.y)) < 0.5;
	float mark = inside ? textureLod(emblem, at + 0.5, clamp(log2(blur * 2.0 / 0.42 * 256.0), 0.0, 8.0)).a : 0.0;
	coat.color = mix(color, mix(paint, thread, 0.45) * 0.72, mark * 0.80);
	return coat;
}
