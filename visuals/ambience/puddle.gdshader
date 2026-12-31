shader_type spatial;
// Yağmur birikintisi: göğü ve şimşeği yansıtan koyu su. Düşen damlaların halkaları yayılır. Kenarı eğri büğrü bir
// lekedir; her birininki yerine göre başkadır.
render_mode depth_draw_never;

#include "res://visuals/materials/native.gdshaderinc"
#include "res://visuals/materials/water_net.gdshaderinc"

uniform float drips : hint_range(0.0, 1.0) = 1.0;   // gözlerin ne kadarına damla düşer
uniform float sea : hint_range(0.0, 1.0) = 0.0;     // 1: göğü görmeyen mahzende kalan deniz suyu; kendi rengi seçilir
uniform vec4 tide = vec4(0.0);                      // `TideMarks` verir; w: mahzende su ne kadar yükseldi

const float SHORE = 0.80;      // suyun kenarı, birikintinin yarı boyunun payı; puddles.gd içindekiyle aynıdır

varying vec2 local;            // birikintinin içinde, -1 ile 1 arası
varying vec2 at;               // dünyada (m)
varying flat float odd;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 57.0);
}

// Kendi gözüne düşen damladan yayılan halkanın eğimi.
vec2 ring(vec2 p, float pace) {
	vec2 cell = floor(p);
	float beat = TIME * pace + hash(cell) * 7.0;
	float age = fract(beat);
	vec2 drop = 0.5 + 0.22 * (vec2(hash(cell + floor(beat) * 1.7), hash(cell.yx - floor(beat) * 2.3)) * 2.0 - 1.0);
	vec2 away = fract(p) - drop;
	float far = length(away);
	float edge = far - age * 0.27;
	float falls = step(hash(cell * 1.3 + floor(beat) * 0.7), drips);
	return away / max(far, 0.001) * sin(edge * 90.0) * smoothstep(0.055, 0.0, abs(edge)) * (1.0 - age) * falls;
}

void vertex() {
	local = VERTEX.xz * 2.0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	odd = fract(dot(MODEL_MATRIX[3].xz, vec2(0.371, 0.713))) * 40.0;
}

void fragment() {
	float turn = atan(local.y, local.x);
	float shape = length(local) + 0.13 * sin(turn * 3.0 + odd) + 0.06 * sin(turn * 7.0 + odd * 2.3);
	float water = smoothstep(SHORE + 0.02, SHORE - 0.03, shape);
	// Uzaktaki halkalar kırpışmasın.
	float near = smoothstep(16.0, 5.0, length(VERTEX));
	vec2 slope = (ring(at * 2.6, 0.9) + ring(at.yx * 3.7 + 0.5, 1.3)) * 0.30 * near;
	NORMAL = normalize((VIEW_MATRIX * vec4(slope.x, 1.0, slope.y, 0.0)).xyz);
	ALBEDO = mix(vec3(0.030, 0.026, 0.020), mix(vec3(0.26, 0.29, 0.32), native(vec3(0.022, 0.085, 0.085)), sea), water);
	METALLIC = water * mix(1.0, 0.25, sea);
	ROUGHNESS = mix(1.0, 0.05, water);
	SPECULAR = mix(0.2, 0.7, sea);
	if (sea > 0.0) {
		// Yandan bakınca karşı duvarı yansıtır; kıyısında ince bir parlaklık döner.
		float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		float rim = smoothstep(0.030, 0.0, abs(shape - SHORE + 0.04));
		EMISSION = native(vec3(0.020, 0.075, 0.070)) * water * sea * (0.10 + 0.8 * grazing + 0.6 * rim + 1.2 * water_net(at * 1.6));
	}
	// Suyun çevresinde ıslanmış toprak.
	ALPHA = max(water * 0.94, smoothstep(1.0, SHORE, shape) * 0.45) * smoothstep(0.20, 0.02, tide.w);
}
