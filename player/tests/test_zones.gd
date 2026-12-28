extends BodyTestCase
## Çalıştırma: tests/run.sh test_zones
## Şatolardaki alanların (zemin, su, rüzgâr) ve tutulmanın gövdeye etkisi.

const Gait := MovementRules.Gait

func zone(kind: BodyZone, at: Vector3, size: Vector3) -> BodyZone:
	kind.size = size
	kind.position = at
	world.add_child(kind)
	return kind

func water(depth: float, size := Vector3(20, 4, 20)) -> WaterZone:
	var pool := WaterZone.new()
	pool.target_depth = depth
	return zone(pool, Vector3.ZERO, size)

func wind(size := Vector3(30, 4, 30)) -> WindZone:
	var gust := WindZone.new()
	gust.active = true
	return zone(gust, Vector3.ZERO, size)

## Alanda birkaç adım atıp en yüksek adım şiddetini döndürür.
func loudest_step(tag: StringName, height: float, crouch := false, remote := false) -> float:
	fresh()
	var ground := FloorZone.new()
	ground.tag = tag
	zone(ground, Vector3.ZERO, Vector3(4, 0.3, 60))
	var p := spawn(height, Vector3(0, 0, 10), 7)
	if remote:
		p.set_multiplayer_authority(7)
	p.wants_crouch = crouch
	await frames(30)
	noises.clear()
	p.move_input = Vector2(0, -1)
	for i in 180:
		if remote and i % 2 == 0:
			p.global_position.z -= 3.2 / 30.0
		await frames(1)
	equal("zemin adı", p.floor_tag(), tag)
	return noises.map(func(n: Dictionary) -> float: return n.loudness).max()

func test_floor_noise() -> void:
	var plain := func(h: float, gait: Gait) -> float: return MovementRules.step_loudness(gait, h)
	near("uzunun altında tahta dört kat gıcırdar", await loudest_step(&"creaky_floor", 1.85), plain.call(1.85, Gait.WALK) * 4.0)
	near("kısa olan gıcırdatmaz", await loudest_step(&"creaky_floor", 1.5), plain.call(1.5, Gait.WALK))
	near("çömelen az gıcırdatır", await loudest_step(&"creaky_floor", 1.85, true), plain.call(1.85, Gait.CROUCH) * 4.0)
	near("altın zemin herkeste üç kat", await loudest_step(&"gold_floor", 1.0), plain.call(1.0, Gait.WALK) * 3.0)
	near("uzaktaki kopyada da gıcırdar", await loudest_step(&"creaky_floor", 1.85, false, true), plain.call(1.85, Gait.WALK) * 4.0)

func test_floor_edge() -> void:
	fresh()
	var ground := zone(FloorZone.new(), Vector3.ZERO, Vector3(2, 0.3, 2)) as FloorZone
	var p := spawn(1.85, Vector3(1.2, 0, 0))
	await frames(5)
	equal("kenarına değmek basmak değildir", p.floor_tag(), &"")
	p.teleport(Vector3.ZERO)
	await frames(5)
	equal("üstüne çıkınca basar", p.floor_tag(), &"creaky_floor")
	ground.free()
	await frames(2)
	equal("silinen zeminin etkisi kalmaz", p.floor_tag(), &"")
	check("alan listesi boşalır", p.zones.is_empty())

func test_who_swims() -> void:
	for h: float in [1.0, 1.35, 1.85, 2.0, 2.1, 2.7]:
		fresh()
		water(1.8)
		var p := spawn(h)
		await frames(240)
		var swims := h < 2.05
		equal("%.2f m, 1,80 m suda yüzer" % h, p.is_swimming(), swims)
		var head := p.position.y + p.body_height
		if swims:
			near("%.2f m yüzenin başı suyun 25 cm üstünde" % h, head, 2.05, 0.03)
			check("%.2f m yüzen yerde sayılmaz" % h, not p.is_grounded())
		else:
			near("%.2f m ayakta durur" % h, p.position.y, 0.0, 0.02)
			check("%.2f m yerde" % h, p.is_grounded())
		check("%.2f m duran ses çıkarmaz %s" % [h, noises], noises.size() <= 1)

func test_swimming_speed_and_noise() -> void:
	fresh()
	water(1.8, Vector3(20, 4, 60))
	var p := spawn(1.35, Vector3(0, 0, 25))
	await frames(180)
	noises.clear()
	p.move_input = Vector2(0, -1)
	p.wants_run = true
	await frames(120)
	near("yüzme hızı", flat_speed(p), MovementRules.top_speed(Gait.SWIM, 1.35), 0.05)
	await frames(300)
	check("yüzen şapırtı çıkarır %d" % noises.size(), noises.size() >= 8)
	near("kulaç yürümekten gürültülü", noises[-1].loudness, MovementRules.step_loudness(Gait.WALK, 1.35) * 2.0)
	var wading := spawn(2.7, Vector3(5, 0, 25), 2)
	wading.move_input = Vector2(0, -1)
	await frames(180)
	var dry := MovementRules.top_speed(Gait.WALK, 2.7)
	check("suda yürüyen yavaşlar %.2f" % flat_speed(wading), flat_speed(wading) < dry * 0.8 and flat_speed(wading) > dry * 0.6)

func test_tide_rises_and_falls() -> void:
	fresh()
	var pool := water(0.0)
	var p := spawn(1.6)
	var changes: Array[bool] = []
	p.swimming_changed.connect(func(on: bool) -> void: changes.append(on))
	await frames(10)
	noises.clear()
	pool.target_depth = 1.8
	var highest := 0.0
	for i in 480:
		await frames(1)
		highest = maxf(highest, p.position.y)
	check("su yükselince yüzer", p.is_swimming())
	check("sudan fırlamaz %.2f" % highest, highest < 0.47)
	pool.target_depth = 0.0
	await frames(480)
	check("su çekilince yere basar", p.is_grounded() and absf(p.position.y) < 0.02)
	equal("bir kez başlar, bir kez biter", changes, [true, false] as Array[bool])
	check("kıpırdamadan yükselip inen ses çıkarmaz %s" % [noises], noises.is_empty())

func test_height_change_in_water() -> void:
	fresh()
	water(1.8)
	var p := spawn(1.6)
	await frames(120)
	check("önce yüzer", p.is_swimming())
	EventBus.height_changed.emit(1, 2.4)
	await frames(120)
	check("arkadaşından boy alınca ayağı yere değer %s" % p.position, not p.is_swimming() and absf(p.position.y) < 0.02)
	EventBus.height_changed.emit(1, 1.2)
	await frames(180)
	check("boyunu verince yeniden yüzer", p.is_swimming())
	near("başı yine dışarıda", p.position.y + p.body_height, 2.05, 0.03)

func test_falling_into_water() -> void:
	fresh()
	water(3.0)
	var p := spawn(1.6, Vector3(0, 5.5, 0))
	var lowest := 9.0
	for i in 300:
		await frames(1)
		lowest = minf(lowest, p.position.y)
	near("suya düşen yüzeye çıkar", p.position.y + p.body_height, 3.25, 0.03)
	check("dibe çarpmaz %.2f" % lowest, lowest > 0.1)
	equal("tek bir şlap", noises.size(), 1)

func test_no_crouch_under_water() -> void:
	fresh()
	water(1.4)
	var p := spawn(1.85)
	p.wants_crouch = true
	await frames(60)
	near("başı su altında kalacaksa çömelmez", p.body_height, 1.85, 0.01)
	fresh()
	water(0.5)
	p = spawn(1.85)
	p.wants_crouch = true
	await frames(60)
	near("sığ suda çömelir", p.body_height, 1.85 * 0.6, 0.01)

func test_leaving_water() -> void:
	for h: float in [1.0, 1.85]:
		fresh()
		water(1.8, Vector3(6, 4, 14))
		for i in 12:
			box(Vector3(0, 0.1 * (i + 1), -3.0 - 0.3 * i - 5.0), Vector3(4, 0.2 * (i + 1), 10))
		var p := spawn(h, Vector3(0, 0, 3))
		await frames(120)
		p.move_input = Vector2(0, -1)
		for i in 420:
			await frames(1)
			if p.position.y > 2.35:
				break
		check("%.2f m merdivenden sudan çıkar %s" % [h, p.position], p.position.y > 2.3 and not p.is_swimming())

func test_wind_by_height() -> void:
	var speed := {}
	for h: float in [1.0, 1.6, 1.9, 2.2, 2.7]:
		fresh()
		wind()
		var p := spawn(h, Vector3(0, 0, 8))
		await frames(60)
		speed[h] = -p.velocity.z
		near("%.2f m itişi okunabilir" % h, p.outside_push.length(), speed[h], 0.05)
	near("1,60 m tam savrulur", speed[1.6], CastleTuning.WIND_PUSH, 0.05)
	near("daha kısa da aynı", speed[1.0], CastleTuning.WIND_PUSH, 0.05)
	near("1,90 m yarı savrulur", speed[1.9], CastleTuning.WIND_PUSH * 0.5, 0.05)
	near("2,20 m kıpırdamaz", speed[2.2], 0.0, 0.01)
	near("2,70 m kıpırdamaz", speed[2.7], 0.0, 0.01)

func test_wind_stops() -> void:
	fresh()
	var gust := wind()
	var p := spawn(1.6, Vector3(0, 0, 8))
	await frames(30)
	check("eser", flat_speed(p) > 3.0)
	gust.active = false
	await frames(30)
	near("dinince durur", flat_speed(p), 0.0, 0.01)
	p.teleport(Vector3(0, 0, 25))
	gust.active = true
	await frames(30)
	near("alanın dışında esmez", flat_speed(p), 0.0, 0.01)

func test_wind_shelter() -> void:
	fresh()
	wind()
	var tall := spawn(2.35, Vector3(0, 0, 4), 2)
	var row: Array[PlayerBody] = [tall]
	for i in 2:
		row.append(spawn(1.35, Vector3(0, 0, 3.3 - 0.6 * i), 3 + i))
	var aside := spawn(1.35, Vector3(1.5, 0, 3.3), 5)
	await frames(60)
	near("uzunun arkasındaki korunur", flat_speed(row[1]), 0.0, 0.01)
	near("sıradaki ikinci de korunur", flat_speed(row[2]), 0.0, 0.01)
	check("yanındaki savrulur", flat_speed(aside) > 3.0 or aside.position.z < 0.0)
	EventBus.height_changed.emit(2, 2.0)
	await frames(20)
	check("koruyan kısalınca arkasındaki savrulur", flat_speed(row[2]) > 1.0)
	fresh()
	wind()
	box(Vector3(0, 1.5, 5), Vector3(0.6, 3, 0.6))
	var behind := spawn(1.35, Vector3(0, 0, 4))
	await frames(60)
	near("sütunun arkasındaki korunur", flat_speed(behind), 0.0, 0.01)

func test_wind_on_replica() -> void:
	fresh()
	wind()
	var p := spawn(1.6, Vector3(0, 0, 8), 7)
	p.set_multiplayer_authority(7)
	await frames(30)
	near("host uzaktaki oyuncunun itişini bilir", p.outside_push.length(), CastleTuning.WIND_PUSH, 0.01)
	near("kopyayı yerinden oynatmaz", p.position.z, 8.0, 0.001)

func test_held() -> void:
	fresh()
	var gust := wind()
	gust.active = false
	var p := spawn(1.6, Vector3(0, 0, 8))
	var other := spawn(1.6, Vector3(3, 0, 8), 2)
	for each: PlayerBody in [p, other]:
		each.move_input = Vector2(0, -1)
		each.wants_run = true
	await frames(60)
	EventBus.player_grabbed.emit(1, 4)
	await frames(1)
	var at := p.position
	gust.active = true
	p.wants_jump = true
	p.wants_crouch = true
	await frames(60)
	near("tutulan kıpırdayamaz", p.position.distance_to(at), 0.0, 0.01)
	near("tutulanın duruşu değişmez", p.body_height, 1.6, 0.01)
	check("başkası yürümeye devam eder", other.position.z < at.z - 3.0)
	EventBus.height_changed.emit(1, 2.0)
	await frames(60)
	near("tutulan yine boy alabilir", p.body_height, 2.0, 0.01)
	EventBus.player_released.emit(1)
	p.wants_jump = false
	p.wants_crouch = false
	gust.active = false
	await frames(60)
	check("bırakılınca yürür", p.position.z < at.z - 2.0)

func test_held_in_air_falls() -> void:
	fresh()
	var p := spawn(1.85, Vector3(0, 2, 0))
	EventBus.player_grabbed.emit(1, 4)
	await frames(90)
	near("havada tutulan yere iner", p.position.y, 0.0, 0.02)
