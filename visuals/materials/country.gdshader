shader_type spatial;
// Şatonun dışındaki zemin ve tepeler: avlunun çimiyle aynı yamalar ve ot çizgileri; karlı yerde ot yoktur. `half_width`
// verilince içinden yol geçer (`MeadowMesh.road`): tekerlek izleri çökmüş, ortasında ot kalmış, kenarını çim dişlemiş.
// Yolun UV'si metredir: x ortadan yana, y yol boyunca. Çim dünyadaki yerinden boyanır, şeridin altındakiyle birdir.
#include "lawn.gdshaderinc"

uniform vec3 grass : source_color = vec3(0.31, 0.54, 0.29);
uniform vec3 soil : source_color = vec3(0.38, 0.32, 0.25);
uniform vec3 gravel : source_color = vec3(1.0);
uniform float half_width = 0.0;   // m
uniform bool snowy = false;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float blur = max(length(fwidth(at)), 0.002) * 0.5;
	vec3 color = grass * COLOR.rgb * (snowy ? vec3(0.94 + 0.12 * sod_noise(at * 0.4)) : lawn_tone(at));
	if (!snowy) {
		color = brushed(color, at, blur);
	}
	// Uzakta kenarı düzleşir ki kırpışmasın.
	float inside = half_width - 0.35 - abs(UV.x) + ragged(at) * 1.6 * fine_at(blur * 0.15);
	if (half_width > 0.0 && inside > -blur) {
		vec3 dirt = trodden_soil(soil, gravel, at, inside, blur);
		// İki tekerlek izi, 0,62-1,06 m.
		float across = abs(UV.x) + (sod_noise(at * 0.9) - 0.5) * 0.16;
		dirt *= 1.0 - 0.30 * smoothstep(0.56, 0.70, across) * smoothstep(1.12, 0.98, across);
		float tuft = 0.42 - across - (1.0 - smoothstep(0.35, 0.65, sod_noise(UV * vec2(1.0, 0.55)))) * 0.55 + ragged(at);
		dirt = mix(dirt * (1.0 - 0.22 * smoothstep(-0.10, 0.0, tuft)), color * 1.15, smoothstep(-blur, blur, tuft));
		color = mix(color, dirt, smoothstep(-blur, blur, inside));
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
