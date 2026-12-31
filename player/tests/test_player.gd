extends BodyTestCase
## Çalıştırma: tests/run.sh test_player
## Gerçek fizik motorunda kısa sahneler kurar.

func test_speed_and_steps() -> void:
	var per_second := {}
	for h: float in [1.0, 1.85, 2.7]:
		fresh()
		var p := spawn(h, Vector3(0, 0, 30))
		p.move_input = Vector2(0, -1)
		await frames(120)
		verify("yürüme hızı %.2f" % h, absf(flat_speed(p) - 3.2 * HeightRules.speed_mult(h)) < 0.05, flat_speed(p))
		noises.clear()
		await frames(600)
		per_second[h] = step_sum() / 10.0
		verify("yerde kalır %.2f" % h, p.is_on_floor() and absf(p.position.y) < 0.02, p.position.y)
	verify("normal yürüyüş saniyede ~2 adım", absf(per_second[1.85] - 0.8) < 0.09, per_second)
	verify("kısa daha sessiz, uzun daha gürültülü", per_second[1.0] < per_second[1.85] and per_second[1.85] < per_second[2.7], per_second)
	fresh()
	var r := spawn(1.85, Vector3(0, 0, 30))
	r.move_input = Vector2(0, -1)
	r.wants_run = true
	await frames(60)
	verify("koşma hızı", absf(flat_speed(r) - 5.2) < 0.05, flat_speed(r))
	noises.clear()
	await frames(300)
	verify("koşarken saniyede ~3 adım", absi(noises.size() - 15) <= 1, noises.size())
	r.carried_mass = 20.0
	await frames(60)
	verify("ağır eşya yavaşlatır", absf(flat_speed(r) - 5.2 * 0.6) < 0.05, flat_speed(r))
	r.move_input = Vector2.ZERO
	await frames(60)
	noises.clear()
	await frames(60)
	verify("duran ses çıkarmaz", noises.is_empty() and flat_speed(r) < 0.01)

## Cepteki ganimet yürüyenin ve koşanın adımına biner; çömelen torbasını tutar. Cüce dolu cebiyle de devden sessizdir.
func test_pockets_jingle() -> void:
	fresh()
	var p := spawn(1.85)
	await frames(10)
	var bare := {}
	for gait: MovementRules.Gait in MovementRules.Gait.values():
		bare[gait] = p.step_loudness(gait)
	for load: int in [1, InteractTuning.POCKETS]:
		p.pocket_load = load
		for gait: MovementRules.Gait in [MovementRules.Gait.WALK, MovementRules.Gait.RUN]:
			near("cebinde %d eşyayla" % load, p.step_loudness(gait), bare[gait] * (1.0 + Tuning.JINGLE_PER_ITEM * load))
		for gait: MovementRules.Gait in [MovementRules.Gait.CROUCH, MovementRules.Gait.SNEAK, MovementRules.Gait.SWIM]:
			near("çömelen, sessiz yürüyen ve yüzen şıngırdamaz", p.step_loudness(gait), bare[gait])
	noises.clear()
	p.move_input = Vector2(0, -1)
	await frames(90)
	check("yürürken duyulur", noises.size() >= 2 and is_equal_approx(noises[-1].loudness, p.step_loudness(MovementRules.Gait.WALK)))
	var dwarf := spawn(Tuning.HEIGHT_MIN, Vector3(5, 0, 0), 2)
	dwarf.pocket_load = InteractTuning.POCKETS
	check("cepleri dolu cüce boş devden sessiz", dwarf.step_loudness(MovementRules.Gait.WALK) < MovementRules.step_loudness(MovementRules.Gait.WALK, Tuning.HEIGHT_TALL))

func test_clumsiness() -> void:
	var speed := {}
	for h: float in [1.0, 1.85, 2.7]:
		fresh()
		var p := spawn(h)
		await frames(5)
		p.move_input = Vector2(0, -1)
		await frames(6)
		speed[h] = flat_speed(p) / MovementRules.top_speed(MovementRules.Gait.WALK, h)
	verify("uzun geç hızlanır", speed[1.0] > speed[1.85] and speed[1.85] > speed[2.7], speed)
	var peak := {}
	for h: float in [1.0, 1.85, 2.7]:
		fresh()
		var p := spawn(h)
		await frames(5)
		p.wants_jump = true
		await frames(2)
		p.wants_jump = false
		peak[h] = 0.0
		for i in 60:
			await get_tree().physics_frame
			peak[h] = maxf(peak[h], p.position.y)
		verify("zıplama yüksekliği ve tek iniş sesi %.2f" % h, absf(peak[h] - MovementRules.jump_height(h)) < 0.06 and noises.size() == 1 and p.is_on_floor(), [peak[h], noises])
	fresh()
	var c := spawn(1.85)
	c.wants_crouch = true
	await frames(30)
	c.wants_jump = true
	await frames(10)
	verify("çömelen zıplayamaz", c.position.y < 0.02, c.position)

func test_resize() -> void:
	fresh()
	var p := spawn(1.85)
	await frames(5)
	EventBus.height_changed.emit(2, 2.7)
	verify("players grubunda bulunur", p.is_in_group(&"players"))
	verify("başkasının boyu beni değiştirmez", p.height == 1.85)
	EventBus.height_changed.emit(1, 2.7)
	await frames(10)
	verify("büyüme akıcı", p.body_height > 1.86 and p.body_height < 2.2, p.body_height)
	await frames(90)
	verify("tam boya ulaşır", absf(p.body_height - 2.7) < 0.01 and absf(p.reach() - 3.05) < 0.02, p.body_height)
	verify("büyürken yerde kalır", absf(p.position.y) < 0.02, p.position.y)
	p.wants_crouch = true
	await frames(60)
	verify("çömelme", absf(p.body_height - 2.7 * 0.6) < 0.01, p.body_height)
	EventBus.height_changed.emit(1, 1.0)
	p.wants_crouch = false
	await frames(150)
	verify("kısalma", absf(p.body_height - 1.0) < 0.01, p.body_height)

## Şatodan üsse, üsten şatoya geçerken perde kapalıdır.
func test_waiting_behind_the_curtain() -> void:
	fresh()
	var p := spawn(4.0, Vector3(0, 6, 0))
	p.waiting = true
	EventBus.player_stunned.emit(1, 0, 60.0)
	EventBus.height_changed.emit(1, Tuning.HEIGHT_BASE)
	await frames(3)
	verify("yeri yokken düşmez", p.position.is_equal_approx(Vector3(0, 6, 0)), p.position)
	verify("dev bir anda normal boyuna döner", is_equal_approx(p.body_height, Tuning.HEIGHT_BASE), p.body_height)
	verify("ayılır", not p.is_stunned())
	p.waiting = false
	await frames(120)
	verify("perde açılınca yere iner", p.position.y < 0.05, p.position.y)

func test_friend_on_head() -> void:
	fresh()
	var below := spawn(1.85)
	var above := spawn(1.85, Vector3(0, 1.9, 0), 2)
	await frames(20)
	EventBus.height_changed.emit(1, 2.7)
	await frames(150)
	verify("tepesinde arkadaş varken de uzar", absf(below.body_height - 2.7) < 0.01 and absf(below.position.y) < 0.02, [below.body_height, below.position])
	verify("tepedeki arkadaş yukarı taşınır", above.position.y > 2.65, above.position)

func test_low_ceiling() -> void:
	fresh()
	box(Vector3(0, 1.4 + 0.5, 0), Vector3(4, 1, 4))
	var p := spawn(1.2, Vector3(0, 0, 0))
	await frames(5)
	EventBus.height_changed.emit(1, 2.4)
	await frames(120)
	verify("alçak tavanda sığdığı kadar uzar", p.body_height > 1.3 and p.body_height <= 1.4, p.body_height)
	verify("tavana veya yere gömülmez", absf(p.position.y) < 0.02, p.position)
	p.move_input = Vector2(0, -1)
	p.wants_run = true
	await frames(60)
	verify("eğilen koşamaz", p.gait == MovementRules.Gait.CROUCH and flat_speed(p) < 1.6, flat_speed(p))
	await frames(240)
	verify("tavan bitince doğrulur", absf(p.body_height - 2.4) < 0.01 and p.position.z < -2.0, [p.body_height, p.position])

func test_narrow_gap() -> void:
	fresh()
	box(Vector3(-1.25, 2, 0), Vector3(2, 4, 4))
	box(Vector3(1.25, 2, 0), Vector3(2, 4, 4))
	var small := spawn(1.0, Vector3(0, 0, 3))
	small.move_input = Vector2(0, -1)
	await frames(180)
	verify("kısa, 50 cm aralıktan geçer", small.position.z < -2.0, small.position)
	small.teleport(Vector3.ZERO)
	small.move_input = Vector2.ZERO
	EventBus.height_changed.emit(1, 2.7)
	await frames(150)
	verify("aralıkta uzayan duvara gömülmez", absf(small.position.x) < 0.05 and small._shape.radius <= 0.25, [small.position, small._shape.radius])
	small.move_input = Vector2(0, -1)
	await frames(180)
	verify("aralıkta uzayan yine çıkabilir", small.position.z < -2.0, small.position)
	small.free()
	var big := spawn(2.7, Vector3(0, 0, 3))
	big.move_input = Vector2(0, -1)
	await frames(240)
	verify("uzun aynı aralığa sığmaz", big.position.z > 2.0, big.position)
	fresh()
	box(Vector3(-1.25, 2, 0), Vector3(2, 4, 4))
	var by_wall := spawn(1.0, Vector3(0, 0, 0))
	EventBus.height_changed.emit(1, 2.7)
	await frames(150)
	verify("tek duvar genişlemeyi durdurmaz", absf(by_wall._shape.radius - 0.38) < 0.01 and by_wall.position.x > 0.1, [by_wall.position, by_wall._shape.radius])

func test_stairs_and_ramp() -> void:
	for h: float in [1.0, 1.85, 2.7]:
		for run: bool in [false, true]:
			fresh()
			for i in 10:
				box(Vector3(0, 0.1 * (i + 1), -2.0 - 0.3 * i - 5.0), Vector3(3, 0.2 * (i + 1), 10))
			var p := spawn(h, Vector3(0, 0, 4))
			p.move_input = Vector2(0, -1)
			p.wants_run = run
			var worst := 0.0
			for i in 300:
				await get_tree().physics_frame
				if p.position.z < -5.5:
					break
				worst = maxf(worst, p.position.y)
			verify("20 cm basamakları çıkar %.2f koşma=%s" % [h, run], absf(p.position.y - 2.0) < 0.05, p.position)
			p.rotation.y = PI
			noises.clear()
			await frames(420 if h > 2.0 else 300)
			verify("merdivenden iner %.2f koşma=%s" % [h, run], absf(p.position.y) < 0.05 and p.position.z > 3.0, p.position)
	fresh()
	box(Vector3(0, 0.25, -3), Vector3(4, 0.5, 2))
	var q := spawn(1.85)
	q.move_input = Vector2(0, -1)
	await frames(120)
	verify("50 cm engele çıkamaz", absf(q.position.y) < 0.05 and q.position.z > -2.0, q.position)
	fresh()
	box(Vector3(0, 0, -6), Vector3(4, 0.5, 12), deg_to_rad(25))
	var s := spawn(1.85, Vector3(0, 0, 2))
	s.move_input = Vector2(0, -1)
	await frames(200)
	verify("25 derece rampayı çıkar", s.position.y > 1.3, s.position)

## Ayakta sessiz yürüyen, çömelen kadar yavaş ve sessizdir; boyu kısalmaz, koşma tuşu onu hızlandırmaz.
func test_sneaks_standing_up() -> void:
	fresh()
	var p := spawn(1.85)
	await frames(10)
	p.wants_sneak = true
	p.wants_run = true
	p.move_input = Vector2(0, -1)
	await frames(180)
	near("hızı", flat_speed(p), Tuning.SPEED_CROUCH, 0.02)
	near("ayakta", p.body_height, 1.85, 0.001)
	verify("adımı çömelen kadar sessiz", noises.size() >= 3 and noises.all(func(n: Dictionary) -> bool: return is_equal_approx(n.loudness, Tuning.STEP_CROUCH)), noises)
	p.wants_jump = true
	await frames(3)
	verify("zıplayabilir", p.velocity.y > 0.0, p.velocity.y)
	p.wants_jump = false
	p.wants_crouch = true
	await frames(90)
	verify("çömelme tuşu önce gelir", p.gait == MovementRules.Gait.CROUCH and p.is_bent(), p.body_height)
	p.wants_crouch = false
	p.wants_sneak = false
	await frames(90)
	near("bırakınca koşar", flat_speed(p), Tuning.SPEED_RUN, 0.05)

func test_replica() -> void:
	fresh()
	var p := spawn(1.85, Vector3.ZERO, 7)
	p.set_multiplayer_authority(7)
	p.gait = MovementRules.Gait.WALK
	for i in 300:
		p.global_position.z -= 3.2 / 60.0
		await get_tree().physics_frame
	verify("uzaktaki kopya da adım sesi verir", absi(noises.size() - 10) <= 1 and noises[0].id == 7, noises.size())
	p.gait = MovementRules.Gait.CROUCH
	await frames(60)
	verify("uzaktaki kopya çömelir", absf(p.body_height - 1.85 * 0.6) < 0.01, p.body_height)
	p.gait = MovementRules.Gait.SNEAK
	await frames(60)
	verify("sessiz yürüyen kopya ayaktadır", absf(p.body_height - 1.85) < 0.01, p.body_height)

## Ağdan konum her karede değil, seyrek gelir; ses ve hız yine de aynı çıkmalı.
func test_replica_with_sparse_updates() -> void:
	fresh()
	var p := spawn(1.85, Vector3(0, 0, 10), 7)
	p.set_multiplayer_authority(7)
	for i in 600:
		if i % 3 == 0:
			p.global_position.z -= 3.2 / 20.0
		await get_tree().physics_frame
	verify("seyrek güncellemede de saniyede ~2 adım", absi(noises.size() - 20) <= 1, noises.size())
	verify("kopyanın hızı okunabilir", absf(p.velocity.z + 3.2) < 0.8, p.velocity)
	verify("kopya yerde olduğunu bilir", p.is_grounded())
	await frames(60)
	verify("duran kopyanın hızı sıfırlanır", p.velocity.length() < 0.01, p.velocity)
	p.global_position.y += 0.4
	await frames(2)
	verify("havadaki kopya yerde sayılmaz", not p.is_grounded())

func test_stop_and_go_is_not_silent() -> void:
	fresh()
	var p := spawn(1.85, Vector3(0, 0, 20))
	for i in 20:
		p.move_input = Vector2(0, -1)
		await frames(12)
		p.move_input = Vector2.ZERO
		await frames(20)
	var walked := 20.0 - p.position.z
	verify("dur kalk yürümek sessiz değil", noises.size() >= floori(walked / 1.6), [noises.size(), walked])

func test_growing_in_corner() -> void:
	fresh()
	box(Vector3(-1, 2, 0), Vector3(1, 4, 6))
	box(Vector3(0, 2, -1), Vector3(6, 4, 1))
	var p := spawn(1.0, Vector3(-0.27, 0, -0.27))
	await frames(5)
	EventBus.height_changed.emit(1, 2.7)
	await frames(150)
	verify("köşede de genişler", absf(p._shape.radius - 0.38) < 0.01, [p.position, p._shape.radius])
	verify("köşedeki duvarlara gömülmez", p.position.x > -0.13 and p.position.z > -0.13, p.position)

func test_widening_is_smooth() -> void:
	fresh()
	box(Vector3(-1.25, 2, 0), Vector3(2, 4, 4))
	box(Vector3(1.25, 2, 0), Vector3(2, 4, 4))
	var p := spawn(1.0, Vector3(0, 0, 1))
	EventBus.height_changed.emit(1, 2.7)
	await frames(150)
	p.move_input = Vector2(0, -1)
	p.rotation.y = PI
	var biggest := 0.0
	var before := p._shape.radius
	for i in 180:
		await get_tree().physics_frame
		biggest = maxf(biggest, p._shape.radius - before)
		before = p._shape.radius
	verify("aralıktan çıkınca genişler", absf(p._shape.radius - 0.38) < 0.01, [p.position, p._shape.radius])
	verify("genişleme bir anda olmaz", biggest < 0.02, biggest)

func test_client_push_is_requested() -> void:
	fresh()
	var item := loot(2.0, Vector3(0, 0.15, -1))
	item.freeze = true
	var p := spawn(1.85)
	var total := [Vector3.ZERO]
	p.push_requested.connect(func(pushed: RigidBody3D, impulse: Vector3, _offset: Vector3) -> void:
		if pushed == item:
			total[0] += impulse)
	p.move_input = Vector2(0, -1)
	await frames(60)
	verify("donuk eşya yerinde kalır", absf(item.position.z + 1.0) < 0.01, item.position)
	verify("itme isteği yürüme yönünde", total[0].z < -5.0 and absf(total[0].x) < 0.1, total[0])

func test_landing_and_teleport() -> void:
	fresh()
	var p := spawn(1.85, Vector3(0, 2.5, 0))
	await frames(90)
	verify("yüksekten inen bir kez ses çıkarır", noises.size() == 1 and p.is_on_floor(), noises)
	noises.clear()
	p.teleport(Vector3(10, 0, 10))
	await frames(30)
	verify("ışınlanma ses çıkarmaz", noises.is_empty(), noises)

func test_loot() -> void:
	var loud := {}
	for d: float in [0.5, 2.0]:
		fresh()
		loot(1.0, Vector3(0, 0.15 + d, 0))
		await frames(120)
		loud[d] = noises[0].loudness if noises else 0.0
		verify("düşen eşya az sayıda ses çıkarır", noises.size() >= 1 and noises.size() <= 4, noises.size())
	verify("yüksekten düşen daha gürültülü", loud[2.0] > loud[0.5] * 1.5, loud)
	noises.clear()
	await frames(120)
	verify("duran eşya sessiz", noises.is_empty(), noises)
	fresh()
	var light := loot(2.0, Vector3(0, 0.15, -1))
	var heavy := loot(60.0, Vector3(3, 0.15, -1))
	var a := spawn(1.85)
	var b := spawn(1.85, Vector3(3, 0, 0), 2)
	a.move_input = Vector2(0, -1)
	b.move_input = Vector2(0, -1)
	await frames(90)
	verify("hafif eşya itilir, ağır eşya durur", light.position.z < -1.5 and heavy.position.z > -1.1, [light.position, heavy.position])
	verify("yere bastıkları yer bozulmaz", absf(a.position.y) < 0.05 and absf(b.position.y) < 0.05, [a.position, b.position])

func test_closed_door() -> void:
	fresh()
	var door := box(Vector3(0, 1, 0), Vector3(3, 2, 0.1))
	door.collision_layer = BodyTuning.LAYER_DOOR
	var p := spawn(1.85, Vector3(0, 0, 2))
	var item := loot(1.0, Vector3(1, 0.15, 1))
	item.linear_velocity = Vector3(0, 0, -6)
	p.move_input = Vector2(0, -1)
	await frames(60)
	verify("kapalı kapı oyuncuyu durdurur", p.position.z > 0.2, p.position)
	verify("kapalı kapı eşyayı durdurur", item.position.z > 0.0, item.position)
	door.collision_layer = 0
	await frames(60)
	verify("açılınca geçilir", p.position.z < -1.0, p.position)
