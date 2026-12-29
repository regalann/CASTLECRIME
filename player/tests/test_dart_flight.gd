extends BodyTestCase
## Üsteki dart oku: atışın hızı, elin titremesi ve okun yolu.

const LINE := 2.4    # m, atış çizgisinin tahtaya uzaklığı
const BULL := 1.73   # m, tahtanın ortasının yerden yüksekliği
const HEIGHTS := [0.5, 1.0, 1.35, 1.85, 2.7, 4.8, 7.25]

func space() -> World3D:
	return get_viewport().world_3d

func eye(height: float) -> Vector3:
	return Vector3(0, height * 0.93, 0)

## Tahtanın ortasına giden bakış: ok düştüğü için biraz yukarı nişan alınır. Yetişmezse sıfır.
func aim_for_bull(height: float) -> Vector3:
	var to := Vector3(0, BULL, -LINE) - eye(height)
	for i in 400:
		var look := to.normalized().rotated(Vector3.RIGHT, i * 0.0025)
		if look.z > -0.05:
			break
		var speed := DartFlight.speed(height)
		var at := DartFlight.position_at(eye(height), look * speed, LINE / (-look.z * speed))
		if at.y >= BULL:
			return look
	return Vector3.ZERO

func test_tall_throws_harder() -> void:
	for i in range(1, HEIGHTS.size()):
		check("%.2f m, %.2f m'den hızlı atar" % [HEIGHTS[i], HEIGHTS[i - 1]],
				DartFlight.speed(HEIGHTS[i]) > DartFlight.speed(HEIGHTS[i - 1]))
	var drop := func(h: float) -> float: return BULL - DartFlight.position_at(Vector3(0, BULL, 0),
			Vector3.FORWARD * DartFlight.speed(h), LINE / DartFlight.speed(h)).y
	check("cücenin oku yolda çok düşer %.2f" % drop.call(0.5), drop.call(0.5) > 0.35)
	check("normal boyun oku az düşer %.2f" % drop.call(1.85), drop.call(1.85) > 0.05 and drop.call(1.85) < 0.2)
	check("devin oku dümdüz gider %.2f" % drop.call(7.25), drop.call(7.25) < 0.05)

func test_everyone_can_hit_the_bull() -> void:
	fresh()
	box(Vector3(0, 5, -LINE - 0.5), Vector3(20, 10, 1))
	await frames(2)
	for h: float in HEIGHTS:
		var look := aim_for_bull(h)
		check("%.2f m tahtanın ortasına yetişir" % h, look != Vector3.ZERO)
		var flight := DartFlight.trace(space(), eye(h), look * DartFlight.speed(h))
		check("%.2f m ortaya saplar %s" % [h, flight.hit], flight.hit.distance_to(Vector3(0, BULL, -LINE)) < 0.05)
		equal("%.2f m duvarın yüzü" % h, flight.normal.snapped(Vector3.ONE * 0.001), Vector3(0, 0, 1))

func test_hand_shakes_more_when_tall() -> void:
	var widest: Array[float] = []
	for h: float in HEIGHTS:
		var most := 0.0
		var jump := 0.0
		var mean := Vector2.ZERO
		var last := DartFlight.sway(h, 0.0)
		for i in 60 * 60:
			var now := DartFlight.sway(h, i / 60.0)
			most = maxf(most, maxf(absf(now.x), absf(now.y)))
			jump = maxf(jump, now.distance_to(last))
			mean += now / 3600.0
			last = now
		widest.append(most)
		check("%.2f m'nin eli sıçramadan salınır" % h, jump < most * 0.12)
		check("%.2f m'nin eli bir yana kaymaz" % h, mean.length() < most * 0.1)
	for i in range(1, HEIGHTS.size()):
		check("%.2f m'nin eli %.2f m'den ağır" % [HEIGHTS[i], HEIGHTS[i - 1]], widest[i] > widest[i - 1])
	check("cüce çizgiden 3 cm'den az şaşar %.3f" % (widest[0] * LINE), widest[0] * LINE < 0.03)
	check("dev çizgiden tahtayı ıskalayabilir %.3f" % (widest[-1] * LINE), widest[-1] * LINE > 0.17)
	# Boy alırken elin yeri birden değişmez.
	var moved := DartFlight.sway(1.85, 100.0).distance_to(DartFlight.sway(1.86, 100.0))
	check("boy değişirken el sıçramaz", moved < 0.001)

func test_velocity_is_the_look_with_the_sway() -> void:
	for look: Vector3 in [Vector3.FORWARD, Vector3(1, -2, 0.5), Vector3(3, 1, -4), Vector3.UP, Vector3.DOWN]:
		for time: float in [0.0, 0.7, 3.1]:
			var sway := DartFlight.sway(7.25, time)
			var v := DartFlight.velocity(look, 7.25, time)
			near("hız boydan gelir", v.length(), DartFlight.speed(7.25), 0.001)
			near("sapma titreme kadardır %s" % look, v.angle_to(look), sway.length(), 0.002)
	var right := DartFlight.velocity(Vector3.FORWARD, 7.25, 0.7)
	var sway := DartFlight.sway(7.25, 0.7)
	check("artı x sağa, artı y yukarı sapar", signf(right.x) == signf(sway.x) and signf(right.y) == signf(sway.y))

func test_path_is_the_same_everywhere() -> void:
	fresh()
	box(Vector3(0, 5, -LINE - 0.5), Vector3(20, 10, 1))
	await frames(2)
	var from := Vector3(0.3, 1.7, 0)
	var v := Vector3(0.4, 1.5, -11.0)
	var flight := DartFlight.trace(space(), from, v)
	equal("ikinci hesap aynı", DartFlight.trace(space(), from, v), flight)
	check("yol elden başlar, saplandığı yerde biter", flight.points[0] == from and flight.points[-1] == flight.hit)
	check("süre ve formül saplandığı yeri verir",
			DartFlight.position_at(from, v, flight.time).distance_to(flight.hit) < 0.005)
	near("süre", flight.time, LINE / 11.0, 0.001)
	var tip := DartFlight.velocity_at(v, flight.time)
	check("okun burnu yolda aşağı döner", tip.y < v.y and is_equal_approx(tip.z, v.z))

func test_what_stops_the_dart() -> void:
	fresh()
	box(Vector3(0, 5, -4.5), Vector3(20, 10, 1))
	var thrower := spawn(1.85)
	await frames(5)
	var from := Vector3(0, 1.7, 0)
	var v := Vector3(0, 0, -15.0)
	var mine: Array[RID] = [thrower.get_rid()]
	var flight := DartFlight.trace(space(), from, v, mine)
	near("kendi gövdesine takılmaz", flight.hit.z, -4.0, 0.01)
	check("çarptığı şey bildirilir", flight.collider is StaticBody3D)
	var friend := spawn(1.85, Vector3(0, 0, -2), 2)
	await frames(5)
	flight = DartFlight.trace(space(), from, v, mine)
	check("önünden geçen arkadaşına çarpar", flight.collider == friend and flight.hit.z > -2.0)
	friend.free()
	thrower.free()
	# Çok hızlı ok ince tahtayı atlamaz.
	box(Vector3(0, 1.7, -3), Vector3(1, 1, 0.01))
	await frames(2)
	flight = DartFlight.trace(space(), from, Vector3(0, 0, -60))
	near("ince tahta", flight.hit.z, -2.995, 0.001)

func test_dart_thrown_into_the_void() -> void:
	fresh()
	await frames(2)
	var flight := DartFlight.trace(space(), Vector3(0, 3, 500), Vector3(0, 0, 20))
	check("hiçbir şeye değmez", flight.collider == null and flight.normal == Vector3.ZERO)
	check("yol sınırlıdır", flight.time == BodyTuning.DART_MAX_TIME and flight.points[-1] == flight.hit)
	flight = DartFlight.trace(space(), Vector3(0, 1, 0), Vector3.ZERO)
	near("elden bırakılan yere düşer", flight.hit.y, 0.0, 0.001)
