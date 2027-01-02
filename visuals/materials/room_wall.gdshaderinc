// Duvarın odaya göre kaplaması. Desenler metreyle ölçülür ve yan yana parçalarda sürer; hiçbiri yeni parça eklemez.
// Duvar modelinin düz yüzü ortasından 0,25 m ötededir; altı ve üstü koyu taş kuşaktır. Aradaki sıva yer yer dökülmüştür:
// altından taş örgüsü çıkar, birkaç taş gerçekten öne taşar (`assets/_build/masonry.py`).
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
const vec2 NOSE = vec2(0.25, 3.45);  // m, kuşakların öne en çok çıktığı köşe: altta eğik yüz bunun üstünde, üstte altındadır
const float DARK = 0.13;      // koyu taşın parlaklığı bunun altındadır
const float FACE = 0.262;     // m, bundan dışarıda duran düz yüzün parçası değildir
const float LEDGE = 0.36;     // m, bundan dışarı taşan pencere pervazıdır
const float NICHE = 0.062;    // m, kemerli duvarın içerlek yüzü için aynı ölçü
const vec2 BRICK = vec2(4.0 / 7.0, 1.0 / 3.0);  // m; örgünün bir gözü, masonry.py ile aynı. Tek sıralar yarım taş kayar
const float FIXED = 8.0;      // ikinci doku koordinatının y'si bu kadar artırılan taş yerinden oynamaz
const float LIP = 0.028;      // m, sıvanın kalınlığı
const float INSIDE = 0.13;    // m, taşın ortası döküğün kenarından bu kadar içeride olmalı
// Duvar resmi: ortasının duvar parçasının dibinden yüksekliği, yarı eni, yarı boyu (m); `Murals` ile aynı.
const float STORY_AT = 2.40;
const vec2 STORY = vec2(1.80, 0.70);
// Sıvanın ne kadarı yerinde: kaplamaların sırasıyla. Büyüdükçe az dökülür.
const float SOUND[7] = float[](0.575, 0.635, 2.0, 0.61, 0.60, 0.56, 2.0);

uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
uniform vec3 growth : source_color = vec3(0.39, 0.48, 0.27);
uniform bool arched = false;  // duvarın ortasında kemerli bir niş var
uniform sampler2D emblem : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D stories : source_color, filter_linear_mipmap_anisotropic, repeat_disable;  // şatonun iki resmi, üst üste
// x, y: ön yüzün kaplaması ve odanın zemininden kaç metre yukarıda başladığı; z, w: arka yüzünki.
instance uniform vec4 sides = vec4(0.0);
instance uniform vec3 paint_front : source_color = vec3(0.5);
instance uniform vec3 paint_back : source_color = vec3(0.5);
// Ön ve arka yüzdeki duvar resmi: 0 yok, 1 ve 2 şatonun birinci ve ikinci resmi.
instance uniform ivec2 story_on = ivec2(0);

varying flat int kind;
varying flat float wall_seed;
varying flat float lift;
varying flat vec3 paint;
varying flat vec3 run;        // duvarın dünyadaki yeri; x: ortası, y: parçanın x ekseninin yönü, z: hangi duvarın hangi yüzü olduğu
varying flat float stony;     // 1: öne taşan taş
varying flat int story;       // yüzün resmi; arka yüzde eksidir, çünkü orada sağ sola döner
varying float inner_side;     // m, duvar parçasının ortasından yana
varying float inner_height;   // m, duvar parçasının dibinden
varying float facing;         // 1: odaya bakan düz yüz
varying float inner_depth;    // m, duvarın ortasından

struct Coat {
	vec3 color;
	vec3 bend;      // dünyada; yüzeyin eğimi
	float gloss;    // ahşap ya da sır kadar parlak
};

// Sıvanın döküldüğü yer (x) ve eğimi (y, z): sıfırın üstündeyken dökülmüştür, değeri kenardan kabaca kaç metre içeride
// olduğudur. `at` duvar boyunca ve yukarı, dünyada, m. Taşların köşeleri de boyanan noktalar da aynı haritaya bakar.
vec3 fallen(vec2 at, int coat, float height) {
	vec2 turned = TURNED * at;
	vec3 wide = rolling(turned * 0.62, run.z) * vec3(0.80, vec2(0.80 * 0.62));
	vec3 fine = rolling(turned * 2.3, run.z + 31.0) * vec3(0.20, vec2(0.20 * 2.3));
	return vec3(wide.x + fine.x - SOUND[coat] + 0.05 * smoothstep(1.8, 0.4, height), (wide.yz + fine.yz) * TURNED) * 1.5;
}

// Resmin olduğu yerde sıva az dökülür, ortasında hiç: `fallen`den çıkarılır. `side` parçanın ortasından.
float spared(float side, float above) {
	vec2 inside = STORY - abs(vec2(side, above - STORY_AT));
	return story == 0 ? 0.0 : 0.72 * smoothstep(-0.10, 0.60, min(inside.x, inside.y));
}

// Öne taşan taş, sırasındaki üç dört gözden sıvası dökülmüş birine geçer; hiçbiri dökülmemişse yüzün arkasına çekilir.
// `home` taşın modelde durduğu gözün ortası (masonry.py). Birkaç duvar tek parça olunca da (BrokenWall) her dört metre ayrı paneldir.
vec3 set_stone(vec3 at, vec2 home, int coat, float above, float world_height) {
	bool still = home.y > FIXED * 0.5;
	home.y -= still ? FIXED : 0.0;
	float panel = floor((home.x + 2.0) / 4.0) * 4.0;
	float row = floor(home.y / BRICK.y);
	float odd = mod(row, 2.0);
	float own = floor((home.x - panel + 2.0) / BRICK.x + 0.5 * odd + 0.25);
	float first = own > 2.5 + odd ? 3.0 + odd : odd;
	float count = own > 2.5 + odd && odd < 0.5 ? 4.0 : 3.0;
	float corner = panel - 2.0 + (0.5 - 0.5 * odd) * BRICK.x;
	float from = floor(hash(vec3(floor((run.x + (corner + first * BRICK.x) * run.y) * 8.0 + 0.3), row, run.z)) * count);
	bool covered = coat == PAPER || coat == RICH || ((coat == PANEL || coat == TILES) && home.y + above - BRICK.y * 0.5 < RAIL + 0.05);
	for (float k = 0.0; k < (covered ? 0.0 : still ? 1.0 : count); k++) {
		float middle = corner + (still ? own : first + mod(from + k, count)) * BRICK.x;
		if (fallen(vec2(run.x + middle * run.y, world_height + home.y), coat, home.y + above).x - spared(middle, home.y) > INSIDE) {
			return at + vec3(middle - home.x, 0.0, 0.0);
		}
	}
	return vec3(at.xy, sign(at.z) * (arched && abs(at.z) < 0.16 ? NICHE : FACE) - sign(at.z) * 0.04);
}

// Taş kuşağın çentikleri ahşapta olmaz: süpürgelik ve pervaz duvar boyunca düz gider.
bool boarded(inout vec3 at, inout vec3 normal, int coat) {
	bool band = at.y < SKIRT || at.y > CROWN;
	if (!band || (coat != PANEL && coat != PAPER && coat != RICH)) {
		return false;
	}
	if (abs(abs(mod(at.x, 2.0) - 1.0)) < 0.02 && abs(abs(at.z) - 0.43) < 0.012) {
		at.z = sign(at.z) * 0.5;
		at.y = abs(at.y - 0.32) < 0.02 ? NOSE.x : abs(at.y - 3.38) < 0.02 ? NOSE.y : at.y;
	}
	normal = abs(normal.x) > 0.5 && abs(normal.z) > 0.75 ? vec3(0.0, 0.0, sign(normal.z)) : normal;
	return true;
}

// Koyu ceviz. Mobilyadan koyudur ki dolaplar ve sandıklar önünde seçilsin.
vec3 walnut(float along, float height) {
	float grain = noise(vec3(along * 9.0, height * 0.9, 3.0)) * 0.5 + noise(vec3(along * 31.0, height * 1.7, 9.0)) * 0.5;
	return native(vec3(0.128, 0.060, 0.032)) * wood * (0.80 + grain * 0.42);
}

// Düz sıva: mala izleri, tek tük ince çatlak.
vec3 plaster(vec3 color, vec2 at, float blur) {
	float fine = smoothstep(0.030, 0.006, blur);
	// Uzaktan seçilmeyen hiç hesaplanmaz.
	if (fine > 0.0) {
		float bow = at.y + 0.10 * sin(at.x * 2.3 + sin(at.y * 1.7) * 2.0);
		color *= 1.0 + (rolling(vec2(at.x * 1.6, bow * 9.0), 6.0).x - 0.5) * 0.13 * fine;
		// Çatlak, geniş bir dalganın sınırında ilerler.
		float where = smoothstep(0.56, 0.72, rolling(at * 0.5, 47.0).x);
		if (where > 0.0) {
			float wave = rolling(at * 0.75, 41.0).x + 0.10 * rolling(at * 6.0, 43.0).x + 0.03 * rolling(at * 21.0, 45.0).x - 0.565;
			color *= 1.0 - 0.42 * on(0.0045 * where - abs(wave), blur * 0.8) * fine;
		}
	}
	return color;
}

// Sıvaya boyanmış resim ve orada ne kadar kaldığı (a): yer yer silinmiş, duvarın rengi altından görünür.
vec4 painted(float along, float height, float blur) {
	vec2 from = vec2(story > 0 ? inner_side : -inner_side, inner_height - STORY_AT);
	vec2 at = vec2(0.5, -0.25) * from / STORY + vec2(0.5, story == 1 || story == -1 ? 0.25 : 0.75);
	vec2 wide = dFdx(at);
	vec2 tall = dFdy(at);
	vec2 inside = STORY - abs(from);
	float edge = on(min(inside.x, inside.y), blur);
	if (edge <= 0.0) {
		return vec4(0.0);
	}
	float rubbed = smoothstep(0.56, 0.76, noise(vec3(along * 1.9, height * 1.9, 14.0)) * 0.75 + noise(vec3(along * 9.0, height * 9.0, 15.0)) * 0.25);
	return vec4(textureGrad(stories, at, wide, tall).rgb, edge * (0.92 - 0.45 * rubbed));
}

// Taş örgüsü. `own` parçanın kendi ölçüsünde, `at` dünyada; `lean` taşın yuvarlak kenarının eğimi. İki parçaya bölünen taşın
// iki yarısı aynı tondadır.
vec3 masonry(vec3 color, vec2 own, vec2 at, float blur, out vec2 lean) {
	float row = floor(own.y / BRICK.y);
	vec2 cell = vec2((own.x + 2.0) / BRICK.x + 0.5 * mod(row, 2.0), own.y / BRICK.y);
	vec2 from = (fract(cell) - 0.5) * BRICK;
	vec2 middle = at - vec2(from.x * run.y, from.y);
	float tone = hash(vec3(floor(middle * 8.0 + 0.3), run.z));
	color = stone_face(color, from.y / (BRICK.y * 0.5), at, tone, run.z, blur);
	lean = vec2(0.0);
	return stony > 0.5 ? color : stone_edge(color, from, BRICK, at, tone, blur, lean);
}

// Kuşağın köşesine uzaklık, m: artı duvara giden eğik yüzde, eksi odaya bakan dik yüzde.
float from_nose() {
	return inner_height < 2.0 ? inner_height - NOSE.x : NOSE.y - inner_height;
}

// Taş kuşak: iri bloklar. Modelin kuşağı tek metrelerde çentiklidir (yüzü orada 7 cm içeri girer), eğik yüzde çentik boyanan derzle
// sürer; iki çentiğin arasındaki derz bütünüyle boyadır, yeri her seferinde biraz kayar. Köşesi aşınmış, yer yer kopmuştur.
vec3 kerb(vec3 color, vec3 front, vec3 across, float along, float blur, out vec3 bend) {
	float fine = smoothstep(0.030, 0.006, blur);
	float part = floor((inner_side + 1.0) * 0.5) * 2.0;
	float from = (inner_side - part) * sign(run.y);
	vec3 seed = vec3(floor((run.x + part * run.y) * 2.0 + 0.5), step(2.0, inner_height), run.z);
	float off = from - (hash(seed) - 0.5) * 0.7;
	float side = sign(off);
	float tone = hash(seed + vec3(0.0, 4.0 + side, 0.0));
	float nose = from_nose();
	bool notch = abs(dot(world_normal, across)) > 0.3;
	color = stone_face(color, 0.0, vec2(along, inner_height * 1.3), tone, run.z + 5.0, blur);
	// En yakın derze uzaklık; `side` derzin hangi yanda olduğudur.
	float joint = min(abs(off), 1.0 - abs(from));
	side *= joint < abs(off) ? -1.0 : 1.0;
	color *= mix(0.42, 1.0, on(joint - 0.007, blur)) * (notch ? mix(0.55, 1.0, smoothstep(0.0, 0.10, 1.0 - abs(from))) : 1.0);
	// Kopan yer iki yüzlü bir çentiktir: biri sağa, öbürü sola bakar.
	const float EVERY = 0.62;
	float place = floor(along / EVERY);
	float luck = hash(vec3(place, seed.yz));
	float at = along - (place + 0.5 + (fract(luck * 31.0) - 0.5) * 0.5) * EVERY;
	float wide = mix(0.05, 0.14, fract(luck * 17.0));
	float deep = wide * 0.42;
	float bite = deep * (1.0 - abs(at) / wide) - abs(nose);
	float gone = luck < 0.5 ? on(bite, blur) * fine : 0.0;
	color *= 1.0 + 0.14 * smoothstep(0.045, 0.0, abs(nose)) * (1.0 - gone) * fine + gone * 0.20;
	float turn = mix(smoothstep(-0.05, 0.05, nose) * 0.7854, 0.3927, gone);
	vec3 shape = front * cos(turn) + vec3(0.0, sin(turn) * (inner_height < 2.0 ? 1.0 : -1.0), 0.0);
	shape -= across * mix(side * smoothstep(0.050, 0.004, joint) * 0.7, sign(at) * 0.45, gone);
	bend = notch ? vec3(0.0) : (shape - world_normal) * fine;
	return color;
}

// Ahşap süpürgelik ve tavan pervazı. Model dümdüz eğimlidir; silmeyi ışığın eğimi biçimlendirir: düz tahta, çizgi, yuvarlak
// burun, oyuk, boncuk. `bead` boncuğun payı: hazine odasında yaldızlanır.
vec3 moulding(vec3 color, vec3 front, float blur, out vec3 bend, out float bead) {
	float nose = from_nose();
	float deep = nose * 1.414;          // eğik yüzde, köşeden duvara
	float fine = smoothstep(0.024, 0.006, blur);
	float round_ = on(nose + 0.055, blur);
	float ledge = on(nose, blur);
	float cove = on(deep - 0.030, blur);
	float groove = on(deep - 0.262, blur);
	bead = on(deep - 0.280, blur);
	float hollow = clamp((deep - 0.030) / 0.232, 0.0, 1.0);
	float turn = mix(0.0, mix(-0.9, 1.1, clamp(nose / 0.055 + 1.0, 0.0, 1.0)), round_);
	turn = mix(turn, 1.35, ledge);
	turn = mix(turn, mix(1.35, 0.08, hollow), cove);
	turn = mix(turn, mix(-0.7, 1.3, clamp((deep - 0.280) / 0.074, 0.0, 1.0)), groove);
	float shade = 1.0 - 0.55 * stripe(nose, -0.069, 0.014, blur);
	shade *= mix(1.0, 1.0 - 0.34 * sin(hollow * 3.1416), cove * (1.0 - groove)) * (1.0 - 0.5 * (groove - bead));
	float way = inner_height < 2.0 ? 1.0 : -1.0;
	bend = (front * cos(turn) + vec3(0.0, sin(turn) * way, 0.0) - world_normal) * fine;
	bead *= fine;
	return color * mix(1.0, shade, fine);
}

// Duvar kâğıdının soyulan köşesi. Kâğıt şerit şerit yapıştırılmıştır; kiminin üst köşesi ayrılıp öne kıvrılmış, kiminin alt köşesi
// kalkmıştır. Altından sıva çıkar, kıvrılan yerde kâğıdın arkası görünür: kat çizgisinden aynalanan köşe.
vec3 peeled(vec3 paper, vec3 wall, vec3 across, float along, float blur, out vec3 bend) {
	const float EVERY = 2.64;   // m; üç şerit
	const float TIP = 0.09;     // m, kâğıdın ucunun yuvarlağı
	bend = vec3(0.0);
	float place = floor(along / EVERY + 0.5);
	float above = step(2.0, inner_height);
	float luck = hash(vec3(place, run.z + above * 7.0, 12.0));
	if (luck > mix(0.16, 0.45, above)) {
		return paper;
	}
	float side = fract(luck * 53.0) < 0.5 ? -1.0 : 1.0;
	float size = mix(0.70, 1.0, fract(luck * 97.0)) * mix(0.40, 1.0, above);
	vec2 at = vec2((along - place * EVERY) * side, above > 0.5 ? CROWN - inner_height : inner_height - SKIRT);
	vec2 legs = vec2(mix(0.52, 0.84, fract(luck * 31.0)), mix(0.75, 1.20, fract(luck * 17.0))) * size;  // kat çizgisinin kestiği yerler
	vec2 away = normalize(legs.yx);
	float off = dot(at, away) - legs.x * away.x;     // kat çizgisinden odanın içine; eksisi soyulan köşe
	float fine = smoothstep(0.030, 0.006, blur);
	off += (rolling(vec2(along, inner_height) * 5.0, luck * 40.0).x - 0.5) * 0.030 * fine * smoothstep(0.0, 0.03, abs(off));
	vec2 fold = at - 2.0 * off * away;               // kâğıdın bu noktaya kıvrılan yeri
	float inside = min(min(fold.x, fold.y), TIP - length(max(TIP - fold, 0.0)));
	float flap = on(off, blur) * on(inside, blur);
	float gone = on(-off, blur) * on(min(at.x, at.y), blur);
	// Kıvrım yuvarlaktır: kat yerinde yana bakar, ucu duvardan uzaklaşıp gölge düşürür.
	float deep = legs.x * away.x;
	float curl = clamp(off / deep, 0.0, 1.0);
	vec2 cast = fold - vec2(-0.03, 0.05) * (0.3 + curl);
	float shade = smoothstep(-0.08, 0.05, min(cast.x, cast.y)) * step(0.0, off) * smoothstep(1.35, 1.0, off / deep);
	paper *= 1.0 - 0.45 * shade * fine;
	// Altındaki sıva: kâğıdın dibinde gölge, üstünde tutkal izleri.
	float glue = smoothstep(0.45, 0.62, rolling(vec2(along * 5.0, inner_height * 16.0), 23.0).x);
	wall *= mix(1.0, 0.84, glue * fine) * mix(1.0, 0.50, smoothstep(0.07, 0.0, -off) * fine) * mix(1.0, 0.65, smoothstep(0.03, 0.0, min(at.x, at.y)) * fine);
	vec3 back = mix(native(vec3(0.50, 0.44, 0.34)), paint, 0.16) * mix(0.66, 1.06, smoothstep(0.0, 0.45, curl));
	bend = (across * (side * away.x) + vec3(0.0, above > 0.5 ? -away.y : away.y, 0.0)) * mix(-0.85, 0.35, smoothstep(0.0, 0.6, curl)) * flap * fine;
	return mix(mix(paper, wall, gone), back, flap);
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
	float bare = 0.0;
	float wear = 1.0 + (patches - 0.5) * 0.22;
	float told = 0.0;   // resmin örttüğü
	if (stony > 0.5 || (facing > 0.5 && light > DARK && inner_depth < FACE && kind != PAPER && kind != RICH && (height > RAIL - blur || (kind != PANEL && kind != TILES)))) {
		vec2 place = vec2(along, world_position.y);
		float fine = smoothstep(0.030, 0.006, blur);
		vec3 hole = vec3(1.0, 0.0, 0.0);
		float soft = 0.0;
		bare = 1.0;
		if (stony < 0.5) {
			hole = fallen(place, kind, height);
			hole.x -= spared(inner_side, inner_height);
			if (fine > 0.0) {
				hole += (rolling(place * 9.0, 71.0) - vec3(0.5, 0.0, 0.0)) * vec3(0.08, vec2(0.72)) * fine;
			}
			soft = max(length(hole.yz) * blur, 0.0002);   // kenar her yerde bir ekran noktası kadar yumuşar
			bare = on(hole.x, soft);
		}
		vec3 coated = coat.color;
		if (bare < 1.0) {
			if (story != 0) {
				vec4 picture = painted(along, height, blur);
				told = picture.a;
				coated = mix(coated, picture.rgb * native(vec3(0.42 + light * 2.4)) * wear, told);
			}
			coated = plaster(coated, vec2(along, height), blur);
		}
		vec2 lean = vec2(0.0);
		vec3 stones = bare > 0.0 ? masonry(coat.color, vec2(inner_side, inner_height), place, blur, lean) : coat.color;
		if (stony < 0.5) {
			// Sıvanın kalınlığı: üst kenarı altındaki taşa gölge düşürür, alt kenarının sırtı ışık alır.
			float above = on(hole.x + hole.z * LIP, soft * 2.0);
			stones *= 1.0 - 0.55 * (1.0 - above) * fine;
			coated *= 1.0 + 0.25 * above * fine;
		}
		coat.color = mix(coated, stones, bare);
		coat.bend = (across * (lean.x * run.y) + vec3(0.0, lean.y, 0.0)) * bare;
	} else if (light > DARK && inner_height > SKIRT && inner_height < CROWN && facing < 0.5 && abs(world_normal.y) < 0.3) {
		coat.color = quoins(coat.color, inner_depth, inner_height, blur);
	}
	bool trim = light < DARK && (inner_height < SKIRT || inner_height > CROWN);
	vec3 front = vec3(world_normal.x, 0.0, world_normal.z) / max(length(world_normal.xz), 0.001);
	if (trim && facing > 0.5 && (kind == BARE || kind == TILES || kind == BAND || kind == DAMP)) {
		coat.color = kerb(coat.color, front, across, along, blur, coat.bend);
	}
	if (kind == BARE) {
		return coat;
	}
	if (kind == DAMP) {
		float wet = smoothstep(1.7, 0.1, height + (noise(vec3(along * 0.9, height * 0.5, 1.0)) - 0.5) * 2.4);
		float streak = smoothstep(0.58, 0.80, noise(vec3(along * 3.2, height * 0.22, 5.0))) * smoothstep(0.6, 3.6, height);
		coat.color *= 1.0 - 0.28 * wet - 0.22 * streak;
		float moss = noise(vec3(along * 1.7, height * 1.9, 2.0)) * 0.7 + noise(vec3(TURNED * vec2(along, height) * 7.0, 4.0)) * 0.3 + wet * 0.12 - 0.65;
		coat.color = overgrown(coat.color, growth, moss - 0.30 * smoothstep(0.5, 2.3, height), vec2(along, height), blur);
		return coat;
	}
	if (kind == BAND) {
		// Boyanın üst kenarı ip çekilmiş gibi düzdür; sıvayla birlikte dökülür.
		float low = on(RAIL - 0.08 - height, blur) * (trim ? 0.0 : 1.0);
		vec3 tinted = paint * (0.55 + light * 2.1) * wear;
		coat.color = mix(coat.color, tinted, low * (1.0 - bare) * (0.88 - 0.30 * smoothstep(0.60, 0.72, noise(vec3(along * 2.6, height * 2.6, 8.0)))));
		coat.color = mix(coat.color, thread * 0.55 * wear, stripe(height, RAIL - 0.02, 0.045, blur) * 0.8 * (1.0 - bare));
		return coat;
	}
	if (trim) {
		if (kind == TILES) {
			return coat;
		}
		// Kuşaklar da ahşaba döner: süpürgelik ve tavan pervazı.
		coat.color = walnut(along, height) * wear * mix(0.78, 1.0, facing);
		coat.gloss = 1.0;
		if (facing > 0.5) {
			float bead;
			coat.color = moulding(coat.color, front, blur, coat.bend, bead);
			coat.color = mix(coat.color, thread * 0.50, bead * (kind == RICH ? 1.0 : 0.0));
		}
		return coat;
	}
	if (stony > 0.5 || facing < 0.5 || light < DARK || inner_depth > LEDGE) {
		return coat;  // pencerenin pervazı ve taş çerçevesi boyanmaz
	}
	vec3 bend = vec3(0.0);
	if (kind == PANEL || kind == TILES) {
		// Üstte odanın renginde badana, sıvanın kaldığı yerde; mutfakta taş çıplak kalır.
		float above = on(height - RAIL, blur);
		vec3 wash = mix(coat.color, paint * (0.42 + light * 2.4) * wear, kind == PANEL ? 0.62 * (1.0 - bare) * (1.0 - told) : 0.0);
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
		coat.color = peeled(color, plaster(stone_color, vec2(along, height), blur), across, along, blur, coat.bend);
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
