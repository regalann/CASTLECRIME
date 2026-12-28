shader_type canvas_item;
// Sersemleyenin gözünden: görüntü ikiye ayrılıp salınır, kenarlar kararır, üstte yıldızlar döner.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float aspect = 1.778;

const int STARS = 6;

// Beş köşeli yıldızın kenarına uzaklık, içerisi eksi.
float star(vec2 p, float r, float turn) {
	float angle = atan(p.x, p.y) + turn;
	float part = 6.2831853 / 5.0;
	angle = abs(mod(angle + part * 0.5, part) - part * 0.5);
	vec2 q = length(p) * vec2(sin(angle), cos(angle));
	// Uçtan girintiye giden kenar
	vec2 tip = vec2(0.0, r);
	vec2 dent = r * 0.48 * vec2(sin(part * 0.5), cos(part * 0.5));
	vec2 edge = dent - tip;
	vec2 out_of = normalize(vec2(-edge.y, edge.x));
	return dot(q - tip, out_of);
}

void fragment() {
	vec2 sway = vec2(sin(TIME * 2.3), 0.5 * cos(TIME * 1.7)) * 0.020 * amount;
	vec3 color = mix(texture(screen, SCREEN_UV + sway).rgb, texture(screen, SCREEN_UV - sway).rgb, 0.5);
	vec2 at = (UV - 0.5) * vec2(aspect, 1.0);
	color *= 1.0 - amount * 0.62 * smoothstep(0.30, 0.95, length(at * vec2(0.72, 1.0)));
	for (int i = 0; i < STARS; i++) {
		float turn = 6.2831853 * (float(i) / float(STARS) + TIME * 0.42);
		// Halka başın çevresinde yatık durur: öndeki alçakta ve büyük, arkadaki yüksekte ve küçük.
		float near = sin(turn) * 0.5 + 0.5;
		vec2 centre = vec2(cos(turn) * 0.50, mix(-0.40, -0.27, near) + 0.012 * sin(TIME * 5.0 + float(i)));
		float size = mix(0.026, 0.060, near) * amount;
		float inside = star(at - centre, size, sin(TIME * 3.0 + float(i)) * 0.6);
		color = mix(vec3(0.10, 0.08, 0.16), color, smoothstep(0.0, 0.003, inside - 0.007));
		color = mix(mix(vec3(0.86, 0.60, 0.10), vec3(1.0, 0.85, 0.23), near), color, smoothstep(0.0, 0.003, inside));
	}
	COLOR = vec4(color, 1.0);
}
