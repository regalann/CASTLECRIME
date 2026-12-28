shader_type spatial;
// Mobilyanın mavi kumaşı şatonun rengine boyanır; tahtası, yastığı ve çarşafı kendi renginde kalır.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 cloth : source_color = vec3(0.18, 0.35, 0.60);

void fragment() {
	vec3 own = texture(atlas, UV).rgb;
	float blue = smoothstep(0.06, 0.20, own.b - own.r);
	float light = dot(own, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(own, cloth * (0.45 + light * 1.25), blue);
	ROUGHNESS = 1.0;
	SPECULAR = 0.12;
}
