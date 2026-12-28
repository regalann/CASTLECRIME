extends BodyTestCase
## Çalıştırma: tests/run.sh test_dwarf_and_giant
## Boy sınırı yoktur: beş kişilik ekipte biri 7,25 m olur, ötekiler 0,50 m kalır.
## Şatoda kat arası 4 m, tavan 3,75 m, kapı boşluğu 3 m.

const DWARF := Tuning.HEIGHT_MIN
const GIANT := Tuning.HEIGHT_MAX
const CEILING := 3.75

func ceiling(center := Vector3.ZERO, size := 20.0, y := CEILING) -> void:
	box(center + Vector3.UP * (y + 0.1), Vector3(size, 0.2, size))

## Şatonun gerçek kapı duvarı, kanadı sökülmüş.
func doorway() -> void:
	var wall := (load("res://assets/structure/wall_doorway.glb") as PackedScene).instantiate() as Node3D
	world.add_child(wall)
	wall.find_child("wall_doorway_door").free()
	for side: float in [-1.0, 1.0]:
		box(Vector3(6.0 * side, 2, 0), Vector3(8, 4, 0.5))
	ceiling()

## Tavanı olan yerde uzun oyuncu: oyundaki gibi yerine konur, sığdığı kadar uzar.
func spawn_inside(height: float, at: Vector3) -> PlayerBody:
	var p := spawn(height, Vector3(60, 0, 60))
	p.teleport(at)
	return p

## Gövdenin, dokunma payından fazla girdiği dünya parçası var mı?
func embedded(p: PlayerBody) -> bool:
	var probe := CylinderShape3D.new()
	probe.radius = p._shape.radius - 0.03
	probe.height = p.body_height - 0.06
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform.origin = p.global_position + Vector3.UP * p.body_height * 0.5
	query.collision_mask = BodyTuning.SOLID
	return not p.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

## Oyuncuyu yürütür; yol boyunca bir kez bile gömülürse false.
func stays_out_of_walls(p: PlayerBody, steps: int) -> bool:
	var clean := true
	for i in steps:
		await get_tree().physics_frame
		clean = clean and not embedded(p)
	return clean

func test_weight_keeps_changing() -> void:
	var time_to_speed := {}
	var time_to_stop := {}
	for h: float in [DWARF, 1.0, 1.85, 2.7, GIANT]:
		fresh()
		var p := spawn(h, Vector3(0, 0, 20))
		await frames(5)
		p.move_input = Vector2(0, -1)
		p.wants_run = true
		var top := MovementRules.top_speed(MovementRules.Gait.RUN, h)
		time_to_speed[h] = 0
		while flat_speed(p) < top * 0.98 and time_to_speed[h] < 300:
			await get_tree().physics_frame
			time_to_speed[h] += 1
		p.move_input = Vector2.ZERO
		time_to_stop[h] = 0
		while flat_speed(p) > 0.02 and time_to_stop[h] < 300:
			await get_tree().physics_frame
			time_to_stop[h] += 1
	verify("dev 2,70 m'den de geç hızlanır", time_to_speed[GIANT] > time_to_speed[2.7] * 1.2, time_to_speed)
	verify("dev 2,70 m'den de geç durur", time_to_stop[GIANT] > time_to_stop[2.7] * 1.2, time_to_stop)
	verify("dev yine de bir saniyede toplanır", time_to_speed[GIANT] < 60 and time_to_stop[GIANT] < 60, [time_to_speed, time_to_stop])
	verify("cüce en az 1,00 m kadar çevik", time_to_speed[DWARF] <= time_to_speed[1.0] + 1, time_to_speed)

func test_jump() -> void:
	for h: float in [DWARF, GIANT]:
		fresh()
		var p := spawn(h)
		await frames(5)
		p.wants_jump = true
		await frames(2)
		p.wants_jump = false
		var peak := 0.0
		for i in 60:
			await get_tree().physics_frame
			peak = maxf(peak, p.position.y)
		verify("zıplama %.2f" % h, absf(peak - MovementRules.jump_height(h)) < 0.06, peak)
		verify("inişi duyulur %.2f" % h, noises.size() == 1, noises.size())
	verify("cüce basamaktan yükseğe zıplar", MovementRules.jump_height(DWARF) > BodyTuning.STEP_UP)
	verify("cüce 1,00 m'den alçak zıplar", MovementRules.jump_height(DWARF) < MovementRules.jump_height(1.0))

func test_giant_is_put_in_the_dungeon() -> void:
	for h: float in [4.2, GIANT]:
		fresh()
		ceiling(Vector3(30, 0, 0))
		var p := spawn(h)
		await frames(5)
		p.teleport(Vector3(30, 0.05, 0))
		verify("ışınlandığı anda sığar %.2f" % h, p.body_height < CEILING - 0.05 and not embedded(p), p.body_height)
		await frames(60)
		verify("zindanda yerde durur %.2f" % h, p.is_on_floor() and absf(p.position.y) < 0.02 and absf(p.position.x - 30.0) < 0.05, p.position)
		verify("sığdığı kadar uzar %.2f" % h, p.body_height > 3.5 and p.body_height < CEILING, p.body_height)
		p.move_input = Vector2(0, -1)
		await frames(120)
		verify("zindanda ilerler %.2f" % h, p.position.z < -0.8, p.position)
		p.teleport(Vector3(0, 0, 0))
		await frames(120)
		verify("açık yerde yeniden doğrulur %.2f" % h, absf(p.body_height - h) < 0.01, p.body_height)

func test_giant_replica_is_put_in_the_dungeon() -> void:
	fresh()
	ceiling(Vector3(30, 0, 0))
	var p := spawn(GIANT, Vector3.ZERO, 7)
	p.set_multiplayer_authority(7)
	await frames(5)
	p.teleport(Vector3(30, 0, 0))
	await frames(5)
	verify("uzaktaki kopya da tavana gömülmez", p.body_height < CEILING and not embedded(p), p.body_height)

## Boyu gelmeden önce doğan ya da alçak yerde dev olan.
func test_giant_grows_in_a_room() -> void:
	fresh()
	ceiling()
	var p := spawn(DWARF)
	await frames(5)
	EventBus.height_changed.emit(1, GIANT)
	verify("büyürken hiç gömülmez", await stays_out_of_walls(p, 480))
	verify("tavana kadar uzar", p.body_height > 3.7 and p.body_height < CEILING, p.body_height)
	verify("yerde kalır", p.is_on_floor() and p.position.length() < 0.05, p.position)
	p.move_input = Vector2(0, -1)
	p.wants_run = true
	p.wants_jump = true
	noises.clear()
	await frames(300)
	# Boyunun yarısına bükülen dev emekler: koşamaz, zıplayamaz, ama kıpırdar ve duyulur.
	verify("iki büklüm dev çömelmiş sayılır", p.gait == MovementRules.Gait.CROUCH and absf(p.position.y) < 0.02, [p.gait, p.position])
	verify("iki büklüm dev yine de ilerler", p.position.z < -2.5, p.position)
	verify("adımı duyulur", noises.size() >= 2, noises.size())
	EventBus.height_changed.emit(1, 3.9)
	p.wants_jump = false
	await frames(240)
	verify("boy verince doğrulur ve koşar", p.gait == MovementRules.Gait.RUN, [p.gait, p.body_height])

## Yüksek salonun kenarında tavan alçalır: galeri altı, yan oda. Dev oraya giremez, salonda kalır.
func test_giant_stops_at_a_lower_ceiling() -> void:
	for crouch: bool in [false, true]:
		fresh()
		ceiling(Vector3(0, 0, -12))
		var p := spawn(GIANT)
		await frames(5)
		verify("salonda tam boyunda durur", absf(p.body_height - GIANT) < 0.01, p.body_height)
		p.move_input = Vector2(0, -1)
		p.wants_crouch = crouch
		verify("tavana gömülmez çömelme=%s" % crouch, await stays_out_of_walls(p, 300))
		var at := p.position
		verify("alçak tavanın önünde durur çömelme=%s" % crouch, at.z > -2.0 and at.z < -1.5 and p.is_on_floor(), at)
		await frames(60)
		verify("titremez çömelme=%s" % crouch, (p.position - at).length() < 0.005, p.position - at)
		p.rotation.y = PI
		await frames(120)
		verify("geri döner çömelme=%s" % crouch, p.position.z > at.z + 0.5, p.position)

## İki kat yüksekliğindeki salonun merdiveni: tavan 7,75 m'de kalır, dev çıktıkça başı tavana yaklaşır.
func test_giant_on_castle_stairs() -> void:
	for crouch: bool in [false, true]:
		fresh()
		var stairs := (load("res://assets/structure/stairs_4m.glb") as PackedScene).instantiate() as Node3D
		world.add_child(stairs)
		box(Vector3(0, 3.95, -8), Vector3(4, 0.2, 10))
		ceiling(Vector3.ZERO, 30.0, 4.0 + CEILING)
		var p := spawn(GIANT, Vector3(0, 0, 5))
		await frames(5)
		p.move_input = Vector2(0, -1)
		p.wants_crouch = crouch
		verify("merdivende tavana gömülmez çömelme=%s" % crouch, await stays_out_of_walls(p, 900))
		var at := p.position
		var most := 4.0 + CEILING - GIANT * (BodyTuning.CROUCH_RATIO if crouch else 1.0)
		verify("başı tavana değince durur çömelme=%s" % crouch, at.y > most - 0.1 and at.y <= most, [at, most])
		await frames(60)
		verify("merdivende titremez çömelme=%s" % crouch, (p.position - at).length() < 0.005, p.position - at)
		p.rotation.y = PI
		await frames(600)
		verify("geri iner çömelme=%s" % crouch, absf(p.position.y) < 0.03 and p.position.z > 3.5, p.position)
	fresh()
	world.add_child((load("res://assets/structure/stairs_4m.glb") as PackedScene).instantiate())
	box(Vector3(0, 3.95, -8), Vector3(4, 0.2, 10))
	ceiling(Vector3.ZERO, 30.0, 4.0 + CEILING)
	var q := spawn(3.6, Vector3(0, 0, 5))
	q.move_input = Vector2(0, -1)
	for i in 600:
		await get_tree().physics_frame
		if q.position.z < -5.5:
			break
	verify("3,60 m üst kata çıkar", absf(q.position.y - 4.05) < 0.03 and q.position.z < -5.0, q.position)

func test_doorway() -> void:
	for h: float in [4.0, 4.8]:
		fresh()
		doorway()
		var p := spawn_inside(h, Vector3(0, 0, 3))
		p.move_input = Vector2(0, -1)
		await frames(420)
		verify("ayakta kapıda durur %.2f" % h, p.position.z > 0.5, p.position)
		p.wants_crouch = true
		verify("çömelirken gömülmez %.2f" % h, await stays_out_of_walls(p, 660))
		verify("çömelince geçer %.2f" % h, p.position.z < -1.5, p.position)

func test_too_tall_for_the_door() -> void:
	for h: float in [5.4, GIANT]:
		fresh()
		doorway()
		var p := spawn_inside(h, Vector3(0, 0, 3))
		p.move_input = Vector2(0, -1)
		p.wants_crouch = true
		await frames(600)
		var at := p.position
		var tall := p.body_height
		var shake := 0.0
		for i in 120:
			await get_tree().physics_frame
			shake = maxf(shake, maxf((p.position - at).length(), absf(p.body_height - tall)))
		verify("kapının önünde durur %.2f" % h, at.z > 0.3 and p.is_on_floor(), at)
		verify("titremeden durur %.2f" % h, shake < 0.005, shake)
		p.rotation.y = PI
		await frames(120)
		verify("geri dönebilir %.2f" % h, p.position.z > at.z + 0.5, p.position)
		p.rotation.y = 0.0
		EventBus.height_changed.emit(1, 4.0)
		await frames(900)
		verify("boyunu geri verince geçer %.2f" % h, p.position.z < -1.5, p.position)

## Kapının içinde ve iki yanındaki saçağın altında uzayan.
func test_growing_inside_a_doorway() -> void:
	for z: float in [0.0, 0.3, 0.55, 0.8]:
		for way: float in [-1.0, 1.0]:
			fresh()
			doorway()
			var p := spawn(DWARF, Vector3(0.7, 0, z))
			await frames(5)
			EventBus.height_changed.emit(1, GIANT)
			verify("kapıda uzarken gömülmez z=%.2f" % z, await stays_out_of_walls(p, 480))
			p.move_input = Vector2(0, way)
			await frames(600)
			var out := p.position.z * way > 1.0
			if z > 0.5 and way < 0.0:
				continue   # saçağın altındayken kapının içine sığmaz; geldiği yana çıkar
			verify("kapıdan çıkar z=%.2f yön=%d" % [z, way], out, p.position)
			verify("çıkınca doğrulur z=%.2f yön=%d" % [z, way], p.body_height > 3.5, p.body_height)

func test_growing_in_a_crawl_hole() -> void:
	fresh()
	world.add_child((load("res://assets/structure/wall_crawl.glb") as PackedScene).instantiate())
	ceiling()
	var p := spawn(DWARF, Vector3(0.2, 0, 0))
	await frames(5)
	EventBus.height_changed.emit(1, GIANT)
	verify("alçak geçitte uzarken gömülmez", await stays_out_of_walls(p, 480))
	p.move_input = Vector2(0, 1)
	await frames(600)
	verify("alçak geçitten çıkar ve doğrulur", p.position.z > 1.0 and p.body_height > 3.5, [p.position, p.body_height])

func test_dwarf_climbs() -> void:
	for crouch: bool in [false, true]:
		fresh()
		box(Vector3(0, 0.15, -21), Vector3(4, 0.3, 40))
		var p := spawn(DWARF)
		p.wants_crouch = crouch
		p.move_input = Vector2(0, -1)
		await frames(180)
		verify("30 cm basamağa çıkar çömelme=%s" % crouch, absf(p.position.y - 0.3) < 0.02 and p.position.z < -2.0, p.position)
	fresh()
	box(Vector3(0, 0.2, -5), Vector3(4, 0.4, 8))
	var q := spawn(DWARF)
	q.move_input = Vector2(0, -1)
	await frames(120)
	verify("40 cm basamağa çıkamaz", absf(q.position.y) < 0.02 and q.position.z > -1.0, q.position)
	for run: bool in [false, true]:
		fresh()
		for i in 10:
			box(Vector3(0, 0.1 * (i + 1), -2.0 - 0.3 * i - 20.0), Vector3(3, 0.2 * (i + 1), 40))
		var p := spawn(DWARF, Vector3(0, 0, 4))
		p.move_input = Vector2(0, -1)
		p.wants_run = run
		await frames(200)
		verify("basamakları çıkar koşma=%s" % run, absf(p.position.y - 2.0) < 0.05, p.position)
		p.rotation.y = PI
		await frames(400)
		verify("basamakları iner koşma=%s" % run, absf(p.position.y) < 0.05 and p.position.z > 0.0, p.position)

func test_dwarf_swims() -> void:
	for crouch: bool in [false, true]:
		fresh()
		var water := WaterZone.new()
		water.size = Vector3(40, 2, 40)
		water.target_depth = 0.8
		world.add_child(water)
		var p := spawn(DWARF)
		p.wants_crouch = crouch
		await frames(120)
		verify("80 cm suda yüzer çömelme=%s" % crouch, p.is_swimming(), p.gait)
		var head := p.position.y + p.body_height - 0.8
		verify("başı suyun üstünde çömelme=%s" % crouch, absf(head - 0.25) < 0.03, head)
		verify("gözü suyun üstünde çömelme=%s" % crouch, p.position.y + p.eye_height() > 0.85, p.position.y + p.eye_height())
		p.move_input = Vector2(0, -1)
		await frames(120)
		verify("yüzerek ilerler çömelme=%s" % crouch, p.position.z < -2.5, p.position)
		water.target_depth = 0.2
		await frames(240)
		verify("su çekilince yürür çömelme=%s" % crouch, not p.is_swimming() and absf(p.position.y) < 0.02, [p.gait, p.position])

func test_dwarf_is_blown_against_bars() -> void:
	fresh()
	var cell := (load("res://assets/structure/dungeon_cell_door.glb") as PackedScene).instantiate() as Node3D
	world.add_child(cell)
	var wind := WindZone.new()
	wind.size = Vector3(20, 6, 20)
	wind.active = true
	world.add_child(wind)
	var x := -1.8
	while x <= 1.8:
		var p := spawn(DWARF, Vector3(x, 0, 0.6))
		p.move_input = Vector2(0, -1)
		p.wants_run = true
		p.wants_crouch = fmod(absf(x), 0.4) < 0.2
		await frames(60)
		verify("rüzgâr cüceyi iter x=%.1f" % x, p.outside_push.z < -3.9, p.outside_push)
		verify("kapalı parmaklıktan sızamaz x=%.1f" % x, p.position.z > 0.0 and absf(p.position.y) < 0.02, p.position)
		p.free()
		x += 0.3

## Dört arkadaşı aynı anda iter; köşede sıkışan cüce ne duvara girer ne yere batar.
func test_dwarf_is_pushed_by_friends() -> void:
	fresh()
	box(Vector3(-1, 2, 0), Vector3(1, 4, 6))
	box(Vector3(0, 2, -1), Vector3(6, 4, 1))
	var p := spawn(DWARF, Vector3(-0.3, 0, -0.3))
	for i in 4:
		var friend := spawn(2.7, Vector3(0.8 + 0.8 * (i % 2), 0, 0.8 + 0.8 * floorf(i / 2.0)), i + 2)
		friend.rotation.y = PI / 4.0
		friend.move_input = Vector2(0, -1)
		friend.wants_run = true
	verify("köşede duvara gömülmez", await stays_out_of_walls(p, 240))
	verify("köşede yerinde kalır", p.position.x > -0.5 and p.position.z > -0.5 and absf(p.position.y) < 0.02, p.position)
