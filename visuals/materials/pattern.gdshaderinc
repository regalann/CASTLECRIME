// Halının ve altın kakmanın desen parçaları. Uzaklıklar metredir, `blur` bir ekran noktasının yarısıdır.

// Yumuşak kenarlı adım: `d` artıysa 1.
float on(float d, float blur) {
	return smoothstep(-blur, blur, d);
}

// `d` ile `at` arasındaki şerit.
float stripe(float d, float at, float wide, float blur) {
	return on(d - at, blur) * on(at + wide - d, blur);
}
