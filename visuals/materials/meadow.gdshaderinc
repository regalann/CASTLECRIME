// Avludaki ot, çiçek, mantar, kristal ve kar. Köşe renginin anlamı meadow_mesh.gd'dedir; çiçeğin rengi örneğin kendi
// verisinden gelir. Rüzgârda sallanır, yürüyenin ayağından kaçıp yatar. `TURF` tanımlıysa bakanın çevresinde biten kısa
// çimdir: patikada bitmez, uzaklaştıkça yere iner.
#include "lawn.gdshaderinc"

uniform vec3 grass : source_color = vec3(0.31, 0.54, 0.29);
uniform float glow = 0.0;
// Oyuncuların ayakları: xyz yeri, w yatırdığı çemberin yarıçapı (m).
uniform vec4 feet[5];
#ifdef TURF
uniform float reach = 13.0;    // m, çimin göründüğü en uzak yer
#endif
varying vec3 petal;
varying vec3 facing;

void vertex() {
	petal = INSTANCE_CUSTOM.rgb;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef TURF
	float tall = smoothstep(0.02, -0.16, trail_depth(root.xz)) * smoothstep(reach, reach * 0.55, distance(root, CAMERA_POSITION_WORLD));
	at = root + (at - root) * tall;
	petal = grass * lawn_tone(root.xz);
#endif
	float loose = COLOR.b * COLOR.b;
	float gust = sin(TIME * 1.5 + dot(root.xz, vec2(0.55, 0.35))) + 0.45 * sin(TIME * 3.7 + dot(root.xz, vec2(1.7, 2.3)));
	at.xz += vec2(0.94, -0.34) * gust * 0.035 * loose;
	for (int i = 0; i < 5; i++) {
		vec2 away = root.xz - feet[i].xz;
		float near = (1.0 - smoothstep(feet[i].w * 0.4, feet[i].w, length(away))) * step(abs(root.y - feet[i].y), 0.6);
		at.xz += normalize(away + vec2(0.001)) * near * 0.22 * COLOR.b;
		at.y -= (at.y - root.y) * near * 0.65 * step(0.001, COLOR.b);
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	// Yapraklar çimle aynı ışığı alır.
	facing = normalize(mix(normalize(mat3(MODEL_MATRIX) * NORMAL), vec3(0.0, 1.0, 0.0), COLOR.r < 0.1 ? 1.0 : 0.45));
}

void fragment() {
	vec3 color = petal;
#ifndef TURF
	if (COLOR.r < 0.1) {
		color = grass;
	} else if (COLOR.r < 0.3) {
		color = vec3(0.030, 0.022, 0.026);
	} else if (COLOR.r < 0.5) {
		color = mix(vec3(0.80, 0.72, 0.58), petal, 0.15);
	} else if (COLOR.r < 0.8) {
		color = vec3(0.95, 0.70, 0.22);
	}
	EMISSION = petal * glow * COLOR.g * step(0.8, COLOR.r);
#endif
	ALBEDO = color * COLOR.g;
	// Arkadan bakınca da aynı yön; yoksa öbeğin yarısı kapkara kalır.
	NORMAL = normalize((VIEW_MATRIX * vec4(facing, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
