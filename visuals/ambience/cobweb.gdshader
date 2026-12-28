shader_type spatial;
// Köşeye gerilmiş ağ: ortadan çıkan teller ve aralarına sarkan halkalar.
render_mode cull_disabled, depth_draw_never, shadows_disabled;

varying vec3 corner;
varying float odd;

void vertex() {
	corner = vec3(VERTEX.x, -VERTEX.y, VERTEX.z);
	odd = INSTANCE_CUSTOM.x;
}

void fragment() {
	// Üç köşenin payından eşkenar üçgenin düzlemine
	vec2 at = corner.x * vec2(-0.866, 0.5) + corner.z * vec2(0.866, 0.5) + corner.y * vec2(0.0, -1.0);
	at -= vec2(odd - 0.5, 0.25 * odd) * 0.24;
	float away = length(at);
	float turn = atan(at.x, at.y) / 6.2831853 * 11.0;
	float between = abs(fract(turn) - 0.5) * 2.0;     // 1 telin üstü, 0 iki telin ortası
	float thread = (1.0 - between) * away * 0.285;    // tele uzaklık
	float ring = away * (1.0 + 0.16 * (1.0 - between * between)) * 7.5 + odd * 3.0;
	float loop = abs(fract(ring) - 0.5) / 7.5;
	float edge = min(corner.x, min(corner.y, corner.z));
	float px = fwidth(away) + 0.0001;
	float lines = max(1.0 - smoothstep(0.004, 0.004 + px * 1.5, thread), 0.75 * (1.0 - smoothstep(0.004, 0.004 + px * 1.5, loop)));
	lines = max(lines, 1.0 - smoothstep(0.006, 0.006 + px * 1.5, edge));
	// Uzaktan teller seçilmez, ağ ince bir tül olur.
	float veil = smoothstep(0.02, 0.10, px);
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	ALBEDO = vec3(0.82, 0.82, 0.88);
	ROUGHNESS = 0.9;
	ALPHA = mix(lines * 0.55, 0.20, veil) * smoothstep(0.0, 0.02, edge + 0.02);
}
