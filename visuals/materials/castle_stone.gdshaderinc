// Şatonun taş ve ahşap boyası. Modelin kendi renk atlasını okur, taşı ve ahşabı ayrı renklendirir, büyük yüzeylere leke
// ve diplerine kir ekler. `ROOMS` tanımlıysa duvarın her yüzü baktığı odanın kaplamasını giyer (`room_wall.gdshaderinc`);
// `BEDS` tanımlıysa döşemenin her tahtası ve taşı ayrı boyanır (`room_floor.gdshaderinc`); `LEAVES` tanımlıysa yeşil
// yüzler rüzgârda salınır.

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 stone : source_color = vec3(1.0);
uniform vec3 wood : source_color = vec3(1.0);
uniform vec3 grass : source_color = vec3(0.31, 0.54, 0.29);
uniform float grime : hint_range(0.0, 1.0) = 0.35;
#ifdef LEAVES
// Rüzgârın saati, sn. TIME değildir: köşesi TIME ile kıpırdayan bir parça, yakınındaki ışıkların gölgesini her karede
// baştan çizdirir. `LivingPieces` ilerletir.
uniform float wind_time = 0.0;
#endif
varying vec3 world_position;
varying vec3 world_normal;
// Boya dokusu yan yana renk hücreleridir, bir yüzün bütün köşeleri aynı hücrededir. Uzakta iğne gibi incelen yüzün ekrandaki
// noktası yüzün dışına düşebilir; renk oradan okunursa komşu hücreninki gelir, koyu yaprakta beyaz bir nokta yanıp söner.
uniform vec2 swatches = vec2(8.0, 4.0);
varying flat vec2 swatch;

#include "grain.gdshaderinc"

// Atlasta taş gri, ahşap kızıldır; doygunluk ikisini ayırır.
float wood_share(vec3 base) {
	float high = max(base.r, max(base.g, base.b));
	float low = min(base.r, min(base.g, base.b));
	return smoothstep(0.30, 0.55, (high - low) / max(high, 0.001)) * step(base.b, base.r);
}

float brightness(vec3 base) {
	return dot(base, vec3(0.30, 0.55, 0.15));
}

float grass_share(vec3 base) {
	return smoothstep(0.04, 0.14, base.g - max(base.r, base.b));
}

const float TUFTS = 17.0;       // yosunun bir metresindeki yaprak öbeği
const mat2 TURNED = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)); // gürültünün kareleri duvara koşut durup göze batmasın

// Yan yana yuvarlak öbekler. x: en yakın öbeğin ortasından uzaklık, y: öbeğin tonu.
vec2 leaves(vec2 at) {
	vec2 cell = floor(at);
	vec2 best = vec2(1.0, 0.5);
	for (int i = 0; i < 9; i++) {
		vec2 own = cell + vec2(float(i % 3), float(i / 3)) - 1.0;
		vec2 odd = vec2(hash(vec3(own, 1.0)), hash(vec3(own.yx, 7.0)));
		float far = length(at - own - 0.5 - (odd - 0.5) * 0.8);
		best = far < best.x ? vec2(far, fract(odd.x * 7.0 + odd.y * 3.0)) : best;
	}
	return best;
}

// Yosun ya da kırağı: kenarı tırtıklı, üstü yastık yastık, dibi gölgeli. `share` sıfırın üstündeyken örter; `at` yüzeyde, m.
vec3 overgrown(vec3 color, vec3 green, float share, vec2 at, float blur) {
	if (share < -0.16) {
		return color;
	}
	float fine = smoothstep(0.024, 0.006, blur);
	vec2 leaf = fine > 0.0 ? mix(vec2(0.5), leaves(at * TUFTS), fine) : vec2(0.5);
	share += (0.5 - leaf.x) * 0.16;
	float soft = 0.010 + blur * 2.0;
	color *= 1.0 - 0.30 * smoothstep(-0.07, 0.0, share);
	green *= (0.70 + 0.42 * smoothstep(0.0, 0.14, share)) * (0.82 + 0.36 * leaf.y) * (1.22 - 0.44 * leaf.x);
	return mix(color, green, smoothstep(-soft, soft, share) * 0.88);
}
#include "native.gdshaderinc"
#include "tide_marks.gdshaderinc"
#ifdef ROOMS
#include "room_wall.gdshaderinc"
#endif
#ifdef BEDS
#include "room_floor.gdshaderinc"
#endif

void vertex() {
	// Köşelerde iki parçanın yüzü aynı düzleme gelir. Ahşap ve koyu taş bakandan birkaç milimetre uzak sayılır ki
	// kırpışmasınlar; ekrandaki yerleri değişmez.
	vec3 own = textureLod(atlas, UV, 0.0).rgb;
	swatch = floor(UV * swatches);
#ifdef ROOMS
	bool front = VERTEX.z > 0.0;
	kind = int((front ? sides.x : sides.z) + 0.5);
	lift = front ? sides.y : sides.w;
	paint = front ? paint_front : paint_back;
	story = front ? story_on.x : -story_on.y;
	inner_side = VERTEX.x;
	wall_seed = hash(MODEL_MATRIX[3].xyz);
	inner_height = VERTEX.y;
	facing = step(0.7, abs(NORMAL.z));
	inner_depth = abs(VERTEX.z);
	vec3 axis = mat3(MODEL_MATRIX) * vec3(1.0, 0.0, front ? 1.0 : -1.0);
	vec3 across = mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0);
	bool by_x = abs(across.x) > abs(across.z);
	float side = by_x ? axis.z - across.z : axis.x - across.x;
	run = vec3(by_x ? MODEL_MATRIX[3].x : MODEL_MATRIX[3].z, by_x ? across.x : across.z, 0.0);
	run.z = floor((by_x ? MODEL_MATRIX[3].z : MODEL_MATRIX[3].x) * 2.0 + 0.5) * 3.7 + (side > 0.0 ? 1.9 : 0.0) + (by_x ? 0.0 : 101.3);
	stony = step(0.1, UV2.y);
	if (stony > 0.5) {
		VERTEX = set_stone(VERTEX, UV2, kind, lift, MODEL_MATRIX[3].y);
		inner_side = VERTEX.x;
	} else if (boarded(VERTEX, NORMAL, kind)) {
		inner_height = VERTEX.y;
	}
#endif
#ifdef BEDS
#ifdef LAWN
	// Çim modelinin otları patikada bitmez.
	if (VERTEX.y > 0.03) {
		VERTEX.y *= smoothstep(0.0, -0.15, trail_depth((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz));
	}
#endif
#ifndef LAWN
#ifdef RAFTERS
	bool board = VERTEX.y > -0.001;
#else
	bool board = laid.x == BOARDS && VERTEX.y > TOP;
#endif
	if (board) {
		vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float dot_size = -2.0 * (VIEW_MATRIX * vec4(place, 1.0)).z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		VERTEX.xz = widened(VERTEX.xz, footprint(normalize(CAMERA_POSITION_WORLD - place), max(dot_size, 0.0)));
	}
#endif
	spot = VERTEX;
	spot_normal = NORMAL;
#ifndef LAWN
#ifndef RAFTERS
	if (laid.x == EARTH) {
		VERTEX.y = is_sunk(VERTEX.xz) ? 0.0 : risen(VERTEX.y);
	}
#endif
#endif
	dyed = own;
#ifdef RAFTERS
	// Yarığın içi de tahta rengindedir; karartmasını `floor_bed` uzaklığa göre yapar.
	if (VERTEX.y > 0.012 || (VERTEX.y > -0.001 && abs(NORMAL.z) > 0.5)) {
		dyed = native(BOARD);
	}
#endif
	origin = MODEL_MATRIX[3].xz;
#endif
#ifdef LEAVES
	// Gövdeyle dallar kıpırdamaz; yaprak yükseldikçe çok, her öbek ayrı zamanda oynar.
	vec3 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = grass_share(own) * smoothstep(0.2, 2.6, VERTEX.y);
	float gust = sin(wind_time * 1.1 + spot.x * 0.8 + spot.z * 0.6) * 0.030;
	VERTEX.x += (gust + sin(wind_time * 2.9 + spot.y * 4.0 + spot.z * 5.0) * 0.010) * loose;
	VERTEX.y += sin(wind_time * 2.3 + spot.x * 4.0 + spot.z * 3.0) * 0.012 * loose;
#endif
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	seen.xyz *= 1.0 + 0.004 * (wood_share(own) + 1.0 - brightness(own)) / max(length(seen.xyz), 0.1);
	POSITION = PROJECTION_MATRIX * seen;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
#ifdef BEDS
	vec3 base = dyed;
#else
	vec3 base = texture(atlas, (swatch + clamp(UV * swatches - swatch, 0.01, 0.99)) / swatches).rgb;
#endif
	float is_wood = wood_share(base);
	float is_grass = grass_share(base);
	// Atlasın kızılı büyük yüzeylerde bağırır; ahşap kahverengiye çekilir.
	float light = brightness(base);
	vec3 plank = mix(base, vec3(1.34, 0.93, 0.62) * light, 0.55);
	vec3 color = mix(base * stone, plank * wood, is_wood);
	color = mix(color, grass * (0.45 + light * 0.75), is_grass);

	float patches = noise(world_position * 0.55) * 0.6 + noise(world_position * 2.3) * 0.4;
	color *= 1.0 + (patches - 0.5) * 0.45 * mix(grime, grime * 0.5, is_wood);
	// Yerden çıkan ot bıçakları çimle aynı ışığı alır.
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, is_grass * smoothstep(0.30, 0.12, world_position.y)));
	float wall = 1.0 - abs(world_normal.y);
	float foot = smoothstep(0.9, 0.0, world_position.y + (patches - 0.5) * 0.6) * step(-0.2, world_position.y);
	color *= 1.0 - foot * wall * grime * 0.55;
#ifdef ROOMS
	Coat coat = wall_coat(color, light, is_wood, patches);
	color = coat.color;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(coat.bend, 0.0)).xyz);
	is_wood = max(is_wood, coat.gloss);
#endif

	ROUGHNESS = mix(mix(0.92, 0.62, is_wood), 1.0, is_grass);
#ifdef LEAVES
	// Gövdenin kabuğu: boyuna uzanan levhalar, aralarında koyu yarıklar.
	float far = length(VERTEX);
	float rind = (1.0 - is_grass) * smoothstep(9.0, 4.0, far);
	if (rind > 0.0) {
		float plate = noise(world_position * vec3(15.0, 2.6, 15.0)) * 0.72 + noise(world_position * vec3(34.0, 7.0, 34.0) + 5.0) * 0.28;
		float deep = smoothstep(0.17, 0.0, abs(plate - 0.5));
		color *= 1.0 + rind * (0.16 * (plate - 0.5) + 0.10 - 0.52 * deep);
		NORMAL = normalize(NORMAL - rind * 0.030 * (dFdx(deep) * cross(dFdy(VERTEX), NORMAL) + dFdy(deep) * cross(NORMAL, dFdx(VERTEX))) / max(abs(dot(cross(dFdx(VERTEX), dFdy(VERTEX)), NORMAL)), 1e-7));
		ROUGHNESS = mix(ROUGHNESS, 1.0, rind);
	}
#endif
#ifdef BEDS
	float dot_size = -2.0 * VERTEX.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	vec3 sight = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
#ifdef RAFTERS
	vec3 up = (VIEW_MATRIX * vec4(0.0, -1.0, 0.0, 0.0)).xyz;
#else
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
#endif
	float edge_on = smoothstep(0.35, 0.05, dot(NORMAL, VIEW));
	Bed bed = floor_bed(color, patches, dot_size / max(dot(VIEW, up), 0.02), footprint(sight, dot_size), edge_on);
	color = bed.color;
	ROUGHNESS = bed.rough < 0.0 ? ROUGHNESS : bed.rough;
	NORMAL = normalize(mix(NORMAL, up, bed.level) + (VIEW_MATRIX * vec4(bed.bend, 0.0)).xyz);
#endif
	SPECULAR = 0.35 * (1.0 - is_grass);
	if (world_position.y < tide.y + REACH) {
		Shore shore = washed(color);
		color = shore.color;
		ROUGHNESS = mix(ROUGHNESS, 0.16, shore.wet);
		EMISSION = color * shore.glow;
	}
	ALBEDO = whole(color, stone * 0.12);
	EMISSION = whole(EMISSION, vec3(0.0));
	NORMAL = whole(NORMAL, VIEW);
	ROUGHNESS = ROUGHNESS < 2.0 ? ROUGHNESS : 1.0;
}
