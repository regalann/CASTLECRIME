// Halının ve altın kakmanın desen parçaları. Uzaklıklar metredir, `blur` bir ekran noktasının yarısıdır.

// Yumuşak kenarlı adım: `d` artıysa 1.
float on(float d, float blur) {
	return smoothstep(-blur, blur, d);
}

// `d` ile `at` arasındaki şerit.
float stripe(float d, float at, float wide, float blur) {
	return on(d - at, blur) * on(at + wide - d, blur);
}

// Ekranda çizgiye dönen üçgenin yeri sonsuz okunabilir; gürültü ondan sayı olmayan bir renk çıkarır, tek böyle nokta
// parıltıyla koca bir beyaz topa döner. Öylesinin yerine `otherwise` geçer: sayı olmayan hiçbir sayıdan küçük değildir.
vec3 whole(vec3 color, vec3 otherwise) {
	return dot(color, vec3(1.0)) < 24.0 ? color : otherwise;
}
