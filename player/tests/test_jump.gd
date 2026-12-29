extends BodyTestCase
## Zıplamanın hissi: yayı, kısa sıçrama, kenardan geç basış, havada yön, iniş.

const HEIGHTS := [0.5, 1.0, 1.85, 2.7, 7.25]
const Gait := MovementRules.Gait

## Zıplar, inene kadar bekler. hold: tuşun basılı kaldığı kare. { peak, up, air, z } döndürür.
func jump(p: PlayerBody, hold := 60) -> Dictionary:
	var start := p.position
	var out := { "peak": 0.0, "up": 0, "air": 0, "far": 0.0 }
	p.wants_jump = true
	p.holds_jump = true
	noises.clear()
	while out.air < 120:
		await frames(1)
		if out.air > 0 and p.is_on_floor():
			break
		out.air += 1
		p.wants_jump = false
		p.holds_jump = out.air < hold
		if p.position.y - start.y > out.peak:
			out.peak = p.position.y - start.y
			out.up = out.air
	out.far = Vector2(p.position.x - start.x, p.position.z - start.z).length()
	await frames(2)
	return out

func standing(height: float) -> PlayerBody:
	fresh()
	var p := spawn(height)
	await frames(5)
	return p

func test_peak_does_not_grow() -> void:
	for h: float in HEIGHTS:
		var p := await standing(h)
		var got := await jump(p)
		near("%.2f m tam yazılan yüksekliğe çıkar" % h, got.peak, MovementRules.jump_height(h), 0.004)
		check("%.2f m inerken daha hızlı %s" % [h, got], got.air - got.up < got.up)
		equal("%.2f m bir kez duyulur" % h, noises.size(), 1)
		near("%.2f m iniş koşan adım kadar" % h, noises[0].loudness, p.step_loudness(Gait.RUN), p.step_loudness(Gait.RUN) * 0.02)

func test_normal_jump_is_snappier() -> void:
	var p := await standing(1.85)
	var got := await jump(p)
	check("havada 0,57 sn'den az kalır: %d kare" % got.air, got.air <= 32 and got.air >= 26)

func test_early_release_is_a_quiet_hop() -> void:
	for h: float in HEIGHTS:
		var p := await standing(h)
		var full := MovementRules.jump_height(h)
		var hop := await jump(p, 1)
		var most := 0.75 if h < 2.0 else 0.95
		check("%.2f m kısa basınca alçak sıçrar %.3f" % [h, hop.peak], hop.peak < full * most and hop.peak > full * 0.5)
		check("%.2f m sıçraması daha sessiz ama duyulur %s" % [h, noises.size()], noises.size() == 1
				and noises[0].loudness < p.step_loudness(Gait.RUN) * 0.97)
		var held := await jump(p, 12)
		check("%.2f m daha uzun basan daha yükseğe çıkar %.3f" % [h, held.peak], held.peak > hop.peak)

func test_late_press_at_the_edge() -> void:
	for late: int in [0, 3, 10]:
		fresh()
		box(Vector3(0, 0.5, 3), Vector3(6, 1, 6))
		var p := spawn(1.85, Vector3(0, 1, 2))
		p.move_input = Vector2(0, -1)
		p.wants_run = true
		await frames(10)
		while p.is_on_floor():
			await frames(1)
		await frames(late)
		p.wants_jump = true
		var peak := 0.0
		for i in 8:
			await frames(1)
			peak = maxf(peak, p.velocity.y)
		check("%d kare geç basan %s %.2f" % [late, "zıplar" if late < 6 else "düşer", peak], (peak > 2.0) == (late < 6))
		check("kenardan zıplayan daha yükseğe çıkmaz %.2f" % p.position.y, p.position.y < 1.0 + MovementRules.jump_height(1.85))

func test_no_second_jump_in_the_air() -> void:
	var p := await standing(1.85)
	p.wants_jump = true  # basılı kalan ya da yeniden basılan tuş
	var peak := 0.0
	for i in 24:
		await frames(1)
		peak = maxf(peak, p.position.y)
	near("havada ikinci zıplama yok", peak, MovementRules.jump_height(1.85), 0.004)

func test_shoved_off_the_edge_cannot_jump() -> void:
	fresh()
	box(Vector3(0, 0.5, 3), Vector3(6, 1, 6))
	var p := spawn(1.85, Vector3(0, 1, 0.4))
	await frames(5)
	EventBus.player_shoved.emit(1, 2, Vector3(0, 1.0, -5))
	p.wants_jump = true
	p.holds_jump = false
	var peak := 0.0
	for i in 20:
		await frames(1)
		peak = maxf(peak, p.position.y)
	check("savrulan zıplayıp yükselemez %.2f" % peak, peak < 1.1)

func test_steering_in_the_air() -> void:
	var kept := {}
	for h: float in HEIGHTS:
		fresh()
		var p := spawn(h, Vector3(0, 0, 20))
		p.wants_run = true
		p.move_input = Vector2(0, -1)
		await frames(180)
		var before := flat_speed(p)
		p.move_input = Vector2(0, 1)
		await jump(p)
		kept[h] = -p.velocity.z / before
		p.move_input = Vector2(0, -1)
		await frames(240)
		p.move_input = Vector2.ZERO
		var from := p.position
		var free := await jump(p)
		var speed: float = before - MovementRules.by_height(h, BodyTuning.BRAKE) * BodyTuning.AIR_DRIFT * free.air / 60.0
		check("%.2f m tuşu bırakınca momentumu sürer %.2f" % [h, free.far], free.far > speed * free.air / 60.0 and from.z > p.position.z)
	check("cüce havada geri dönebilir %s" % kept, kept[0.5] < 0.0 and kept[1.0] < 0.0)
	check("normal boy yönünü düzeltir", kept[1.85] < 0.4)
	check("dev dönemez", kept[7.25] > 0.7)

func test_jump_does_not_reach_farther() -> void:
	fresh()
	var p := spawn(1.85, Vector3(0, 0, 20))
	p.wants_run = true
	p.move_input = Vector2(0, -1)
	await frames(60)
	var got := await jump(p)
	check("koşarak atlanan mesafe eskisini (3,0 m) geçmez %.2f" % got.far, got.far < 3.0 and got.far > 2.4)

func test_ledge_from_its_foot() -> void:
	for h: float in [0.5, 1.0, 1.85]:
		var ledge := MovementRules.jump_height(h) - 0.04
		fresh()
		box(Vector3(0, ledge * 0.5, -10), Vector3(6, ledge, 16))
		var p := spawn(h, Vector3(0, 0, -2 + BodyTuning.RADIUS[HEIGHTS.find(h)] + 0.02))
		await frames(5)
		p.move_input = Vector2(0, -1)
		await jump(p)
		await frames(20)
		check("%.2f m dibinden zıplayıp %.2f m sekiye çıkar %.2f" % [h, ledge, p.position.y], p.position.y > ledge - 0.02)

func test_landing_from_high() -> void:
	for h: float in [0.5, 1.85, 7.25]:
		var last := 0.0
		for drop: float in [0.5, 1.5, 6.0]:
			fresh()
			var p := spawn(h, Vector3(0, drop, 0))
			await frames(100)
			var top := p.step_loudness(Gait.RUN) * BodyTuning.LAND_MULT_MAX - 0.001
			equal("%.2f m, %.1f m'den bir kez duyulur" % [h, drop], noises.size(), 1)
			check("%.2f m, %.1f m'den düşen daha gürültülü" % [h, drop], noises[0].loudness > last or noises[0].loudness >= top)
			check("gürültünün sınırı var", noises[0].loudness < top + 0.002)
			last = noises[0].loudness

func test_eye_dips_on_landing() -> void:
	var depth := {}
	for h: float in HEIGHTS:
		var p := await standing(h)
		var level := p.eye_height()
		p.wants_jump = true
		var lowest := level
		var step := 0.0
		var last := level
		for i in 90:
			await frames(1)
			p.wants_jump = false
			lowest = minf(lowest, p.eye_height())
			step = maxf(step, absf(p.eye_height() - last))
			last = p.eye_height()
		depth[h] = level - lowest
		near("%.2f m'nin gözü yerine döner" % h, last, level, 0.001)
		check("%.2f m'nin gözü sıçramaz" % h, step < depth[h] * 0.5)
	for i in range(1, HEIGHTS.size()):
		check("%.2f m daha çok çöker %s" % [HEIGHTS[i], depth], depth[HEIGHTS[i]] > depth[HEIGHTS[i - 1]])
	near("normal boy", depth[1.85], BodyTuning.LAND_DIP[2], 0.006)

func test_low_ceiling_and_stairs() -> void:
	fresh()
	box(Vector3(0, 2.5, 0), Vector3(20, 1, 20))
	var p := spawn(1.85)
	await frames(5)
	var got := await jump(p)
	check("başı tavana değen hemen iner %s" % got, got.peak < 0.16 and got.air < 16)
	# İnerken basamak basamak düşme sesi ya da çökme olmaz.
	fresh()
	for i in 8:
		box(Vector3(0, 0.1 * (8 - i), -0.3 * i), Vector3(4, 0.2 * (8 - i), 0.3))
	box(Vector3(0, 0.8, 2.15), Vector3(4, 1.6, 4))
	p = spawn(1.85, Vector3(0, 1.6, 2))
	await frames(5)
	noises.clear()
	p.move_input = Vector2(0, -1)
	await frames(110)
	check("merdivenden indi %s" % p.position, p.position.y < 0.05)
	check("yürüyen adım kadar ses çıkardı", noises.all(func(n: Dictionary) -> bool:
		return n.loudness <= p.step_loudness(Gait.WALK) + 0.001))
