shader_type spatial;
// Kayan yıldız: parlak bir baş ve arkasında incelip sönen iz. `flight` 0'dan 1'e gidince yolunu bitirir.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.84, 0.92, 1.0);
uniform vec2 size = vec2(110.0, 8.0);  // m, karenin boyu ve eni
uniform float flight : hint_range(0.0, 1.0) = 0.0;

const float TRAIL = 17.0;     // m, izin üçte bire söndüğü uzunluk
const float THICK = 0.55;     // m, izin başa yakın yarı eni
const float SPARK = 1.0;      // m, başın yarı eni
const float HALO = 3.2;       // m, başın çevresindeki parıltınınki

void fragment() {
	float head = mix(HALO, size.x - HALO, flight);
	float behind = head - UV.x * size.x;          // m, başın gerisi artı
	float aside = (UV.y - 0.5) * size.y;
	float thick = THICK * mix(0.35, 1.0, exp(-max(behind, 0.0) / TRAIL));
	float trail = step(0.0, behind) * exp(-behind / TRAIL) * exp(-aside * aside / (thick * thick));
	float off = behind * behind + aside * aside;
	float glow = 3.0 * exp(-off / (SPARK * SPARK)) + 0.22 * exp(-off / (HALO * HALO));
	float life = smoothstep(0.0, 0.15, flight) * smoothstep(1.0, 0.65, flight);
	ALBEDO = color * (trail * 1.6 + glow) * life;
}
