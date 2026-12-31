shader_type sky;
// Gece göğü: renk geçişi, yıldız, ay, bulut, uzak tepeler ve isteğe bağlı kuzey ışıkları.
// `dawn` arttıkça ayın altındaki ufuktan gün ağarır.
// TIME kullanılmaz: yansıma dokusu yalnızca bir değer değişince yenilenir.

uniform vec3 top_color : source_color = vec3(0.04, 0.07, 0.19);
uniform vec3 horizon_color : source_color = vec3(0.23, 0.29, 0.53);
uniform vec3 hills_color : source_color = vec3(0.08, 0.10, 0.22);
uniform vec3 mist_color : source_color = vec3(0.23, 0.29, 0.53);   // sisin rengi; tepelerin dibinde birikir
uniform vec3 moon_color : source_color = vec3(1.0, 0.95, 0.84);
uniform vec3 aurora_color : source_color = vec3(0.3, 1.0, 0.76);
uniform float clouds : hint_range(0.0, 1.0) = 0.35;
uniform float stars : hint_range(0.0, 1.0) = 0.8;
uniform float aurora : hint_range(0.0, 1.0) = 0.0;
uniform float moon_size = 0.055;
// 1: ayın yerinde güneş vardır; lekesizdir, ağaran gökte solmaz.
uniform float sun : hint_range(0.0, 1.0) = 0.0;
uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dawn_low : source_color = vec3(1.0, 0.56, 0.30);
uniform vec3 dawn_high : source_color = vec3(0.86, 0.45, 0.55);
uniform vec3 dawn_top : source_color = vec3(0.24, 0.33, 0.62);
uniform vec3 dawn_hills : source_color = vec3(0.47, 0.36, 0.50);
// Uzaktaki şimşek: o anki parlaklığı, çıktığı bulutun yönü ve çizgisinin biçimi.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 bolt = vec3(0.0, 0.6, -0.8);
uniform float crooked = 0.0;
uniform vec3 flash_color : source_color = vec3(0.78, 0.84, 1.0);

const float BENDS = 11.0;    // bir radyanda bu kadar kırılır
const float SWAY = 0.17;     // rad, kırıkların yana kayması

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

float fbm(vec3 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 5.0) * 0.28 + noise(p * 4.3 + 11.0) * 0.17;
}

// Ufuktaki ağaçların tepeleri: `width` (rad) aralıkla dizilmiş, boyu eni ayrı yuvarlaklar.
float treetops(float around, float width, float seed) {
	float many = floor(TAU / width);
	float at = (around / TAU + 0.5) * many;
	float high = 0.0;
	for (float i = -1.0; i < 1.5; i++) {
		float cell = mod(floor(at) + i, many);
		float size = hash(vec3(cell, seed, 1.0));
		float off = (fract(at) - i - 0.5 - (hash(vec3(cell, seed, 2.0)) - 0.5) * 0.6) / mix(0.55, 1.0, size);
		high = max(high, sqrt(max(1.0 - off * off, 0.0)) * mix(0.35, 1.0, size));
	}
	return high * width;
}

// Uzaktaki bir sırt: tepesi keskin, dibi sise batmış. `top` sırtın o yöndeki yüksekliğidir.
vec3 ridge(vec3 sky_color, vec3 color, float top, float height, float mist) {
	color = mix(color, mist_color, mist * (1.0 - smoothstep(0.0, 0.05, height)));
	return mix(sky_color, color, smoothstep(top + 0.0012, top - 0.0012, height));
}

// Kırık çizginin `high` yüksekliğinde (rad) yana kayması ve o parçasının eğimi.
vec2 crook(float high, float seed) {
	float knot = high * BENDS;
	float from = hash(vec3(floor(knot), seed, 2.0)) - 0.5;
	float to = hash(vec3(floor(knot) + 1.0, seed, 2.0)) - 0.5;
	return vec2(mix(from, to, fract(knot)), (to - from) * BENDS) * SWAY;
}

// `line`: çizginin yeri ve eğimi. Kenarı yumuşak, eni her eğimde aynıdır.
float stroke(float aside, vec2 line, float width) {
	return smoothstep(width, width * 0.4, abs(aside - line.x) / length(vec2(1.0, line.y)));
}

void sky() {
	vec3 dir = EYEDIR;
	float up = max(dir.y, 0.0);
	vec3 color = mix(horizon_color, top_color, pow(up, 0.55));
	// Güneşin doğacağı yöne yakınlık, 0-1.
	vec2 flat_dir = dir.xz / max(length(dir.xz), 0.001);
	vec2 east_dir = LIGHT0_ENABLED ? LIGHT0_DIRECTION.xz / max(length(LIGHT0_DIRECTION.xz), 0.001) : vec2(1.0, 0.0);
	float east = smoothstep(-1.0, 1.0, dot(flat_dir, east_dir));
	if (dawn > 0.0) {
		color = mix(color, dawn_top, dawn * 0.75 * smoothstep(0.0, 0.5, up));
		color = mix(color, dawn_high, dawn * (0.35 + 0.55 * east) * exp(-up * 4.5));
		color = mix(color, dawn_low, dawn * east * east * exp(-up * 10.0));
	}

	// Yıldızlar: küçük hücrelerin bazılarında tek nokta, irili ufaklı.
	vec3 cell = floor(dir * 95.0);
	vec3 spot = fract(dir * 95.0) - 0.5;
	float pick = hash(cell);
	float size = 0.10 + 0.22 * fract(pick * 57.0);
	float star = (1.0 - smoothstep(0.2, 0.9, dawn)) * step(1.0 - 0.018 * stars, pick) * smoothstep(size, size * 0.3, length(spot));
	color += vec3(0.95, 0.97, 1.0) * star * smoothstep(0.03, 0.3, up) * (0.5 + fract(pick * 91.0));

	if (aurora > 0.0) {
		float ribbon = noise(vec3(dir.x * 3.0, 0.0, dir.z * 3.0)) * 0.35;
		float band = smoothstep(0.22, 0.32, up + ribbon * 0.4) * smoothstep(0.85, 0.42, up + ribbon);
		float rays = 0.45 + 0.55 * noise(vec3(atan(dir.x, dir.z) * 26.0, up * 1.5, 3.0));
		vec3 tint = mix(aurora_color, vec3(0.62, 0.40, 1.0), smoothstep(0.35, 0.75, up));
		color += tint * band * rays * aurora * 0.55 * (1.0 - dawn * 0.8);
	}

	// Ay, sahnedeki yönlü ışığın geldiği yerdedir.
	float to_moon = LIGHT0_ENABLED ? acos(clamp(dot(dir, LIGHT0_DIRECTION), -1.0, 1.0)) : 3.0;
	float disc = smoothstep(moon_size, moon_size * 0.94, to_moon);
	float craters = 1.0 - 0.16 * (1.0 - sun) * smoothstep(0.52, 0.62, noise(dir * 62.0));
	color += moon_color * exp(-to_moon * mix(7.0, 4.0, sun)) * 0.38 * (1.0 - dawn * 0.6 * (1.0 - sun));
	color = mix(color, moon_color * craters * 1.7, disc * (1.0 - dawn * 0.45 * (1.0 - sun)));

	vec3 drift = vec3(dir.x, dir.y * 2.6, dir.z) * 2.6;
	float cloud = smoothstep(0.62 - clouds * 0.30, 0.86 - clouds * 0.18, fbm(drift)) * smoothstep(0.0, 0.16, dir.y);
	vec3 cloud_color = mix(horizon_color * 0.75, moon_color, 0.10 + 0.55 * exp(-to_moon * 3.2));
	cloud_color = mix(cloud_color, mix(dawn_high, dawn_low, east), dawn * (0.45 + 0.4 * east));
	color = mix(color, cloud_color, cloud * (0.35 + 0.45 * clouds));

	if (flash > 0.0) {
		float high = asin(clamp(dir.y, -1.0, 1.0));
		float top = asin(bolt.y);
		float aside = mod(atan(dir.x, dir.z) - atan(bolt.x, bolt.z) + PI, TAU) - PI;
		// Bulutlar içinden aydınlanır; şimşeğe yakın ve sık yerleri daha çok.
		float near = exp(-length(vec2(aside * cos(high), high - top)) * 2.4);
		color += flash_color * flash * near * (0.18 + 0.95 * cloud);
		// Çizgi yere inerken incelir, dalı yarı yolda yana ayrılır.
		float width = 0.0085 * smoothstep(-0.25, 1.0, high / top);
		float line = stroke(aside, crook(high, crooked), width) * smoothstep(top, top * 0.9, high);
		float fork = top * 0.62;
		float lean = crooked > 0.5 ? 0.7 : -0.7;
		vec2 twig = crook(high, crooked + 5.0);
		twig += vec2(crook(fork, crooked).x - crook(fork, crooked + 5.0).x + (fork - high) * lean, -lean);
		line = max(line, stroke(aside, twig, width * 0.7) * step(high, fork) * smoothstep(fork * 0.4, fork * 0.6, high));
		color = mix(color, flash_color * 2.4, line * smoothstep(0.30, 0.75, flash));
	}

	// Ufuk: arkada çıplak tepeler, önünde iki sıra orman.
	if (dir.y < 0.14) {
		float around = atan(dir.x, dir.z);
		vec3 ring = vec3(sin(around), 0.0, cos(around));
		float bare = 0.035 + 0.085 * noise(ring * 4.0 + 7.0);
		float woods = 0.014 + 0.062 * noise(ring * 6.0 + 21.0) + treetops(around, 0.0085, 1.0) * 0.8;
		float near_woods = 0.002 + 0.050 * noise(ring * 9.0 + 3.0) + treetops(around, 0.0150, 4.0) * 0.9;
		color = ridge(color, mix(mix(hills_color, horizon_color, 0.42), dawn_hills, dawn * (0.4 + 0.4 * east)), bare, dir.y, 0.35);
		color = ridge(color, mix(mix(hills_color, horizon_color, 0.20), mix(dawn_hills, dawn_high, 0.12) * 0.75, dawn * 0.6), woods, dir.y, 0.55);
		color = ridge(color, mix(hills_color * 0.8, dawn_hills * 0.45, dawn * 0.5), near_woods, dir.y, 0.80);
	}
	COLOR = color;
}
