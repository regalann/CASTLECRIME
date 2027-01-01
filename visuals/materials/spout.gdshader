shader_type spatial;
// Çörtenin ağzından dökülen su (visuals/ambience/gargoyles.gd): beyaz telleri aşağı akar, kenarı saydamlaşır, düştükçe parçalanır.
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "grain.gdshaderinc"

uniform vec3 water : source_color = vec3(0.50, 0.66, 0.78);
uniform vec3 foam : source_color = vec3(0.90, 0.96, 1.0);

varying float fallen;

void vertex() {
	fallen = UV.y;
	VERTEX.xz += (vec2(noise(vec3(UV.y * 9.0 - TIME * 9.0, 1.0, TIME)), noise(vec3(UV.y * 9.0 - TIME * 9.0, 7.0, TIME))) - 0.5) * 0.05 * smoothstep(0.1, 0.9, UV.y);
}

void fragment() {
	float around = UV.x * TAU;
	vec3 at = vec3(cos(around) * 2.2, sin(around) * 2.2, (fallen - TIME) * 11.0);
	float strands = noise(vec3(at.xy * 1.6, at.z * 0.55));
	float beads = noise(at * vec3(1.0, 1.0, 2.0) + 5.0);
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	float broken = smoothstep(0.35, 0.95, fallen);
	ALBEDO = mix(water, foam, smoothstep(0.45, 0.75, strands) * 0.8);
	ALPHA = clamp(mix(0.72, smoothstep(0.38, 0.62, beads) * 0.85, broken) * (1.0 - rim * 0.55), 0.0, 1.0);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = ALBEDO * 0.06;
}
