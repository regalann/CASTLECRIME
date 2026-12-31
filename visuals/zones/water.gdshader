shader_type spatial;
// Köşeli dalgalı su: kıyıda köpük, dipte koyuluk. Mahzen baskını ve denizde kullanılır.
render_mode cull_disabled, depth_draw_always, shadows_disabled;

#include "res://visuals/materials/depth.gdshaderinc"
#include "res://visuals/materials/water_net.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 shallow : source_color = vec3(0.22, 0.66, 0.64);
uniform vec3 deep : source_color = vec3(0.03, 0.17, 0.25);
uniform vec3 foam : source_color = vec3(0.86, 1.0, 0.96);
uniform float wave_height = 0.05;
uniform float wave_scale = 1.0;
varying vec3 at;

float wave(vec2 p) {
	p *= wave_scale;
	return sin(p.x * 1.1 + TIME * 1.3) * 0.45 + sin(p.y * 1.5 - TIME * 1.1 + p.x * 0.4) * 0.35 + sin((p.x + p.y) * 2.7 + TIME * 2.1) * 0.2;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave(at.xz) * wave_height;
	at.y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (!FRONT_FACING) {
		// Suyun altından bakınca: üstünü göstermeyen, kırışık kırışık parlayan bir tavan.
		float ripple = wave(at.xz * 3.4) * 0.5 + 0.5;
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = shallow * mix(0.35, 0.6, ripple) + foam * 0.34 * water_net(at.xz * 0.8);
		ALPHA = 0.92;
	} else {
		// Yüzey düz üçgenlerden oluşsun diye normal, komşu piksellerden alınır.
		vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(face, VIEW) < 0.0 ? -face : face;
		vec3 bottom = solid_at(SCREEN_UV, texture(depth_texture, SCREEN_UV).r, INV_PROJECTION_MATRIX);
		float below = max(VERTEX.z - bottom.z, 0.0);
		float murk = 1.0 - exp(-below * 1.1);
		float edge = smoothstep(0.30 + 0.10 * sin(TIME * 1.6 + at.x * 3.0 + at.z * 2.0), 0.0, below);
		vec3 color = mix(shallow, deep, murk);
		color = mix(color, foam, clamp(step(0.45, edge) * 0.85, 0.0, 1.0));
		ALBEDO = color;
		EMISSION = color * 0.10;
		ROUGHNESS = 0.42;
		SPECULAR = 0.12;
		ALPHA = clamp(0.62 + murk * 0.34 + step(0.45, edge) * 0.3, 0.0, 0.97);
	}
}
