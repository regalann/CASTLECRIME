// Gürültü ve ondan çizilen ahşap damarı ile örme taş: duvar, döşeme, tavan ve mobilya aynısını kullanır.
#include "pattern.gdshaderinc"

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

float hash_flat(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Düz yüzeyin gürültüsü ve eğimi (x; y, z): üç boyutlusunun yarı emeği. Aynı yerde `slice`ı ayrı olan başka desendir.
vec3 rolling(vec2 x, float slice) {
	vec2 i = floor(x) + slice * vec2(37.0, 17.0);
	vec2 f = fract(x);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash_flat(i);
	float b = hash_flat(i + vec2(1.0, 0.0)) - a;
	float c = hash_flat(i + vec2(0.0, 1.0)) - a;
	float d = hash_flat(i + vec2(1.0, 1.0)) - a - b - c;
	return vec3(a + b * u.x + c * u.y + d * u.x * u.y, 6.0 * f * (1.0 - f) * (vec2(b, c) + d * u.yx));
}

// Damarlı, budaklı ahşap. `at` tahtanın ortasından: x boyunca, y enine, m. Uzaktan bakınca silinir ki kırpışmasın.
vec3 timber(vec3 color, vec2 at, float seed, float other, float blur) {
	float fine = smoothstep(0.030, 0.006, blur);
	if (fine <= 0.0) {
		return color;
	}
	float sway = at.y + (noise(vec3(at.x * 1.3 + seed * 40.0, at.y * 2.0, other * 30.0)) - 0.5) * 0.16;
	float grain = noise(vec3(at.x * 1.7 + other * 50.0, sway * 30.0, seed * 60.0)) - 0.5;
	color *= 1.0 + grain * 0.34 * fine;
	float ring = abs(fract(sway * 11.0 + seed * 7.0) - 0.5) / 11.0;
	color *= 1.0 - 0.22 * on(0.0045 - ring, blur) * fine * step(0.35, other);
	// Her üç tahtadan birinde budak.
	if (seed > 0.66) {
		vec2 knot = vec2(fract(seed * 91.0) * 1.4 - 0.7, fract(other * 57.0) * 0.2 - 0.1);
		float far = length((at - knot) * vec2(0.62, 1.0));
		color *= 1.0 - 0.42 * on(0.026 - far, blur) - 0.20 * stripe(far, 0.036, 0.007, blur);
	}
	return color;
}

// Örme taşın yüzü: her taşın tonu ayrı, dibi koyu, yakından pürüzlü ve gözenekli. `up` taşın ortasından yukarı, -1..1; `tone` 0..1
// taşın kendisidir; aynı yerde `slice`ı ayrı olan başka desendir.
vec3 stone_face(vec3 color, float up, vec2 at, float tone, float slice, float blur) {
	float fine = smoothstep(0.030, 0.006, blur);
	color *= (0.80 + 0.36 * tone) * mix(vec3(1.03, 1.0, 0.95), vec3(0.96, 1.0, 1.05), fract(tone * 7.0));
	color *= 1.0 + 0.13 * up;
	color *= 1.0 + (rolling(at * 11.0, slice).x - 0.5) * 0.20 * fine;
	float near = smoothstep(0.006, 0.002, blur);
	if (near > 0.0) {
		float pits = rolling(at * 46.0, slice).x;
		color *= 1.0 + near * ((pits - 0.5) * 0.10 - 0.22 * smoothstep(0.76, 0.88, pits));
	}
	return color;
}

// Derzi ve taşın yuvarlak kenarı. `from` taşın ortasından, `size` örgünün gözü, m; `lean` kenarın eğimi, yana ve yukarı.
vec3 stone_edge(vec3 color, vec2 from, vec2 size, vec2 at, float tone, float blur, out vec2 lean) {
	const float ROUND = 0.055;
	float fine = smoothstep(0.030, 0.006, blur);
	float rough = fine > 0.0 ? (rolling(at * 13.0, 3.0).x - 0.5) * 0.016 * fine : 0.0;
	vec2 over = abs(from) - (size * 0.5 - 0.013 - 0.010 * fract(tone * 13.0)) + ROUND;
	float edge = ROUND - length(max(over, 0.0)) - min(max(over.x, over.y), 0.0) + rough;
	vec2 out_ = max(over, 0.0) + 0.0001;
	lean = sign(from) * (out_ / length(out_)) * smoothstep(0.050, 0.004, edge) * 0.75 * fine * step(-0.05, max(over.x, over.y));
	return color * mix(0.40, 1.0, on(edge, blur));
}
