// Döşemenin ayrıntısı: her tahtanın ve taşın kendi tonu, damarı, aşınması; mutfakta çini, bodrumda yosun. Ölçüler metredir
// ve yan yana parçalarda sürer, hiçbiri yeni parça eklemez. `LAWN` tanımlıysa yalnız çimdir (`castle_lawn.gdshader`),
// `RAFTERS` tanımlıysa yalnız tavandır (`castle_ceiling.gdshader`). Döşeme modelleri 4 m'lik karelerdir: tahtalar
// 2 × 0,5 m, her ikinci sıra yarım tahta kayık; taşlar 2 m arayla sekizgen, köşelerinde küçük baklava.
#include "lawn.gdshaderinc"

const int BOARDS = 1;
const int STONES = 2;
const int EARTH = 3;
const int STEPS = 4;
const int CEILING = 6;

// Sırası `RoomWalls.Coat` ile aynıdır.
const int BARE = 0;     // ambar, sahne arkası, açık hava: bakımsız
const int PANEL = 1;    // salon
const int PAPER = 2;    // yatak odası: bal rengi
const int TILES = 3;    // mutfak: sırlı çini
const int BAND = 4;     // taş döşeli büyük salon
const int DAMP = 5;     // bodrum: yosun ve ıslaklık
const int RICH = 6;     // hazine odası: damarlı mermer

const float TOP = 0.045;       // m, tahtanın ve taşın üst yüzü bunun yukarısındadır
const float FLAT = 0.95;       // üst yüzün normali bundan diktir; oluğun yanları eğiktir
const float PLANK = 0.5;       // m, tahtanın eni; boyu 2 m
const float GEM = 0.625;       // m, baklavanın ortasından köşesine
const float WALL_HALF = 0.26;  // m, duvarın karenin içine giren yarısı
const float RISE = 0.2;        // m, basamağın yüksekliği; derinliği 0,3 m
const float RUNNER = 0.62;     // m, merdiven halısının yarı eni
const float HEM = 0.45;        // m, duvardan kakma kenara; duvarın dibi 0,24 m çıkar, tahta eki içteki çizginin altında kalır

uniform vec3 thread : source_color = vec3(0.95, 0.88, 0.72);
uniform vec3 growth : source_color = vec3(0.39, 0.48, 0.27);
uniform vec3 carpet : source_color = vec3(0.45, 0.08, 0.10);
#ifdef LAWN
uniform vec3 soil : source_color = vec3(0.38, 0.32, 0.25);
// Çimin içindeki küçük çiçekler; saydamlığı sıfırsa bitmezler.
uniform vec4 buds : source_color = vec4(1.0, 1.0, 1.0, 1.0);
#endif
// Döşemenin cinsi ve odanın kaplaması.
instance uniform ivec2 laid = ivec2(0);
// Karenin hangi kenarında ve köşesinde duvar var: -x, +x, -z, +z, sonra köşeler (-x -z, +x -z, -x +z, +x +z).
instance uniform int rim = 0;
#ifndef LAWN
#ifndef RAFTERS
// Toprağın hangi taşları gömülür: üstüne eşya konan ya da bir şey serilen; her taşa bir ikili basamak.
instance uniform int sunk = 0;
#endif
#endif
instance uniform vec3 paint : source_color = vec3(0.5);

varying vec3 spot;             // karenin ortasından
varying vec3 spot_normal;
// Modelin kendi rengi: köşede okunur, her noktada dokuya bakılmaz.
varying vec3 dyed;
varying flat vec2 origin;      // karenin dünyadaki yeri

#ifndef LAWN
#ifndef RAFTERS
// Toprak modelinin taşları, sırası `RoomFloors.STONES` ile aynıdır: karenin ortasından yeri ve yarıçapı, m.
const vec3 ROCKS[8] = {
	vec3(1.07, -1.29, 0.22), vec3(-1.4, -0.85, 0.24), vec3(0.44, 0.4, 0.09), vec3(-1.0, -1.32, 0.17),
	vec3(1.29, 1.55, 0.1), vec3(1.1, 1.23, 0.18), vec3(0.75, -1.17, 0.1), vec3(-0.83, 1.25, 0.1)
};

// Bu köşe gömülen bir taşın mı?
bool is_sunk(vec2 at) {
	int own = 0;
	float best = 1.0;
	for (int i = 0; i < ROCKS.length(); i++) {
		float far = distance(at, ROCKS[i].xy) - ROCKS[i].z;
		if (far < best) {
			best = far;
			own = i;
		}
	}
	return best < 0.08 && (sunk >> own & 1) == 1;
}

// Modelin toprağı tahtadan ve taştan 3 cm alçaktır, üstündeki eşya havada dururdu; taşların tepesi yerinde kalır.
float risen(float y) {
	return y < 0.01 ? y : mix(0.047, 0.109, (y - 0.02) / 0.089);
}
#endif
#endif

struct Bed {
	vec3 color;
	float rough;    // eksi: değişmez
	float level;    // 1: yüzey düz sayılır
	vec3 bend;      // normale eklenir, dünyada
};

// En yakın duvarın yüzüne uzaklık. Duvarı komşu karede olan köşe de sayılır ki kare sınırı belli olmasın.
float from_wall(vec2 at) {
	vec4 left = vec4(at.x + 2.0, 2.0 - at.x, at.y + 2.0, 2.0 - at.y);
	float near = 4.0;
	for (int i = 0; i < 4; i++) {
		if ((rim & (1 << i)) != 0) {
			near = min(near, left[i]);
		}
		if ((rim & (16 << i)) != 0) {
			near = min(near, length(vec2(left[i & 1], left[2 + (i >> 1)])));
		}
	}
	return near - WALL_HALF;
}

// Bir ekran noktasının düz yüzeyde x ve z boyunca kapladığı yer, m. `sight`: bakış yönü, `dot_size`: yüzey tam karşıdayken.
vec2 footprint(vec3 sight, float dot_size) {
	vec2 slant = sight.xz / max(abs(sight.y), 0.02);
	return dot_size * sqrt(1.0 + slant * slant);
}

// Yarı eni `half_wide` olan yarığın, ortasından `off` uzaktaki noktada kapladığı pay.
float covered(float off, float half_wide, float across) {
	return clamp(0.5 + (half_wide - off) / across, 0.0, min(1.0, 2.0 * half_wide / across));
}

#ifdef LAWN
// Çim: yamalar, fırça izi gibi otlar, tek tük çiçek. Patika aynı yüzeydedir: çakıllı toprak, kenarında çimin gölgesi.
Bed lawn(vec3 color, float blur, float near) {
	Bed bed = Bed(color, 1.0, 0.0, vec3(0.0));
	vec2 at = world_position.xz;
	if (spot.y > 0.03 || world_normal.y < 0.9) {
		bed.color = color * lawn_tone(at);
		return bed;  // modelin kendi otları
	}
	float fine = smoothstep(0.030, 0.006, blur);
	float inside = trail_depth(at);
	vec3 sod = brushed(color * lawn_tone(at), at, blur);
	if (buds.a > 0.0) {
		vec2 cell = floor(at / 0.55);
		float seed = sod_hash(cell + 40.0);
		// Çiçekler yer yer kümelenir.
		if (seed > 0.45 && sod_noise(cell * 0.21 + 60.0) > 0.60) {
			vec2 from = at - (cell + 0.5 + (vec2(sod_hash(cell + 50.0), sod_hash(cell + 70.0)) - 0.5) * 0.7) * 0.55;
			float far = length(from);
			float round = 0.030 + 0.010 * cos(atan(from.y, from.x) * 5.0 + seed * 20.0);
			sod *= 1.0 - 0.30 * smoothstep(0.065, 0.030, far) * fine;
			sod = mix(sod, buds.rgb * 0.82, on(round - far, blur));
			sod = mix(sod, native(vec3(0.75, 0.45, 0.08)), on(0.011 - far, blur));
		}
	}
	if (inside > -0.14) {
		vec3 dirt = trodden_soil(soil, stone, at, inside, blur);
		sod *= 1.0 + 0.16 * smoothstep(-0.12, -0.01, inside);
		sod = mix(sod, dirt, on(inside, max(blur, 0.008)));
	}
	bed.color = sod * (1.0 - 0.40 * smoothstep(0.55, 0.0, near));
	return bed;
}

Bed floor_bed(vec3 color, float patches, float reach, vec2 across, float edge_on) {
	return lawn(color, max(length(fwidth(world_position.xz)), 0.002) * 0.5, from_wall(spot.xz));
}
#else
#ifdef RAFTERS
const float BEAM = 0.09;     // m, kirişin yarı eni; kirişler 1 m arayla z boyunca, tahtalar x boyunca uzanır
const float GAP = 0.010;     // m, iki tahtanın arasındaki yarık
const float DEEP = 0.18;     // m, kirişin yüksekliği
const vec3 BOARD = vec3(0.266, 0.074, 0.042);   // tahtanın atlastaki rengi; yarığın içi de bununla başlar
// Şatonun kirişlere boyanan deseni (`beam_strips.py`): kırmızısı ip, yeşili vurgu, mavisi zemin. Üst yarısı kirişin yanıdır.
uniform sampler2D folk : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec3 accent : source_color = vec3(0.8, 0.3, 0.2);

// `at.x` kiriş boyunca, `side` ortasından yana; `bare` damarı çizilmemiş tahtadır.
vec3 folk_painted(vec3 color, vec3 bare, float along, float side, float seed) {
	bool under = world_normal.y < -0.9;
	if (!under && abs(world_normal.y) > 0.2) {
		return color;   // pahlı köşe çıplak kalır
	}
	// Yandan bakana desen iki yüzde de soldan sağa akar.
	vec2 uv = under ? vec2(along, 1.5 - side / DEEP) * 0.5 : vec2(-sign(side) * along, -spot.y / DEEP) * 0.5;
	uv.y = clamp(uv.y, under ? 0.505 : 0.005, under ? 0.995 : 0.495);
	vec2 step_x = vec2(dFdx(spot.z), dFdx(spot.x + spot.y) / DEEP) * 0.5;
	vec2 step_y = vec2(dFdy(spot.z), dFdy(spot.x + spot.y) / DEEP) * 0.5;
	vec3 ink = textureGrad(folk, uv, step_x, step_y).rgb;
	if (max(ink.r, max(ink.g, ink.b)) < 0.01) {
		return color;
	}
	// Eski boya: damar altından görünür, yer yer dökülmüştür.
	float kept = 1.0 - 0.80 * smoothstep(0.60, 0.72, noise(vec3(along * 2.4 + seed * 50.0, side * 13.0 + spot.y * 13.0, 6.0)) * 0.7 + noise(vec3(along * 11.0, side * 40.0 + spot.y * 40.0, seed * 30.0)) * 0.3);
	vec3 timbered = linear_color(color);
	float tone = clamp(dot(timbered, vec3(0.3, 0.55, 0.15)) / max(dot(linear_color(bare), vec3(0.3, 0.55, 0.15)), 0.001), 0.55, 1.25);
	timbered = mix(timbered, linear_color(paint) * 0.55 * tone, ink.b * kept * 0.88);
	timbered = mix(timbered, linear_color(thread) * 0.62 * tone, ink.r * kept);
	return native(mix(timbered, linear_color(accent) * 0.58 * tone, ink.g * kept));
}

// Uzakta bir noktadan ince kalan yarığın içi gölgededir; kimi noktaya düşer kimine düşmez, tavan nokta nokta karalanırdı. Orada
// tahtalar kapanana dek genişler, yarığı `floor_bed` boyar.
vec2 widened(vec2 at, vec2 across) {
	float seam = round(at.y / PLANK) * PLANK;
	return vec2(at.x, mix(at.y, seam, smoothstep(GAP * 0.4, GAP, across.y) * step(abs(at.y - seam), GAP * 0.6)));
}

// Kirişin yanı, tahtaya değdiği çizgide tahtadan yukarıda okunabilir: yalnız yüksekliğe bakılırsa orası yarık sanılır.
bool is_beam() {
	return spot.y < -0.001 || (abs(spot_normal.x) > 0.5 && abs(spot.x) < 1.9);
}

// Tavan: tahtaların ve kirişlerin damarı, kirişin dibinde gölge. Yatak odasında tahtalar kireç badanalı ve yıldızlı,
// hazine odasında boyalı ve yaldızlıdır.
Bed floor_bed(vec3 color, float patches, float reach, vec2 across, float edge_on) {
	Bed bed = Bed(color, -1.0, 0.0, vec3(0.0));
	if (world_normal.y > 0.5) {
		return bed;
	}
	float blur = max(length(fwidth(spot)), 0.002) * 0.5;
	float fine = smoothstep(0.030, 0.006, blur);
	float slot = floor(spot.x) + 0.5;
	float side = spot.x - slot;
	bool aged = laid.y == BARE || laid.y == DAMP;
	if (is_beam()) {
		float seed = hash(vec3(origin.x + slot, 11.0, floor(origin.y / 8.0)));
		float other = hash(vec3(floor(origin.y / 8.0), 29.0, origin.x + slot));
		color *= mix(0.84, 1.14, seed);
		vec3 bare = color;
		vec2 at = vec2(fract((origin.y + spot.z) / 8.0) * 8.0 - 4.0, side + spot.y * sign(side));
		color = timber(color, at, seed, other, blur);
		// Keser izleri ve kuruyunca açılan yarık.
		color *= 1.0 + (noise(vec3(at.x * 3.6, side * 5.0, seed * 20.0)) - 0.5) * 0.22;
		float split = side + (noise(vec3(at.x * 1.6, seed * 9.0, 4.0)) - 0.5) * 0.10 - (seed - 0.5) * 0.06;
		float open = 0.007 * smoothstep(0.50, 0.75, noise(vec3(at.x * 0.55, other * 40.0, 8.0)));
		color *= 1.0 - 0.60 * on(open - abs(split), blur) * step(0.0005, open) * step(world_normal.y, -0.9);
		if (!aged) {
			color = folk_painted(color, bare, at.x, side, seed);
		}
		// Pahlı köşesi açılmıştır.
		float bevelled = smoothstep(0.95, 0.80, -world_normal.y) * step(0.3, -world_normal.y);
		color *= 1.0 + 0.16 * bevelled;
		bed.level = bevelled * edge_on;   // yandan görünen pah bir noktadan incedir, ışıkta kesik kesik parlardı
		if (laid.y == RICH) {
			color = mix(color, thread * 0.62, bevelled * 0.85);
		}
		color *= 1.0 - 0.38 * smoothstep(-0.075, 0.0, spot.y);
		bed.rough = mix(0.78, 0.58, seed);
	} else {
		float row = floor((spot.z + 2.0) / PLANK);
		float shift = mod(row, 2.0);
		// Ek yerleri kirişlerin üstündedir, görünmez.
		float piece = floor((origin.x + spot.x + 1.5 - shift) * 0.5);
		vec2 id = vec2(piece, origin.y + row * PLANK);
		float seed = hash(vec3(id, 5.0));
		float other = hash(vec3(id.yx, 17.0));
		vec2 at = vec2(origin.x + spot.x + 0.5 - shift - piece * 2.0, spot.z + 2.0 - (row + 0.5) * PLANK);
		// Yarık bir noktadan inceyken kimi noktaya düşer kimine düşmez, tavan nokta nokta görünürdü. Uzakta yarık da
		// tahta gibi boyanır, karanlığı payı kadar iki yana yayılır.
		bool edge_on = world_normal.y > -0.5;
		float in_gap = spot.y > 0.012 || edge_on ? 1.0 : 0.0;
		float close = smoothstep(GAP, GAP * 0.4, across.y);
		vec3 dark = color * (edge_on ? 0.36 : 0.08);
		color *= mix(0.80, 1.16, seed) * mix(vec3(1.05, 1.0, 0.90), vec3(0.95, 1.0, 1.08), other);
		color = timber(color, at, seed, other, blur);
		float edge = PLANK * 0.5 - abs(at.y);
		color *= 1.0 - 0.18 * smoothstep(0.045, 0.0, edge) * fine;
		vec2 mark = vec2(side > 0.0 ? side - 0.5 : side + 0.5, at.y);   // iki kirişin arasındaki göz
		if (laid.y == PAPER) {
			float worn = 0.74 - 0.20 * other - 0.30 * smoothstep(0.62, 0.80, noise(vec3(at * vec2(2.2, 11.0) + seed * 30.0, 14.0)));
			color = mix(color, mix(native(vec3(0.60, 0.53, 0.43)), paint, 0.25) * (0.88 + 0.2 * seed), worn);
			float turn = atan(mark.y, mark.x) + other * 6.283;
			float star = 0.082 * (0.72 + 0.28 * cos(turn * 5.0)) - length(mark);
			color = mix(color, paint * 0.62, on(star, blur) * step(0.45, hash(vec3(round(spot.x) + origin.x, id.y, 3.0))) * 0.85);
		} else if (laid.y == RICH) {
			color = mix(color, paint * (0.80 + 0.35 * seed), 0.86);
			float gem = 0.115 - abs(mark.x) - abs(mark.y);
			color = mix(color, thread * 0.60, max(on(gem, blur) - on(gem - 0.035, blur), on(gem - 0.075, blur)));
			color = mix(color, thread * 0.55, stripe(abs(side), 0.135, 0.018, blur));
		}
		color = mix(color, dark, mix(covered(edge, GAP * 0.5, across.y), in_gap, close));
		bed.rough = in_gap * close > 0.5 ? 1.0 : -1.0;
		bed.level = in_gap * (1.0 - close);
		color *= 1.0 - 0.46 * smoothstep(BEAM + 0.17, BEAM, abs(side));
	}
	if (aged) {
		color = mix(color, vec3(dot(color, vec3(0.3, 0.55, 0.15))) * vec3(1.05, 1.0, 0.92), 0.35);
		color *= 1.0 - 0.30 * smoothstep(0.52, 0.66, noise(vec3((origin + spot.xz) * 0.6, 21.0)));
	}
	bed.color = color * (1.0 - 0.36 * smoothstep(0.70, 0.0, from_wall(spot.xz)));
	return bed;
}
#else
float dot_at(vec2 at, vec2 centre, float radius, float blur) {
	return on(radius - length(at - centre), blur);
}

// Oturulan odaların döşemesini duvar boyunca dolaşan kakma: iki koyu çizgi, arasında bir baklava bir nokta.
vec3 inlaid(vec3 color, float near, float blur) {
	float in_hem = near - HEM;
	if (in_hem < -blur || in_hem > 0.32 + blur) {
		return color;
	}
	vec4 left = vec4(spot.x + 2.0, 2.0 - spot.x, spot.z + 2.0, 2.0 - spot.z);
	for (int i = 0; i < 4; i++) {
		left[i] += (rim & (1 << i)) != 0 ? 0.0 : 9.0;
	}
	// Sıra, en yakın duvar boyunca sürer.
	float along = min(left.x, left.y) < min(left.z, left.w) ? world_position.z : world_position.x;
	float fine = smoothstep(0.040, 0.010, blur);
	vec3 walnut = color * vec3(0.40, 0.34, 0.33);
	vec3 maple = color * vec3(2.05, 1.95, 1.60) + 0.012;
	color = mix(color, walnut, 0.90 * max(stripe(in_hem, 0.0, 0.030, blur), stripe(in_hem, 0.275, 0.030, blur)));
	vec2 bead = vec2((fract(along / 0.5) - 0.5) * 0.5, in_hem - 0.1525);
	float gem = 0.105 - abs(bead.x) * 0.70 - abs(bead.y);
	color = mix(color, maple, on(gem, blur) * mix(0.5, 1.0, fine));
	color = mix(color, walnut, on(gem - 0.060, blur) * fine);
	return mix(color, walnut, on(0.020 - length(vec2(0.25 - abs(bead.x), bead.y)), blur) * fine);
}

const float GROOVE = 0.025;    // m, tahtaların arasındaki pahlı oluğun yarı eni

// Uzakta bir noktadan ince kalan oluk kimi noktaya düşer kimine düşmez, döşeme nokta nokta karalanırdı. Orada tahtalar
// kapanana dek genişler, oluğu `boards` boyar. x: tahtanın başındaki, y: yanındaki oluk; 0: model, 1: boya.
vec2 closing(vec2 across) {
	return smoothstep(vec2(0.020), vec2(0.026), across);
}

vec2 widened(vec2 at, vec2 across) {
	vec2 seam = vec2(round(at.x), round(at.y / PLANK) * PLANK);
	return mix(at, seam, closing(across) * step(abs(at - seam), vec2(GROOVE + 0.003)));
}

Bed boards(vec3 color, float blur, float near, float old, vec2 across, float edge_on) {
	Bed bed = Bed(color, -1.0, 0.0, vec3(0.0));
	float row = floor((spot.z + 2.0) / PLANK);
	float shift = mod(row, 2.0);
	vec2 centre = vec2((floor((spot.x + shift) * 0.5) + 0.5) * 2.0 - shift, (row + 0.5) * PLANK - 2.0);
	vec2 at = spot.xz - centre;
	vec2 off = vec2(1.0, PLANK * 0.5) - abs(at);   // tahtanın kenarına
	vec2 id = origin + centre;
	float seed = hash(vec3(id, 5.0));
	float other = hash(vec3(id.yx, 17.0));
	// Her tahta ayrı kesilmiştir: kimi koyu, kimi bal rengi.
	color *= mix(0.76, 1.20, seed) * mix(vec3(1.06, 1.0, 0.88), vec3(0.94, 1.0, 1.10), other);
	if (laid.y == BARE) {
		color = mix(color, vec3(dot(color, vec3(0.3, 0.55, 0.15))) * vec3(1.05, 1.0, 0.92), 0.30);
	} else if (laid.y == PAPER) {
		color *= vec3(1.10, 1.03, 0.92);
	}
	if (spot_normal.y > FLAT) {
		float fine = smoothstep(0.030, 0.006, blur);
		color = timber(color, at, seed, other, blur);
		// Uçlarda ikişer çivi.
		vec2 nail = vec2(abs(at.x) - 0.915, abs(at.y) - 0.135);
		color *= 1.0 - 0.62 * dot_at(nail, vec2(0.0), 0.017, blur);
		color *= 1.0 + 0.55 * dot_at(nail, vec2(-0.005, -0.006), 0.006, blur) * fine;
		// Kenarı basıla basıla açılmıştır.
		float edge = min(1.0 - abs(at.x), PLANK * 0.5 - abs(at.y));
		color *= 1.0 + 0.16 * stripe(edge, 0.020, 0.022, blur * 1.5);
		// Ortadan geçilir, diplerde toz birikir.
		float trodden = smoothstep(0.35, 1.7, near) * smoothstep(0.42, 0.70, old);
		color *= 1.0 + 0.16 * trodden;
		bed.rough = mix(0.70, 0.46, seed) + (laid.y == BARE ? 0.22 : 0.0) - 0.10 * trodden;
		if (laid.y != BARE && laid.y != DAMP) {
			color = inlaid(color, near, blur);
		}
		vec2 share = smoothstep(vec2(0.017), vec2(0.021), across) * vec2(covered(off.x, GROOVE * 0.85, across.x), covered(off.y, GROOVE * 0.85, across.y));
		bed.level = max(share.x, share.y);
		color *= 1.0 - 0.60 * bed.level;
	} else {
		// Oluğun ışığa dönük yanı uzakta, bakana yandan duruyorsa yakında da bir iki noktadır; nokta nokta parlardı. Orada iki
		// yanı da boyalı oluk gibi tek renk olur.
		vec2 share = smoothstep(vec2(0.005), vec2(0.012), across);
		bed.level = max(off.x < off.y ? share.x : share.y, edge_on);
		color *= 1.0 - 0.45 * bed.level;   // bu oluğa tahtanın gölgesi de düşer
		bed.rough = 0.62;
	}
	bed.rough = mix(bed.rough, 1.0, bed.level);
	bed.color = color * (1.0 - 0.34 * smoothstep(0.55, 0.0, near));
	return bed;
}

Bed stones(vec3 color, float blur, float near, float old, float patches) {
	Bed bed = Bed(color, -1.0, 0.0, vec3(0.0));
	vec2 gem_at = spot.xz - (floor(spot.xz * 0.5) * 2.0 + 1.0);
	float corner = abs(gem_at.x) + abs(gem_at.y);
	bool gem = corner < GEM;
	vec2 centre = gem ? spot.xz - gem_at : floor(spot.xz * 0.5 + 0.5) * 2.0;
	vec2 at = spot.xz - centre;
	vec2 id = origin + centre;
	float seed = hash(vec3(id, 3.0));
	float other = hash(vec3(id.yx, 23.0));
	float edge = (gem ? GEM - corner : min(corner - GEM, (1.0 - max(abs(at.x), abs(at.y))) * 1.414)) * 0.7071;
	float fine = smoothstep(0.030, 0.006, blur);
	bool seam = spot_normal.y < FLAT;
	float moss = -1.0;
	if (laid.y == DAMP || laid.y == BARE) {
		// Yosun önce derzlere, sonra duvar diplerine tutunur; geçilen yerde tutunamaz.
		float reach = (laid.y == DAMP ? 0.0 : -0.06) + 0.20 * smoothstep(1.5, 0.1, near) + (seam ? 0.22 : 0.16 * smoothstep(0.12, 0.0, edge));
		float clump = noise(vec3(world_position.xz * 1.3, 2.0)) * 0.72 + noise(vec3(TURNED * world_position.xz * 8.0, 4.0)) * 0.28;
		moss = clump + reach - 0.77;
	}
	if (!seam) {
		color *= mix(0.88, 1.15, seed) * mix(vec3(1.05, 1.0, 0.93), vec3(0.96, 1.0, 1.06), other);
		float speck = noise(vec3(world_position.xz * 21.0, 6.0)) - 0.5;
		vec3 plain = color * (1.0 + speck * 0.10 * fine);
		if (laid.y == TILES) {
			vec3 tint = mix(paint, vec3(dot(paint, vec3(0.3, 0.55, 0.15))), 0.25) * 0.72;
			plain = (gem ? tint : native(vec3(0.36, 0.33, 0.28)) * stone) * mix(0.88, 1.10, seed) * (1.0 + (patches - 0.5) * 0.20);
			if (!gem) {
				plain = mix(plain, tint, 0.85 * stripe(edge, 0.10, 0.028, blur));
			}
			bed.rough = 0.34;
		} else if (laid.y == RICH) {
			// Mermerin damarları her taşta başka yöne akar.
			float turn = other * 6.283;
			vec2 flow = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * at;
			float drift = flow.x * 1.5 + noise(vec3(flow * vec2(1.4, 0.8) + seed * 30.0, 5.0)) * 1.5 + noise(vec3(flow * 5.0, seed * 20.0)) * 0.22;
			float vein = abs(fract(drift) - 0.5);
			plain = gem ? paint * 0.85 : color * 0.92;
			plain *= 1.0 + 0.30 * smoothstep(0.045, 0.0, vein) - 0.10 * smoothstep(0.32, 0.0, vein);
			plain = mix(plain, thread * 0.50, 0.9 * stripe(edge, 0.055, 0.020, blur));
			bed.rough = 0.30;
		} else {
			bool plainly = laid.y == DAMP || laid.y == BARE;
			if (gem) {
				plain = mix(plain * 0.74, paint * 0.55, plainly ? 0.0 : 0.38);
			} else if (!plainly && from_wall(centre) < 0.0) {
				// Duvar boyunca dizilen taşlar odanın rengindedir, içinde açık bir çizgi dolaşır.
				plain = mix(plain * 0.86, paint * 0.62, 0.46);
				plain *= 1.0 + 0.45 * stripe(edge, 0.10, 0.030, blur);
			}
			// Dört taştan biri çatlaktır, çoğunun kenarı kırıktır.
			if (seed < 0.25 && !gem) {
				float turn = other * 6.283;
				vec2 way = vec2(cos(turn), sin(turn));
				float run = dot(at, way.yx * vec2(-1.0, 1.0));
				float off = dot(at, way) + (noise(vec3(run * 3.0, id)) - 0.5) * 0.34 + (noise(vec3(run * 13.0, id)) - 0.5) * 0.05;
				float wide = 0.011 * smoothstep(-0.55, 0.30, run);
				plain *= 1.0 - 0.60 * on(wide - abs(off), blur) * step(0.001, wide);
				plain *= 1.0 + 0.16 * stripe(off, wide, 0.012, blur) * step(0.001, wide);
			}
			float chip = noise(vec3(world_position.xz * 7.0, 9.0));
			plain *= 1.0 - 0.26 * on(0.055 * smoothstep(0.55, 0.85, chip) - edge + 0.006, blur);
			plain *= 1.0 + 0.13 * stripe(edge, 0.022, 0.026, blur * 1.5);
			float trodden = smoothstep(0.35, 1.7, near) * smoothstep(0.42, 0.70, old);
			plain *= 1.0 + 0.10 * trodden;
			bed.rough = 0.88 - 0.18 * trodden;
			if (laid.y == DAMP) {
				float wet = smoothstep(0.52, 0.62, noise(vec3(world_position.xz * 0.7, 12.0)));
				plain *= 1.0 - 0.26 * wet;
				bed.rough = mix(bed.rough, 0.30, wet);
			}
		}
		color = plain;
	}
	color = overgrown(color, growth, moss, world_position.xz, blur);
	bed.rough = bed.rough < 0.0 ? bed.rough : mix(bed.rough, 1.0, step(0.0, moss));
	bed.color = color * (1.0 - 0.32 * smoothstep(0.60, 0.0, near));
	return bed;
}

// Ezilmiş toprak: iki tonda leke, gömülü çakıllar, bodrumda yosun.
Bed earth(vec3 color, float blur, float near, float old) {
	Bed bed = Bed(color, -1.0, 0.0, vec3(0.0));
	if (spot.y > 0.03 || world_normal.y < 0.9) {
		return bed;  // modelin kendi taşları
	}
	float fine = smoothstep(0.030, 0.006, blur);
	vec2 at = world_position.xz;
	float clod = noise(vec3(at * 3.1, 2.0));
	float crumb = noise(vec3(at * 17.0, 7.0));
	color = mix(color, color * vec3(1.22, 1.0, 0.76), 0.55);
	color *= 0.86 + 0.30 * smoothstep(0.35, 0.65, clod * 0.6 + old * 0.4) + (crumb - 0.5) * 0.24 * fine;
	color = pebbles(color, stone, at, 0.44, blur);
	if (laid.y == DAMP) {
		float moss = noise(vec3(at * 1.3, 2.0)) * 0.70 + noise(vec3(at.yx * 4.7 + at * 1.9, 8.0)) * 0.30 + 0.17 * smoothstep(1.6, 0.1, near) - 0.70;
		color = overgrown(color, growth, moss, at, blur);
	}
	bed.color = color * (1.0 - 0.34 * smoothstep(0.65, 0.0, near));
	return bed;
}

// Taş merdiven: yanı örme duvar, basamağının ortası aşınmış. Oturulan odalarda ortasından halı iner.
Bed steps(vec3 color, float blur, float patches) {
	Bed bed = Bed(color, -1.0, 0.0, vec3(0.0));
	vec3 facing = abs(spot_normal);
	if (facing.x > 0.7) {
		const vec2 STONE = vec2(0.75, RISE * 2.0);
		vec2 at = vec2(spot.z, spot.y);
		vec2 cell = at / STONE + vec2(0.5 * mod(floor(at.y / STONE.y), 2.0), 0.0);
		vec2 from = (fract(cell) - 0.5) * STONE;
		float tone = hash(vec3(floor(cell), origin.x + origin.y));
		// Modelin yanında her basamak başka tondadır; örme taşın tek bir tonu olur.
		color = stone * native(vec3(0.255, 0.238, 0.222)) * (1.0 + (patches - 0.5) * 0.25);
		color = stone_face(color, from.y / (STONE.y * 0.5), at, tone, origin.x + origin.y, blur);
		vec2 lean;
		color = stone_edge(color, from, STONE, at, tone, blur, lean);
		bed.bend = cross(vec3(0.0, 1.0, 0.0), world_normal) * -sign(spot_normal.x) * lean.x + vec3(0.0, lean.y, 0.0);
		bed.color = color * (1.0 - 0.35 * smoothstep(0.5, 0.0, spot.y));
		return bed;
	}
	float count = floor(spot.y / RISE + 0.02);
	float seed = hash(vec3(count, origin));
	bool tread = facing.y > 0.7;
	float across = abs(spot.x);
	float trodden = smoothstep(0.95, 0.15, across + (noise(vec3(spot.x * 2.0, count, 3.0)) - 0.5) * 0.4);
	color *= mix(0.88, 1.12, seed) * (tread ? 1.0 + 0.13 * trodden : 0.86);
	// Basamağın burnu parlamış, dibi gölgelidir.
	float back = fract((3.03 - spot.z) / 0.3);
	if (tread) {
		color *= 1.0 + 0.14 * on(0.13 - back, blur / 0.3) - 0.30 * smoothstep(0.72, 1.0, back);
	}
	if (laid.y == PANEL || laid.y == PAPER || laid.y == BAND || laid.y == RICH) {
		float inside = RUNNER - across;
		vec3 cloth = carpet * (0.86 + 0.22 * noise(vec3(spot.x * 40.0, (spot.y + spot.z) * 40.0, 2.0)));
		cloth = mix(cloth, thread * 0.62, stripe(inside, 0.055, 0.030, blur));
		// Her basamakta bir baklava; basamağın dibinde pirinç çubuk.
		vec2 mark = vec2(spot.x, tread ? (back - 0.52) * 0.3 : 9.0);
		cloth = mix(cloth, thread * 0.55, on(0.075 - abs(mark.x) * 0.62 - abs(mark.y), blur) * 0.9);
		cloth *= tread ? 1.0 - 0.30 * smoothstep(0.78, 1.0, back) : 0.78;
		float worn = on(inside, blur);
		color = mix(color * mix(1.0, 0.62, smoothstep(-0.035, 0.0, inside)), cloth, worn);
		bed.rough = mix(-1.0, 0.95, step(0.5, worn));
		float rod = stripe(tread ? (1.0 - back) * 0.3 : 9.0, 0.004, 0.016, blur) * on(inside + 0.05, blur);
		color = mix(color, native(vec3(0.60, 0.40, 0.13)), rod);
	}
	bed.color = color;
	return bed;
}

Bed floor_bed(vec3 color, float patches, float reach, vec2 across, float edge_on) {
	if (laid.x == STEPS) {
		return steps(color, max(length(fwidth(spot)), 0.002) * 0.5, patches);
	}
	if (laid.x == 0 || world_normal.y < 0.5 && spot.y < 0.0) {
		return Bed(color, -1.0, 0.0, vec3(0.0));
	}
	float blur = max(length(fwidth(world_position.xz)), 0.002) * 0.5;
	float near = from_wall(spot.xz);
	float old = noise(vec3(world_position.xz * 0.8, 33.0));
	if (laid.x == BOARDS) {
		return boards(color, blur, near, old, across, edge_on);
	}
	if (laid.x == STONES) {
		Bed bed = stones(color, blur, near, old, patches);
		// Uzaktaki derzin pahı bir noktadan incedir, yürürken nokta nokta kararır: orada bütün yüz düzleşir, derz hafif koyu
		// kalır. `reach`: bir ekran noktasının döşemede kapladığı boy, m. Türevle ölçülmez: bakana dönük pah olduğundan yakın çıkar.
		bed.level = smoothstep(0.030, 0.075, reach);
		if (spot_normal.y < FLAT) {
			bed.level = max(bed.level, edge_on);
			bed.rough = max(bed.rough, 0.90);
			bed.color *= 1.0 - 0.30 * bed.level;
		}
		return bed;
	}
	return earth(color, blur, near, old);
}
#endif
#endif
