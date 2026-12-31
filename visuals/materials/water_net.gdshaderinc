// Suyun kırıp topladığı ışık: ince, parlak bir ağ. Eğilip bükülen iki dalganın sıfır çizgileridir.
float water_net(vec2 at) {
	float t = TIME * 0.55;
	vec2 p = at * 2.1;
	p += 0.62 * sin(p.yx * 1.13 + vec2(t, -t * 1.2));
	p += 0.34 * sin(p.yx * 2.31 + vec2(1.7 - t * 1.5, t * 1.1));
	float net = abs(sin(p.x) + sin(p.y)) * 0.5;
	float swell = 0.55 + 0.45 * sin(at.x * 0.9 - t * 0.8 + sin(at.y * 0.7 + t * 0.5) * 1.6);
	return (0.65 * smoothstep(0.20, 0.02, net) + 0.35 * smoothstep(0.62, 0.0, net)) * swell;
}
