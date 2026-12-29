extends BodyTestCase
## Çalıştırma: tests/run.sh test_shared_spot
## Oyuncu arkadaşının durduğu yere konabilir: dolaptan girdiği yere çıkar, zindana atılır, oyuna geri döner.

const SLOW := 0.03     # m, bir adımda bundan çok kayan gövde ekranda sıçrar, host da onu geri çeker

## Gövdeleri izler; bir adımdaki en büyük yer değişimini döndürür.
func biggest_step(bodies: Array, steps: int) -> float:
	var biggest := 0.0
	var last: Array = bodies.map(func(b: PlayerBody) -> Vector3: return b.position)
	for i in steps:
		await get_tree().physics_frame
		for k in bodies.size():
			biggest = maxf(biggest, bodies[k].position.distance_to(last[k]))
			last[k] = bodies[k].position
	return biggest

## Yatayda gövdelerin arasındaki en küçük boşluk; iç içe olanlarda eksidir.
func least_gap(bodies: Array) -> float:
	var least := INF
	for a: PlayerBody in bodies:
		for b: PlayerBody in bodies:
			if a != b:
				var gap := a.position - b.position
				least = minf(least, Vector2(gap.x, gap.z).length() - a._shape.radius - b._shape.radius)
	return least

func test_two_glide_apart() -> void:
	for heights: Array in [[1.85, 1.85], [0.5, 0.5], [2.7, 0.5], [7.25, 1.85]]:
		for gap: float in [0.0, 0.1, 0.3]:
			fresh()
			var friend := spawn(heights[1], Vector3.ZERO, 2)
			var p := spawn(heights[0], Vector3(10, 0, 0))
			await frames(10)
			p.teleport(Vector3(gap, 0, 0))
			var what := "%s boylar, %.1f m" % [heights, gap]
			var step := await biggest_step([p, friend], 180)
			verify("sıçramaz: %s" % what, step < SLOW, step)
			verify("ayrılır: %s" % what, least_gap([p, friend]) > -0.01, least_gap([p, friend]))
			verify("yakında kalır: %s" % what, p.position.length() < 1.0 and friend.position.length() < 1.0, [p.position, friend.position])
			verify("ayrılınca yine çarpışırlar: %s" % what, p.get_collision_exceptions().is_empty() and friend.get_collision_exceptions().is_empty())

## Ağda her makine yalnızca kendi gövdesini yürütür; öteki, donmuş bir kopyadır.
func test_each_machine_moves_only_its_own() -> void:
	for mine_is_placed: bool in [true, false]:
		fresh()
		var me := spawn(1.85)
		var copy := spawn(1.85, Vector3(10, 0, 0), 7)
		copy.set_multiplayer_authority(7)
		await frames(10)
		if mine_is_placed:
			me.teleport(copy.position)
		else:
			copy.teleport(me.position)
		var placed_at := copy.position
		var step := await biggest_step([me], 240)
		verify("sıçramaz, konan benim %s" % mine_is_placed, step < SLOW, step)
		verify("kopyadan ayrılır, konan benim %s" % mine_is_placed, least_gap([me, copy]) > -0.01, least_gap([me, copy]))
		verify("kopyaya dokunmaz", copy.position == placed_at, copy.position)

## Host kopyanın ne kadar itildiğini bilir; hız denetiminde bunu paya ekler.
func test_host_knows_the_push() -> void:
	fresh()
	var friend := spawn(1.85)
	var copy := spawn(1.85, Vector3(10, 0, 0), 7)
	copy.set_multiplayer_authority(7)
	await frames(5)
	copy.teleport(friend.position)
	await frames(3)
	verify("itişi okunur", copy.outside_push.length() > 0.1, copy.outside_push)
	verify("ters yöne", copy.outside_push.dot(friend.outside_push) < 0.0, [copy.outside_push, friend.outside_push])

func test_whole_crew_in_one_spot() -> void:
	fresh()
	var crew: Array = []
	for id in range(1, 6):
		crew.append(spawn(1.85, Vector3(10 * id, 0, 0), id))
	await frames(5)
	for p: PlayerBody in crew:
		p.teleport(Vector3.ZERO)
	var step := await biggest_step(crew, 360)
	verify("beşi de sıçramaz", step < SLOW * 1.5, step)
	verify("beşi de ayrılır", least_gap(crew) > -0.02, least_gap(crew))
	verify("hepsi yine çarpışır", crew.all(func(p: PlayerBody) -> bool: return p.get_collision_exceptions().is_empty()))

## Oyuna giren, doğma noktasında duran birinin içine düşebilir.
func test_joining_onto_a_friend() -> void:
	fresh()
	var me := spawn(1.85)
	await frames(10)
	var newcomer := spawn(1.85, Vector3.ZERO, 7)
	newcomer.set_multiplayer_authority(7)
	var step := await biggest_step([me], 180)
	verify("duran sıçramaz", step < SLOW, step)
	newcomer.free()
	await frames(5)
	verify("giden iz bırakmaz", me.get_collision_exceptions().is_empty() and me._passing.is_empty())

func test_leaving_while_inside_each_other() -> void:
	fresh()
	var me := spawn(1.85)
	var friend := spawn(1.85, Vector3(10, 0, 0), 2)
	await frames(5)
	friend.teleport(Vector3.ZERO)
	await frames(2)
	friend.free()
	await frames(30)
	verify("yarım kalan ayrılık temizlenir", me._passing.is_empty() and me.outside_push == Vector3.ZERO, me.outside_push)

## Yürüyen beklemez, arkadaşının içinden çıkıp gider; sonra ona yine çarpar.
func test_walking_out_and_back() -> void:
	fresh()
	var friend := spawn(1.85, Vector3.ZERO, 2)
	var p := spawn(1.85, Vector3(10, 0, 0))
	await frames(5)
	p.teleport(Vector3.ZERO)
	p.move_input = Vector2(0, -1)
	var step := await biggest_step([p, friend], 60)
	verify("koşu hızını aşmaz", step < Tuning.SPEED_RUN / 60.0, step)
	verify("çıkar", p.position.z < -2.0, p.position)
	friend.teleport(Vector3(p.position.x, 0, 0))
	p.rotation.y = PI
	await frames(180)
	verify("geri gelince çarpar", p.position.z < -0.55, p.position)

## Motor, ışınlanan gövdeyi bir adım daha eski yerinde görür. Boşalan yere aynı anda konan, orada kimse yokken itilmesin.
func test_trading_places() -> void:
	fresh()
	var a := spawn(1.85, Vector3.ZERO, 1)
	var b := spawn(1.85, Vector3(5, 0, 0), 2)
	await frames(10)
	for between_steps: bool in [false, true]:
		if between_steps:
			await get_tree().process_frame
		var here := a.position
		var there := b.position
		a.teleport(there + Vector3(0, 0, 5))
		b.teleport(here)
		await frames(60)
		verify("konduğu yerde kalır, adım arasında %s" % between_steps, b.position.distance_to(here) < 0.01, b.position - here)
		verify("iz kalmaz", a._passing.is_empty() and b._passing.is_empty())

## İç içeyken biri başka yere konunca ötekinin çarpışması erken açılmasın.
func test_taken_away_from_inside() -> void:
	fresh()
	var a := spawn(1.85, Vector3.ZERO, 1)
	var b := spawn(1.85, Vector3(5, 0, 0), 2)
	await frames(10)
	b.teleport(Vector3.ZERO)
	await frames(4)
	await get_tree().process_frame   # ağın haberi fizik adımlarının arasında gelir
	b.teleport(Vector3(10, 0, 0))
	var step := await biggest_step([a, b], 60)
	verify("kalan sıçramaz", step < SLOW, step)
	verify("iz kalmaz", a._passing.is_empty() and b._passing.is_empty())

## Duvar dibinde biri kaçamazsa öteki çekilir.
func test_against_a_wall() -> void:
	for side: float in [-1.0, 1.0]:
		fresh()
		box(Vector3(side * 0.82, 2, 0), Vector3(1, 4, 6))
		var friend := spawn(1.85, Vector3.ZERO, 2)
		var p := spawn(1.85, Vector3(0, 0, 10))
		await frames(5)
		p.teleport(Vector3.ZERO)
		var step := await biggest_step([p, friend], 180)
		verify("duvar dibinde sıçramaz", step < SLOW, step)
		verify("duvar dibinde ayrılır", least_gap([p, friend]) > -0.01, least_gap([p, friend]))
		verify("duvara girmez", maxf(p.position.x * side, friend.position.x * side) < 0.04, [p.position, friend.position])

## Başka katta ya da arkadaşının başının üstünde olan iç içe sayılmaz.
func test_above_is_not_inside() -> void:
	fresh()
	box(Vector3(0, 3.9, 0), Vector3(6, 0.2, 6))
	var below := spawn(1.85, Vector3.ZERO, 2)
	var p := spawn(1.85, Vector3(10, 0, 0))
	await frames(5)
	p.teleport(Vector3(0, 4.0, 0))
	verify("üst kattaki", p.get_collision_exceptions().is_empty())
	p.teleport(Vector3(0, 1.87, 0))
	await frames(30)
	verify("başının üstünde durur", p.position.y > 1.8 and below.position.length() < 0.02, [p.position, below.position])
	EventBus.player_shoved.emit(1, 2, Vector3(0.2, 0.0, 0.0))
	await frames(10)
	verify("başının üstünde itilen içine düşmez", p.position.y > 1.8, p.position)

## Saklananın gövdesi çarpışmaz; yanından geçen ondan kaçmaz.
func test_hidden_friend_does_not_push() -> void:
	fresh()
	var hidden := spawn(1.85, Vector3.ZERO, 2)
	hidden.movement_enabled = false
	hidden.collision_layer = 0
	hidden.set_physics_process(false)
	var p := spawn(1.85, Vector3(10, 0, 0))
	await frames(5)
	p.teleport(Vector3(0.1, 0, 0))
	await frames(60)
	verify("yerinde kalır", p.position.distance_to(Vector3(0.1, 0, 0)) < 0.02, p.position)

## Dolaptan çıkan önce konur, çarpışması sonra açılır; haber başka karede gelse de arkadaşı sıçramaz.
func test_placed_before_it_is_let_out() -> void:
	fresh()
	var friend := spawn(1.85)
	var p := spawn(1.85, Vector3(10, 0, 0), 2)
	p.movement_enabled = false
	p.collision_layer = 0
	p.set_physics_process(false)
	await frames(5)
	p.teleport(Vector3.ZERO)
	var step := await biggest_step([friend], 4)
	p.movement_enabled = true
	p.collision_layer = BodyTuning.LAYER_PLAYER
	p.set_physics_process(true)
	step = maxf(step, await biggest_step([p, friend], 180))
	verify("ikisi de sıçramaz", step < SLOW, step)
	verify("ayrılırlar", least_gap([p, friend]) > -0.01, least_gap([p, friend]))

## Kapağı çarpan, savurduğunun içinde başlar: yerinden oynamaz, savrulan onu sürüklemez.
func test_shoving_from_inside() -> void:
	fresh()
	var friend := spawn(1.85, Vector3.ZERO, 2)
	var p := spawn(1.85, Vector3(10, 0, 0))
	await frames(5)
	p.teleport(Vector3.ZERO)
	EventBus.player_shoved.emit(2, 1, Vector3(4.0, 1.6, 0.0))
	await frames(90)
	verify("savrulan uçar", friend.position.x > 1.0, friend.position)
	verify("savuran yerinde kalır", p.position.length() < 0.02, p.position)
	verify("sonra yine çarpışırlar", p.get_collision_exceptions().is_empty())
