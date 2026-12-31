// Çimin ve toprak yolun ortak bilgisi: patikaların haritası (`TrailMap`), yamaların tonu, fırça izi gibi otlar, çakıllı
// toprak. Döşeme, üstünde biten ot, şatonun dışındaki zemin ve yollar bunu okur ki hepsi aynı elden çıkmış dursun.
// `blur` bir ekran noktasının yarısıdır, m.
#include "native.gdshaderinc"

uniform sampler2D trails : filter_linear, repeat_disable, hint_default_black;
uniform vec4 trail_frame = vec4(0.0);

float sod_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float sod_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sod_hash(i), sod_hash(i + vec2(1.0, 0.0)), f.x), mix(sod_hash(i + vec2(0.0, 1.0)), sod_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Yolun kenarı çimin dişlediği kadar girinti çıkıntılıdır, m.
float ragged(vec2 at) {
	return (sod_noise(at * 1.9) - 0.5) * 0.42 + (sod_noise(at * 7.0) - 0.5) * 0.14;
}

// Patikanın kenarından içeri uzaklık, m; dışarısı eksidir.
float trail_depth(vec2 at) {
	return (textureLod(trails, (at - trail_frame.xy) * trail_frame.zw, 0.0).r * 2.0 - 1.0) * 0.6 + ragged(at);
}

// Güneşte sararmış ve gölgede koyulaşmış yamalar, yumuşak geçişle. Geniş lekeler uzaktan da seçilir.
vec3 lawn_tone(vec2 at) {
	float dry = smoothstep(0.28, 0.72, sod_noise(at * 0.33 + 7.0) * 0.7 + sod_noise(at * 1.1 + 3.0) * 0.3);
	float broad = smoothstep(0.30, 0.70, sod_noise(at * 0.047 + 2.0) * 0.65 + sod_noise(at * 0.14 + 9.0) * 0.35);
	return mix(vec3(0.80, 0.90, 0.92), vec3(1.16, 1.06, 0.86), dry) * mix(vec3(0.82, 0.88, 0.94), vec3(1.14, 1.10, 0.96), broad);
}

// Uzakta silinir ki kırpışmasın.
float fine_at(float blur) {
	return smoothstep(0.030, 0.006, blur);
}

// Hücresinin kökünden açılan üç ot çizgisi; örtüsünü verir. `size` hücrenin kenarı, m.
float sprig(vec2 at, float size, float salt, float blur) {
	vec2 cell = floor(at / size);
	vec2 seed = vec2(sod_hash(cell + salt), sod_hash(cell.yx + salt * 3.0));
	vec2 from = at / size - cell - 0.5 - (seed - 0.5) * 0.36;
	float turn = (seed.x - 0.5) * 2.6;
	from = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * from;
	float along = (from.y + 0.30) / 0.60;
	if (along < 0.0 || along > 1.0) {
		return 0.0;
	}
	float ink = 0.0;
	float soft = blur / size;
	for (float i = -1.0; i < 1.5; i++) {
		float far = 0.052 * (1.0 - along) - abs(from.x - i * (0.05 + 0.21 * along * along));
		ink = max(ink, smoothstep(-soft, soft, far));
	}
	return ink * step(0.25, seed.y);
}

// Çimin üstündeki koyu ve açık ot çizgileri.
vec3 brushed(vec3 sod, vec2 at, float blur) {
	float fine = fine_at(blur);
	if (fine <= 0.0) {
		return sod;
	}
	return sod * (1.0 - 0.20 * sprig(at + 0.13, 0.31, 5.0, blur) * fine) * (1.0 + 0.24 * sprig(at, 0.24, 11.0, blur) * fine);
}

// Toprağa gömülü çakıllar: `among` payı kadar hücrede birer tane. `gravel` şatonun taşının rengidir.
vec3 pebbles(vec3 color, vec3 gravel, vec2 at, float among, float blur) {
	vec2 cell = floor(at / 0.34);
	float seed = sod_hash(cell + 21.0);
	if (seed < 1.0 - among) {
		return color;
	}
	vec2 from = at - (cell + 0.5 + (vec2(sod_hash(cell + 31.0), sod_hash(cell + 47.0)) - 0.5) * 0.55) * 0.34;
	float turn = seed * 40.0;
	from = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * from;
	float size = mix(0.018, 0.052, fract(seed * 77.0));
	float shape = length(from * vec2(1.0, 1.45));
	vec3 pebble = gravel * native(vec3(mix(0.16, 0.34, fract(seed * 33.0)))) * vec3(1.04, 1.0, 0.94);
	color *= 1.0 - 0.30 * smoothstep(size + 0.016, size, shape);
	return mix(color, pebble * (1.0 + 0.5 * max(size - shape, 0.0) / size), smoothstep(-blur, blur, size - shape) * fine_at(blur * 0.3));
}

// Yolun toprağı: ortasından yürünür, kenarında çakıl ve otun gölgesi kalır. `inside` kenarından içeri uzaklık, m.
vec3 trodden_soil(vec3 soil, vec3 gravel, vec2 at, float inside, float blur) {
	float clod = sod_noise(at * 3.1 + 9.0);
	vec3 dirt = soil * (0.80 + 0.32 * smoothstep(0.30, 0.70, clod) + (sod_noise(at * 17.0) - 0.5) * 0.22 * fine_at(blur));
	dirt *= 1.0 + 0.16 * smoothstep(0.10, 0.50, inside);
	dirt = pebbles(dirt, gravel, at, 0.62 - 0.45 * smoothstep(0.05, 0.40, inside), blur);
	return dirt * (1.0 - 0.38 * smoothstep(0.07, 0.0, inside));
}
