extends BodyTestCase
## Arkadaşının ittiği ve sersemlettiği gövde.

const ZONE := preload("res://player/zones/wind_zone.gd")

func _shove(p: PlayerBody, push: Vector3) -> void:
	EventBus.player_shoved.emit(p.peer_id, 2, push)

## Yere basana kadar havada yavaşlamaz, sonra kendi freniyle durur.
func test_flies_until_it_lands() -> void:
	for height: float in [0.5, 1.85, 5.8]:
		fresh()
		var p := spawn(height)
		await frames(10)
		_shove(p, Vector3(6.0, 2.6, 0.0))
		await frames(1)
		var top := 0.0
		var slowest := INF
		var flight := 0
		while flight < 120:
			await frames(1)
			flight += 1
			top = maxf(top, p.position.y)
			if p.is_on_floor():
				break
			slowest = minf(slowest, flat_speed(p))
		verify("%.2f m: havada hızı düşmez" % height, slowest > 5.9, slowest)
		verify("%.2f m: zıplamaktan yükseğe çıkmaz" % height, top > 0.25 and top < 0.40, top)
		verify("%.2f m: uçar" % height, p.position.x > 2.5, p.position.x)
		await frames(180)
		verify("%.2f m: durur" % height, flat_speed(p) < 0.01, flat_speed(p))

func test_shove_adds_to_running_but_not_without_end() -> void:
	fresh()
	var p := spawn(1.85)
	p.move_input = Vector2(0, -1)
	p.wants_run = true
	await frames(60)
	_shove(p, Vector3(0, 1.6, -4.0))
	await frames(2)
	verify("koşana eklenir", flat_speed(p) > Tuning.SPEED_RUN + 3.5, flat_speed(p))
	for i in 5:
		_shove(p, Vector3(0, 1.6, -9.0))
	await frames(2)
	verify("sınırı aşmaz", flat_speed(p) <= BodyTuning.SHOVE_TOP + 0.01, flat_speed(p))

func test_who_cannot_be_shoved() -> void:
	fresh()
	var p := spawn(1.85)
	await frames(10)
	EventBus.player_shoved.emit(7, 1, Vector3(6, 2, 0))
	p.movement_enabled = false
	_shove(p, Vector3(6, 2, 0))
	p.movement_enabled = true
	EventBus.player_grabbed.emit(1, 0)
	_shove(p, Vector3(6, 2, 0))
	await frames(30)
	verify("başkası, saklanan ve tutulan savrulmaz", p.position.length() < 0.02, p.position)
	EventBus.player_released.emit(1)

func test_stunned_stands_still() -> void:
	fresh()
	var p := spawn(1.85)
	p.move_input = Vector2(0, -1)
	p.wants_jump = true
	await frames(5)
	EventBus.player_stunned.emit(1, 2, 2.0)
	verify("sersem", p.is_stunned())
	await frames(60)
	var at := p.position
	await frames(50)
	verify("yürümez, zıplamaz", p.position.distance_to(at) < 0.01, p.position - at)
	_shove(p, Vector3(3.0, 1.0, 0.0))
	await frames(5)
	verify("itilince yine savrulur", p.velocity.x > 2.9, p.velocity)
	EventBus.player_stunned.emit(1, 2, 0.1)
	await frames(2)
	verify("kısa sersemlik uzun olanı kısaltmaz", p.is_stunned())
	p.wants_jump = false
	await frames(120)
	verify("ayılınca yürür", not p.is_stunned() and flat_speed(p) > Tuning.SPEED_WALK * 0.9, flat_speed(p))

## İstemcide eşyalar donuktur; yerdeki eşya savrulanı durdurmasın, üstüne inince de fırlatmasın.
func test_flies_over_loot() -> void:
	for frozen: bool in [true, false]:
		for x: float in [0.6, 1.2, 1.9]:
			fresh()
			loot(1.0, Vector3(x, 0.15, 0)).freeze = frozen
			var p := spawn(1.85)
			await frames(10)
			_shove(p, Vector3(4.0, 1.6, 0.0))
			var top := 0.0
			for i in 90:
				await frames(1)
				top = maxf(top, p.position.y)
			verify("%.1f m ötedeki eşya, donuk %s" % [x, frozen], p.position.x > 1.0 and top < 0.35, [p.position, top])
			p.teleport(Vector3(0, 0, 5))
			await frames(3)
			verify("sonra eşyaya yine çarpar", p.collision_mask & BodyTuning.LAYER_ITEM)

## Sersemleyen yürüyemez ama rüzgâr onu yine sürükler.
func test_wind_still_carries_the_stunned() -> void:
	fresh()
	var wind: WindZone = ZONE.new()
	wind.size = Vector3(40, 6, 40)
	world.add_child(wind)
	wind.active = true
	var p := spawn(0.6)
	await frames(10)
	EventBus.player_stunned.emit(1, 0, 3.0)
	var at := p.position
	await frames(60)
	verify("sürüklenir", p.position.distance_to(at) > 1.0, p.position - at)
