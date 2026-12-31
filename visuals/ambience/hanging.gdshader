shader_type spatial;
// Kirişten ya da ipten sarkan süs: esintide salınır, başı değen dev onu iter.
render_mode world_vertex_coords, shadows_disabled;

#include "../materials/dyed.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable; // yeşil: pürüz, mavi: metal
// Kırmızısı ve moru şatonun renklerini giysin mi (zeplin, çamaşır)?
uniform bool dyes = false;
// Alev cilalı parçaların kendi ışığı (ampul); cilanın pürüzü başka hiçbirinde yoktur.
uniform float glow = 0.0;
const float FLAME = 0.81;

// Oyuncuların ayağının yeri (xyz) ve boyu (w).
uniform vec4 players[5];

void vertex() {
	vec3 odd = INSTANCE_CUSTOM.xyz;
	vec3 beam = MODEL_MATRIX[3].xyz;
	vec2 lean = vec2(sin(TIME * (0.8 + odd.x * 0.5) + odd.y * 6.28), cos(TIME * (0.7 + odd.y * 0.4) + odd.z * 6.28)) * 0.035;
	for (int i = 0; i < 5; i++) {
		vec3 feet = players[i].xyz;
		float tall = players[i].w;
		vec2 away = beam.xz - feet.xz + vec2(0.001, 0.0);
		// Kirişin üstünde duran üst kattadır, değmez.
		float reaches = clamp((feet.y + tall - beam.y + 1.0) * 2.0, 0.0, 1.0) * step(feet.y, beam.y);
		lean += normalize(away) * reaches * 0.9 * (1.0 - smoothstep(0.1, tall * 0.09 + 0.45, length(away)));
	}
	float depth = max(beam.y - VERTEX.y, 0.0);
	float turn = min(length(lean), 1.2);
	VERTEX.xz += normalize(lean + vec2(0.0001, 0.0)) * sin(turn) * depth;
	VERTEX.y += depth * (1.0 - cos(turn));
}

void fragment() {
	vec4 shine = texture(finish, UV);
	vec3 base = texture(atlas, UV).rgb;
	ALBEDO = dyes ? dyed(base, UV.x) : base;
	ROUGHNESS = shine.g;
	METALLIC = shine.b;
	EMISSION = ALBEDO * glow * step(FLAME, shine.g);
}
