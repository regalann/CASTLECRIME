shader_type spatial;
// Yerdeki ayakkabı izi. Örneğin rengi bulaşanın rengi, saydamlığı ne kadar koyu bastığı.
// Örneğin kendi verisi: x basıldığı an (`clock` ile aynı saat), y sol ayak 1 / sağ ayak -1, z ıslaksa 1.
render_mode depth_draw_never, shadows_disabled, cull_back;

uniform float clock;

const float LASTS = 50.0;      // sn

varying float dark;
varying float wet;
varying float side;

void vertex() {
	dark = COLOR.a * (1.0 - smoothstep(0.55, 1.0, (clock - INSTANCE_CUSTOM.x) / LASTS));
	side = INSTANCE_CUSTOM.y;
	wet = INSTANCE_CUSTOM.z;
	VERTEX *= step(0.01, dark);
}

void fragment() {
	// at.y: 1 burun, -1 topuk
	vec2 at = (UV - 0.5) * 2.0;
	at.x *= side;
	float sole = length((at - vec2(0.05 + 0.10 * at.y, 0.32)) / vec2(0.84, 0.66));
	float heel = length((at - vec2(0.02, -0.64)) / vec2(0.66, 0.36));
	float tread = smoothstep(0.30, 0.45, abs(fract(at.y * 4.5) - 0.5) * 2.0) * 0.35 + 0.65;
	ALBEDO = COLOR.rgb;
	ALPHA = dark * smoothstep(1.0, 0.86, min(sole, heel)) * mix(tread, 1.0, wet);
	ROUGHNESS = mix(0.95, 0.08, wet);
	SPECULAR = mix(0.2, 0.7, wet);
}
