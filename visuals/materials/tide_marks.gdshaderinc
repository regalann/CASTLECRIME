// Gel-gitin bastığı bodrum: suyun çıktığı yere kadar ıslak ve yosunlu taş, su çizgisinin altında midyeler, üstünde kurumuş
// tuz; yerde kumun kırışıkları; duvarda ve tavanda suyun oynayan ışığı. Suyun girmediği yerde hiçbiri hesaplanmaz.

#include "water_net.gdshaderinc"

const float REACH = 2.0;    // m, suyun ışığı su çizgisinin bu kadar üstüne vurur: mahzenin tavanı içinde, üst katın zemini dışındadır

// x: bodrumun zemini, y: suyun çıktığı en yüksek yer (dünyada, m), z: suyun şimdiki yeri (dünyada, m), w: 0 kuru, 1 dolu.
// `TideMarks` verir. Başta su çizgisi yerin çok altındadır.
uniform vec4 tide = vec4(0.0, -1000.0, -1000.0, 0.0);

struct Shore {
	vec3 color;
	float wet;     // 0 kuru, 1 su gibi parlak
	vec3 glow;     // yüzeye vuran ışık
};

Shore washed(vec3 color) {
	Shore shore = Shore(color, 0.0, vec3(0.0));
	bool upright = abs(world_normal.y) < 0.7;
	vec2 at = world_position.xz;
	if (upright) {
		at = vec2(abs(world_normal.x) > abs(world_normal.z) ? world_position.z : world_position.x, world_position.y);
	}
	float blur = max(length(fwidth(at)), 0.002) * 0.5;
	float fine = smoothstep(0.030, 0.006, blur);
	// Su çizgisi dümdüz değildir: dalga her yere başka çarpar.
	float under = tide.y - world_position.y + (noise(vec3(at.x * 0.8, 0.0, 51.0)) - 0.5) * 0.22 + (noise(vec3(at.x * 5.0, 0.0, 53.0)) - 0.5) * 0.08;
	if (under > -0.12) {
		float soaked = smoothstep(-0.02, 0.05, under);
		shore.wet = soaked * 0.55;
		if (upright) {
			color = mix(color, color * vec3(0.56, 0.68, 0.66), soaked);
			color = mix(color, native(vec3(0.62, 0.66, 0.60)), smoothstep(0.045, 0.0, abs(under + 0.05)) * (0.15 + 0.45 * noise(vec3(at * 6.0, 55.0))));
			// Yosun su çizgisinden aşağı sarkar: tel tel, ucu seyrek.
			float hang = noise(vec3(at.x * 2.1, at.y * 0.45, 57.0)) * 0.55 + noise(vec3(at.x * 11.0, at.y * 1.1, 59.0)) * 0.45;
			float weed = hang - 0.50 - 0.42 * smoothstep(0.10, 1.25, under) - 0.9 * smoothstep(0.05, 0.0, under);
			color = overgrown(color, native(vec3(0.055, 0.150, 0.085)), weed, at, blur);
			// Midyeler: tek tük öbekler, küçük sivri koniler.
			float crowd = noise(vec3(at * 1.1, 61.0)) + 0.14 * noise(vec3(at * 5.0, 63.0));
			if (fine > 0.0 && under > 0.16 && crowd > 0.66 && world_position.y > tide.x + 0.30) {
				vec2 cell = floor(at / 0.12);
				float seed = hash(vec3(cell, 65.0));
				vec2 from = at - (cell + 0.5 + (vec2(hash(vec3(cell, 67.0)), hash(vec3(cell, 69.0))) - 0.5) * 0.6) * 0.12;
				float wide = 0.044 * mix(0.55, 1.0, fract(seed * 7.0)) * step(0.45, seed) * smoothstep(0.66, 0.72, crowd);
				float far = length(from);
				// Yan yüzleri dilim dilim, tepesi açık renk; ışığı üstten alır.
				float ribs = 0.88 + 0.12 * cos(atan(from.y, from.x) * 7.0 + seed * 20.0);
				vec3 shell = native(vec3(0.40, 0.37, 0.30)) * ribs * (0.78 + 0.34 * clamp(from.y / max(wide, 0.001), -1.0, 1.0));
				shell = mix(shell, native(vec3(0.62, 0.58, 0.48)), on(wide * 0.34 - far, blur));
				color = mix(color, color * 0.55, on(wide + 0.008 - far, blur) * step(0.001, wide) * fine);
				color = mix(color, shell, on(wide - far, blur) * step(0.001, wide) * fine);
			}
		} else if (world_position.y < tide.x + 0.30 && world_normal.y > 0.0) {
			// Çekilen suyun kumda bıraktığı kırışıklar.
			float bow = at.y + 0.55 * noise(vec3(at * 0.55, 71.0)) + 0.10 * noise(vec3(at * 2.6, 73.0));
			float crest = sin(bow * 26.0);
			float where = smoothstep(0.40, 0.58, noise(vec3(at * 0.42, 75.0)));
			color *= mix(vec3(1.0), vec3(1.16, 1.06, 0.86), 0.6);
			color *= 1.0 + 0.17 * crest * where * fine;
			shore.wet = 0.35 + 0.30 * (1.0 - where);
		}
	}
	// Işık: su yükseldikçe güçlenir; kuruyken birikintilerden belli belirsiz vurur.
	float above = world_position.y - max(tide.z, tide.x);
	float lit = mix(0.45, 1.0, tide.w) * (upright ? smoothstep(3.0, 0.2, above) : 1.0);
	if (above < 0.0) {
		lit = tide.w;
	} else if (world_normal.y > 0.5) {
		lit = 0.0;     // suyun üstünde kalan döşemeye alttan ışık vurmaz
	}
	shore.glow = native(vec3(0.36, 0.95, 0.84)) * lit * water_net(at);
	shore.color = color;
	return shore;
}
