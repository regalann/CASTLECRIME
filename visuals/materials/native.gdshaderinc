#ifndef NATIVE
#define NATIVE
// Eski ekran kartı çizicisi renkleri doğrusala çevirmeden hesaplar: elle yazılan renk ve parlaklık ona göre okunur.
vec3 native(vec3 linear) {
	return OUTPUT_IS_SRGB ? pow(linear, vec3(1.0 / 2.2)) : linear;
}

float linear_light(float light) {
	return OUTPUT_IS_SRGB ? pow(light, 2.2) : light;
}
#endif
