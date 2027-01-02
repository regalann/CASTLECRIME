shader_type spatial;
// Pencereden giren ay ışığı. Eğik bir kutudur; bakış çizgisi içinde ne kadar yol alıyorsa o kadar parlar,
// böylece kenarları yumuşaktır ve kamera huzmenin içindeyken de doğru görünür.
render_mode unshaded, blend_add, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://visuals/materials/depth.gdshaderinc"
#include "res://visuals/materials/native.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 tint : source_color = vec3(0.62, 0.72, 1.0);
// Bir metrelik huzmenin parlaklığı.
uniform float density = 0.16;
varying vec3 local;
varying flat vec3 eye;

void vertex() {
	local = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	// Işının birimi: 0 kamera, 1 kutunun arka yüzü.
	vec3 ray = local - eye;
	float solid = solid_at(SCREEN_UV, texture(depth_texture, SCREEN_UV).r, INV_PROJECTION_MATRIX).z / VERTEX.z;

	vec3 inverse_ray = 1.0 / (ray + vec3(1e-6));
	vec3 low = min((-0.5 - eye) * inverse_ray, (0.5 - eye) * inverse_ray);
	float start = max(max(max(low.x, low.y), low.z), 0.0);
	float end = min(1.0, solid);
	if (end <= start) {
		discard;
	}
	// Pencerenin ağzında en parlaktır; yere ve kenarlarına doğru erir.
	float light = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 p = eye + ray * mix(start, end, (float(i) + 0.5) / 4.0);
		vec2 side = smoothstep(vec2(0.5), vec2(0.12), abs(p.xy));
		light += side.x * side.y * (1.0 - smoothstep(0.1, 1.0, p.z + 0.5)) / 4.0;
	}
	ALBEDO = added(tint * (1.0 - exp(-(end - start) * length(VERTEX) * density * light)));
}
