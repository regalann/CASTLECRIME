// Mobilyanın ahşap şeridine boyanmış tahtalarının damarı. treasure.png'de şeridin ortası rengin kendisidir; tahtanın hangi
// yöne uzandığını şeridin solundan, ortasından ya da sağından alınmış olması söyler (assets/_build/treasure_art.py: RUNS).
#include "grain.gdshaderinc"

const float STRIPS = 32.0;
const float WOOD = 10.0;       // ilk ahşap şeridi; koyusu ve açığı ardından gelir
const float MARBLES = 6.0;     // mermer; taş ardından gelir
const float PICTURES = 0.375;  // dokunun bundan yukarısında resimler durur

varying vec3 spot;
varying vec3 spot_normal;
varying flat float maker;      // her mobilyanın damarı ayrıdır

void vertex() {
	spot = VERTEX;
	spot_normal = NORMAL;
	maker = hash(floor(MODEL_MATRIX[3].xyz * 8.0)) * 0.6;
}

// SPECULAR: mat kumaş ışığı ayna gibi geri atmaz, atarsa meşalenin yanındaki perdenin her kıvrımında kesik kesik sarı bir
// çizgi yanar. Tahta ile taş cilalıdır.
float sheen(vec2 uv, float rough) {
	float strip = floor(uv.x * STRIPS);
	bool hard = uv.y > PICTURES && (strip >= WOOD && strip < WOOD + 3.0 || strip >= MARBLES && strip < MARBLES + 2.0);
	return hard ? 0.5 : mix(0.5, 0.12, smoothstep(0.55, 0.70, rough));
}

vec3 grained(vec3 color, vec2 uv) {
	float strip = uv.x * STRIPS - WOOD;
	if (strip < 0.0 || strip > 3.0 || uv.y < PICTURES) {
		return color;
	}
	float lane = fract(strip);
	vec3 way = abs(spot_normal);
	vec2 at;
	if (lane < 0.375) {
		at = vec2(spot.x, way.y > way.z ? spot.z : spot.y);
	} else if (lane > 0.625) {
		at = vec2(spot.z, way.y > way.x ? spot.x : spot.y);
	} else {
		at = vec2(spot.y, way.z > way.x ? spot.x : spot.z);
	}
	at *= vec2(1.3, 1.7);
	return whole(timber(color, at, maker, 0.4 + maker, max(length(fwidth(at)), 0.002) * 0.5), color);
}
