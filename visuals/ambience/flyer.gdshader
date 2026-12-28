shader_type spatial;
// Kulenin çevresinde dönen kuş, yarasa ve ejderha; ışığın çevresinde pervane; göğe yükselen balon.
// Örneğin kendi verisi: x yarıçap (m), y tur/sn (eksi ise ters yöne), z evre (0-1), w yükseklik (m).
render_mode cull_disabled;

uniform float size = 1.0;
uniform float flap = 14.0;
uniform float glide : hint_range(0.0, 1.0) = 0.0;
uniform float jitter = 0.0;
// 0'dan büyükse uçmaz, bu kadar (m) yükselip yeniden başlar.
uniform float rise = 0.0;
// Ejderhanın ağzı; saydamlığı 0 olan köşeler oradan çıkan alevdir.
uniform vec3 mouth = vec3(0.0);

varying float fire;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float odd = own.z * 40.0;
	float turn = 6.2831853 * (TIME * own.y + own.z);
	vec3 outward = vec3(cos(turn), 0.0, sin(turn));
	vec3 p = VERTEX;
	fire = 1.0 - COLOR.a;
	if (fire > 0.5) {
		float t = fract(TIME * 0.13 + own.z * 3.0);
		p = mouth + (p - mouth) * smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.07, 0.10, t)) * (0.9 + 0.2 * sin(TIME * 40.0));
	}
	p *= size;
	if (rise > 0.0) {
		float t = fract(TIME * 0.55 / rise + own.z);
		float grown = smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(0.92, 1.0, t));
		vec3 sway = vec3(sin(TIME * 0.5 + odd), 0.0, cos(TIME * 0.37 + odd)) * 0.8;
		VERTEX = p * grown + outward * own.x + sway + vec3(0.0, own.w + t * rise, 0.0);
	} else {
		// Süzülen kuş kanadını açık tutar, arada çırpar.
		float soar = glide * smoothstep(-0.3, 0.4, sin(TIME * 0.6 + odd));
		float beat = mix(sin(TIME * flap + odd) * 0.75, 0.16, soar);
		p.y += abs(p.x) * sin(beat);
		p.x *= cos(beat);
		vec3 ahead = vec3(-sin(turn), 0.0, cos(turn)) * sign(own.y);
		vec3 up = normalize(vec3(0.0, 1.0, 0.0) - outward * 0.35);
		vec3 side = normalize(cross(up, ahead));
		float far = own.x + sin(TIME * 1.3 + odd) * jitter;
		float high = own.w + sin(TIME * 0.9 + odd * 1.7) * jitter + sin(TIME * 2.6 + odd) * jitter * 0.35;
		VERTEX = outward * far + vec3(0.0, high, 0.0) + side * p.x + up * p.y + ahead * p.z;
		NORMAL = normalize(side * NORMAL.x + up * NORMAL.y + ahead * NORMAL.z);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	// Gece göğünde seçilsin diye biraz kendi ışığı.
	EMISSION = fire > 0.5 ? vec3(3.2, 1.1, 0.22) : COLOR.rgb * 0.16;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
