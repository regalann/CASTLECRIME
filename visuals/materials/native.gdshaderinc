#ifndef NATIVE
#define NATIVE
// Eski ekran kartı çizicisi renkleri doğrusala çevirmeden hesaplar: elle yazılan renk ve parlaklık ona göre okunur.
vec3 native(vec3 linear) {
	return OUTPUT_IS_SRGB ? pow(linear, vec3(1.0 / 2.2)) : linear;
}

// Eski ekran kartı çizicisinde okunan rengin doğrusalı: karıştırıp bölmek iki çizicide aynı sonucu versin; `native` geri çevirir.
vec3 linear_color(vec3 color) {
	return OUTPUT_IS_SRGB ? pow(color, vec3(2.2)) : color;
}

float linear_light(float light) {
	return OUTPUT_IS_SRGB ? pow(light, 2.2) : light;
}

// Toplanarak karışan (blend_add) yüzeyin rengi. Parlaklığı ALPHA'ya değil buna yaz: eski çizici o yüzeylerde ALPHA'yı yok
// sayabiliyor, üstelik rengi önce tonlayıp sonra eklediği için sönük ışığı yutuyor.
vec3 added(vec3 light) {
	return OUTPUT_IS_SRGB ? pow(max(light, vec3(0.0)), vec3(1.0 / 1.6)) : light;
}
#endif
