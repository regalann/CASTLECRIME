shader_type spatial;
// Kutuyu dolduran yer sisi. Bakış çizgisinin sis içinde geçen boyunu hesaplar;
// kamera kutunun içindeyken de çalışır, üst yüzü oyundaki sınırla aynı yükseklikte biter.
// Yanları `soft` metrede dağılır; oyundaki sınır bu payın ortasındadır.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec3 color : source_color = vec3(0.42, 0.66, 0.34);
uniform vec3 half_size = vec3(1.0);
uniform float density = 0.34;
uniform float soft = 1.0;
// 1 dolu, 0 dağılmış.
uniform float amount : hint_range(0.0, 1.0) = 1.0;
varying vec3 local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	mat4 to_local = inverse(MODEL_MATRIX);
	vec3 eye = (to_local * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 ray = local - eye;
	float far = length(ray);
	ray /= far;

	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float solid = length(view.xyz / view.w);

	vec3 inverse_ray = 1.0 / (ray + vec3(1e-5));
	vec3 a = (-half_size - eye) * inverse_ray;
	vec3 b = (half_size - eye) * inverse_ray;
	vec3 low = min(a, b);
	float start = max(max(max(low.x, low.y), low.z), 0.0);
	float end = min(far, solid);
	if (end <= start) {
		discard;
	}
	// Altı yerden örnek: tepeye ve yanlara doğru seyrelir, yer yer topaklanır.
	float thick = 0.0;
	float span = (end - start) / 6.0;
	for (int i = 0; i < 6; i++) {
		vec3 p = eye + ray * (start + span * (float(i) + 0.5));
		float height = clamp((half_size.y - p.y) / (half_size.y * 2.0), 0.0, 1.0);
		vec2 drift = p.xz * 0.7 + vec2(TIME * 0.12, TIME * 0.07);
		float lumps = 0.55 + 0.9 * noise(drift) * noise(drift * 2.3 + 4.0) * 1.6;
		vec2 inside = (half_size.xz - abs(p.xz)) / soft;
		float rim = smoothstep(0.0, 1.0, min(inside.x, inside.y) + (noise(drift * 1.7) - 0.5) * 0.4);
		thick += smoothstep(0.0, 0.16, height) * (0.45 + 0.55 * height) * lumps * rim * span;
	}
	vec3 surface = eye + ray * start;
	ALBEDO = color * (0.75 + 0.45 * noise(surface.xz * 1.1 - TIME * 0.1));
	ALPHA = (1.0 - exp(-thick * density * amount)) * 0.92;
}
