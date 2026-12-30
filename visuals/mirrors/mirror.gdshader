shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Aynanın camı. Yakında o anki yansımayı (`seen`), uzakta şato kurulurken çekilmiş görüntüyü (`memory`) gösterir.
// İkisi de camın arkasındaki gözden çizilir, sağı solu burada yer değiştirir. Lunapark aynası görüntüyü burada büker.

uniform sampler2D seen : filter_linear, repeat_disable;
uniform sampler2D memory : filter_linear, repeat_disable, hint_default_black;
uniform vec2 span = vec2(1.0, 2.0);     // m, görüntünün cam düzleminde kapladığı yer
uniform vec4 bend = vec4(1.0, 1.0, 0.0, 0.0);  // camın enine ve boyuna kaç kat yer sığdığı, boğumu, salınımı
uniform float clear : hint_range(0.0, 1.0) = 0.0;
uniform float lit : hint_range(0.0, 1.0) = 1.0;
uniform vec3 glow = vec3(0.05);         // odanın ortalama ışığı, camdaki parıltılar için

const vec3 SILVER = vec3(0.93, 0.965, 0.975);
const float BEVEL = 0.10;               // m, pahlı kenarın görüntüyü kaydırması

varying vec2 at;
varying vec2 slope;
varying vec2 eye;

void vertex() {
	at = VERTEX.xy;
	slope = NORMAL.xy;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xy;
}

vec3 smooth_look(sampler2D view, vec2 uv, vec2 dx, vec2 dy) {
	return (texture(view, uv + dx).rgb + texture(view, uv - dx).rgb + texture(view, uv + dy).rgb + texture(view, uv - dy).rgb) * 0.25;
}

void fragment() {
	vec2 place = at - slope * BEVEL;
	place = vec2(place.x * (bend.x + bend.z * sin(place.y * 4.6 + 0.6)) + bend.w * sin(place.y * 3.4), place.y * bend.y);
	vec2 uv = 0.5 - place / span;
	vec3 color = smooth_look(seen, uv, dFdx(uv) * 0.3, dFdy(uv) * 0.3);
	color = mix(texture(memory, uv).rgb * lit, color, clear) * SILVER;
	// Camın üstünden eğik geçen iki ışık şeridi; bakan yürüdükçe ağır ağır kayar.
	float slant = at.x * 0.92 - at.y * 0.40 + (at.x - eye.x) * 0.10;
	float shine = smoothstep(0.17, 0.15, abs(slant + 0.10)) * 0.55 + smoothstep(0.045, 0.030, abs(slant - 0.16)) * 0.55;
	shine += dot(slope, slope) * 9.0;
	ALBEDO = color + glow * lit * shine * 0.22;
}
