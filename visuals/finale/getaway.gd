class_name Getaway
extends FinaleStage
## Kazanılan soygunun son sahnesi: kamyonet avlunun duvarını delip çıkar, sahip pijamasıyla peşine düşer, tepedeki
## hırsızlardan biri kafasına yastık atar. Sonra kamyonet yoluna gider. Geç kalan arkadaş arkasından, tepesine
## sığmayan dev yanından koşar. Son şatodan (`grand`) gün doğarken çıkılır; soyulan on sahip birden kovalar.

const DRIVE := 9.5         # m/sn
const RUSH := 12.0         # m/sn, duvara doğru
const QUIET := 0.4         # sn, duvara bakılan sessiz an; sonra motorun sesi gelir
const START := 8.5 + RUSH * QUIET  # m, duvarın arkasından
const NOSE := 2.3          # m, kamyonetin ortasından burnuna
const GROUND := 0.05       # m, yolun üstü
## Çekimlerin başladığı anlar (sn): önden, sahibin yüzü, yandan, sahibin arkasından, sonra yolculuk.
const SHOTS: Array[float] = [0.0, 2.5, 3.4, 5.0, 6.8]
const THROW := 3.75        # sn
const RELEASE := THROW + 0.27  # sn, elin açıldığı an
const FLIGHT := 0.40       # sn
const HIT := RELEASE + FLIGHT
const ROOF := 2.30         # m
const FEATHERS := 26
const PILLOW := Color("f1ead8")
const DUST := Color(0.40, 0.37, 0.40, 0.20)
## Oturulan yerler, kamyonete göre yeri ve dönüşü: arkaya bakan, şoförün tepesindeki, yine arkaya bakan, yana bakan.
const SEATS: Array[Transform3D] = [
	Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(0.45, ROOF, -2.22)),
	Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(0.0, 1.98, 1.25)),
	Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(-0.45, ROOF, -2.22)),
	Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(-0.88, ROOF, -0.7)),
]
## Beşinci kişiye oturacak yer kalmaz; en kısaları yükün tepesinde ayakta durur.
const TOP := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3.UP, Vector3(-1.0, 0.0, 0.0)), Vector3(0.1, ROOF, -0.3))
const GIANT := 3.2         # m, bundan uzunu tepeye oturmaz
## Koşanların kamyonete göre yerleri (x, z).
const LATE: Array[Vector2] = [Vector2(-1.5, -4.9), Vector2(-0.55, -5.9), Vector2(-2.2, -6.6), Vector2(1.6, -4.4)]
const GIANTS: Array[Vector2] = [Vector2(2.0, -5.4), Vector2(3.6, -0.8), Vector2(4.2, -9.0), Vector2(4.4, 3.2), Vector2(3.8, 6.6)]
## Zaferde devler sonunda öne geçer; güneşe bakan kamera hepsini boydan görür.
const GIANTS_LEAD: Array[Vector2] = [Vector2(6.4, 1.5), Vector2(-4.6, 10.0), Vector2(3.2, 19.0), Vector2(6.6, 6.5), Vector2(-5.0, 18.0)]
const CATCH_UP := 1.3      # m, sahip düşünce geç kalanların ilki kamyonete bu kadar yaklaşır
const HOP := Vector2(3.0, 3.6)   # m, devin duvardan atlayışı: duvardan uzaklığı ve yüksekliği
## Kovalayanların kamyonete göre yerleri (x, z). İlki yastığı yer, arkadakiler ona takılıp düşer.
const CROWD: Array[Vector2] = [Vector2(0.75, -6.3), Vector2(-0.5, -7.3), Vector2(1.9, -7.5), Vector2(0.6, -8.5), Vector2(-1.6, -8.7), Vector2(2.6, -9.2), Vector2(-0.6, -9.9), Vector2(1.4, -10.3), Vector2(-2.2, -10.8), Vector2(0.4, -11.8)]
const PILE: Array[float] = [0.0, 0.9, 0.5, 1.7, 1.3, 1.4, 2.8, 2.5, 2.0, 3.5]   # m, düştükleri yer: ilkinin bu kadar önü
const TUMBLE := Vector2(1.0, 0.75)   # m, ilkinin üstünden uçuşları: bu kadar gerisinde başlar, en çok bu kadar yükselir
const LANTERNS := 3        # kalabalıkta bu kadarının feneri çevresini aydınlatır, yoksa hepsi birden göz alır
const FIREWORKS := 0.75    # sn, iki havai fişeğin arası
const UPROAR := 1.6        # sn, kalabalığın sesi bu anda yükselir
const TOWARDS_SUN := 3.2   # sn, zaferde sonuç ekranı bu kadar geç gelir

## Kovalayan bir şato sahibi.
class Chaser extends Node3D:
	var state := EventBus.OwnerState.CHASING
	var view := OwnerView.new()
	var gap := 0.0             # m, kamyonetin bu kadar arkasında kalmaya çalışır
	var speed := 0.0
	var fallen := false        # gövdesi durdu
	var dazed := false         # görüntüsü oturdu

	func _init(castle: StringName) -> void:
		view.castle = castle
		add_child(view)
		rotation.y = PI

	func is_grounded() -> bool:
		return position.y < 0.12

## Son şatonun kaçışı; `setup`tan önce yazılır.
var grand := false
## Şatodaki kamyonetin yükü; verilirse sahnedekine de konur.
var haul: VanHaul

var _road: GetawayRoad
var _castle := DistantCastle.new()
var _wall := BrokenWall.new()
var _van := GetawayVan.new()
var _riders: Array[VanRider] = []
var _late: Array[Runner] = []
var _giants: Array[Runner] = []
var _tallest := 0.0
var _chasers: Array[Chaser] = []
var _pillow: Node3D
var _pillow_from := Vector3.ZERO
var _pillow_speed := Vector3.ZERO
var _x := 0.0              # yolun ortası
var _gate := 0.0           # delinen duvarın z'si
var _speed := RUSH
var _before := 0.0         # kamyonetin önceki ve son fizik adımındaki z'si
var _now := 0.0
var _z := NAN              # gösterildiği yer
var _started := false
var _roared := false
var _burst := false
var _hit := false
var _boom_in := 0.0        # sıradaki havai fişeğe kalan süre
var _booms := 0
var _fill := DirectionalLight3D.new()

func length() -> float:
	return SHOTS[-1] + (TOWARDS_SUN if grand else 0.0)

func setup(layout: LevelLayout, theme: CastleTheme, crew: Array[Actor]) -> void:
	air.use_theme(theme)
	air.moon.rotation_degrees = Vector3(-21.0, 192.0, 0.0)
	if grand:   # güneş yolun ucundadır
		air.sunrise()
		air.moon.rotation_degrees = Vector3(-8.5, 6.0, 0.0)
	_x = layout.extraction.get_center().x
	add_child(_castle)
	_castle.setup(layout, theme, _x)
	_gate = _castle.gap_z
	_road = GetawayPier.new() if theme.outside == CastleTheme.Outside.SEA else GetawayRoad.new()
	add_child(_road)
	_road.position = Vector3(_x, 0.0, _gate + BrokenWall.RIM)
	_road.setup(theme)
	_now = _gate - START
	_before = _now
	add_child(_van)
	_van.build()
	_van.lights.cargo.light_energy = 1.1
	_van.position = Vector3(_x, GROUND, _now)
	if haul:
		_van.rig.add_child(haul.copy())
	var aboard: Array[Actor] = []
	for actor in crew:
		_tallest = maxf(_tallest, actor.tall)
		if actor.tall > GIANT:
			_giants.append(_run(actor, GIANTS[_giants.size()]))
		elif actor.late and _late.size() < LATE.size():
			_late.append(_run(actor, LATE[_late.size()]))
		else:
			aboard.append(actor)
	var heights: Array[float] = []
	for actor in aboard:
		heights.append(actor.tall)
	var top: Actor = null
	if aboard.size() > SEATS.size():
		top = aboard[heights.find(heights.min())]
	for actor in aboard:
		_board(actor, TOP if actor == top else SEATS[_riders.size() - int(top != null and top.slot < actor.slot)], actor == top)
	add_child(_wall)
	_wall.position = Vector3(_x, 0.0, _gate)
	_wall.setup(theme, Vector2(_castle.gap_from - _x, _castle.gap_to - _x), heights)
	var robbed: Array[StringName] = [theme.id]
	if grand:
		robbed.assign(Castles.LIST.map(func(c: Dictionary) -> StringName: return c.id))
		robbed.reverse()
	for i in robbed.size():
		var chaser := Chaser.new(robbed[i])
		chaser.gap = -CROWD[i].y
		chaser.position = Vector3(_x + CROWD[i].x, GROUND, _now + CROWD[i].y - 0.7)
		add_child(chaser)
		ChaseDust.behind(chaser, DUST, 44)
		_chasers.append(chaser)
	if grand:
		_dim_lanterns()
		_pour_gold()
	# Yan çekimde ay arkada kalır; kameranın yanından gelen ışık yüzleri seçtirir.
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_fill.light_color = CastleAir.DAWN_LIGHT if grand else theme.moonlight
	_fill.light_energy = 0.0
	_fill.light_specular = 0.0
	_fill.rotation_degrees = Vector3(-24.0, -62.0, 0.0)
	add_child(_fill)
	_play(0.0)

func _board(actor: Actor, at: Transform3D, standing: bool) -> void:
	var seat := Node3D.new()
	seat.transform = at
	if haul and at.origin.y == ROOF:   # tavanda yük varsa onun üstüne çıkar
		seat.position.y += haul.roof_load(Vector2(seat.position.x, seat.position.z))
	add_child(seat)
	var rider := VanRider.new()
	rider.mount = _van.rig
	rider.standing = standing
	rider.slot = actor.slot
	rider.tall = actor.tall
	seat.add_child(rider)
	_riders.append(rider)

func _run(actor: Actor, at: Vector2) -> Runner:
	var runner := Runner.new(actor)
	runner.way = Vector3(at.x, 0.0, at.y)
	runner.position = Vector3(_x + at.x, GROUND, minf(_now + at.y, _gate - HOP.x) if actor.tall > GIANT else _now + at.y)
	runner.rotation.y = PI
	add_child(runner)
	return runner

# ---- Hareket ------------------------------------------------------------------------

func _step(delta: float) -> void:
	_before = _now
	if _burst:
		_speed = move_toward(_speed, DRIVE, delta * 5.0)
	elif _now > _gate - NOSE - 0.3:
		_speed = 5.0   # duvara tosladı
	_now += _speed * delta
	if not _burst and _now + NOSE >= _gate:
		_burst = true
		_wall.burst()
		_van.thump(Vector3(0.0, 0.0, 1.6), 1.5)
		cue.emit(&"crash")
	for i in _chasers.size():
		_step_chaser(_chasers[i], i, delta)
	if _late and _clock > HIT:
		_late[0].way.z = move_toward(_late[0].way.z, LATE[0].y + CATCH_UP, delta * 0.5)
	for i in _late.size():
		var runner := _late[i]
		runner.position.x = _x + runner.way.x + sin(_clock * 1.3 + i * 2.0) * 0.14
		runner.position.z = _now + runner.way.z + sin(_clock * 0.9 + i) * 0.30
	for i in _giants.size():
		_step_giant(_giants[i], i, delta)

## Önce yetişecek gibi olur; yastığı yiyince olduğu yerde kalır, arkasından gelenler üstüne yığılır.
func _step_chaser(chaser: Chaser, i: int, delta: float) -> void:
	var first := _chasers[0]
	chaser.fallen = chaser.fallen or (_clock > HIT if i == 0 else first.fallen and chaser.position.z > first.position.z + PILE[i] - 0.5)
	if chaser.fallen:
		chaser.speed = move_toward(chaser.speed, 0.0, delta * 50.0)
	else:
		chaser.speed = move_toward(chaser.speed, _speed + clampf((_now - chaser.position.z - chaser.gap) * 1.5, -2.0, 4.0), delta * 24.0)
	chaser.position.z += chaser.speed * delta
	# Yerdekine takılan, üstünden uçup öbür yanına düşer.
	var flown := inverse_lerp(first.position.z - TUMBLE.x, first.position.z + PILE[i], chaser.position.z)
	chaser.position.y = GROUND + (sin(PI * clampf(flown, 0.0, 1.0)) * TUMBLE.y if i > 0 and first.fallen else 0.0)

## Dev duvarın arkasında bekler, kamyonet uzaklaşınca üstünden atlayıp yetişir.
func _step_giant(giant: Runner, i: int, delta: float) -> void:
	if _clock < SHOTS[1] - 0.2 + i * 0.35:
		return
	if grand and _clock > SHOTS[3]:
		giant.way = Vector3(GIANTS_LEAD[i].x, 0.0, GIANTS_LEAD[i].y)
	giant.position.x = move_toward(giant.position.x, _x + giant.way.x, delta * 3.0)
	giant.position.z = move_toward(giant.position.z, _now + giant.way.z + sin(_clock * 0.8 + i) * 0.4, delta * (DRIVE + 7.5))
	var over := absf(giant.position.z - _gate) / HOP.x
	giant.position.y = GROUND + HOP.y * (1.0 - over * over) if over < 1.0 else GROUND

# ---- Görüntü ------------------------------------------------------------------------

func _play(delta: float) -> void:
	var z := lerpf(_before, _now, Engine.get_physics_interpolation_fraction())
	if not is_nan(_z):
		_van.roll(z - _z)
	_z = z
	_van.position.z = z
	_road.follow(z - _road.position.z)
	_act()
	_fly(delta)
	if grand:
		_celebrate(delta)
	_film()

func _act() -> void:
	if not _started and time > QUIET:
		_started = true
		cue.emit(&"drive")
	if grand and not _roared and time > UPROAR:
		_roared = true
		cue.emit(&"crowd")
	var head := _head(0.2)
	for chaser in _chasers:
		if chaser.fallen and not chaser.dazed and chaser.is_grounded():
			chaser.dazed = true
			chaser.view.dazed(INF)
			DizzyStars.spin(chaser.view.bone_socket(&"Head"), INF)
			if chaser != _chasers[0]:
				cue.emit(&"trip")
	for i in _riders.size():
		var rider := _riders[i]
		var reaching := _late and time > HIT + 1.0 and (i == 0 or i == 2)
		rider.target = Vector3.INF
		if reaching:
			rider.target = _late[0].global_position + Vector3.UP
		elif i != 1 and time < SHOTS[-1]:
			rider.target = head
		if reaching:
			rider.clips.hold(&"give")   # geç kalana elini uzatır
		elif rider.clips.is_idle() and time > 1.3 + i * 0.23 and (i > 0 or absf(time - THROW) > 0.9):
			rider.clips.play(&"laugh" if (i + int(time)) % 3 else &"cheer")
	for i in _giants.size():
		if _giants[i].view.clips.is_idle() and time > SHOTS[-1] and int(time + i) % 7 == 0:
			_giants[i].view.clips.play(&"laugh")

## Yastığın hedefi olan sahibin başı, tepesinden `down` metre aşağıda.
func _head(down: float) -> Vector3:
	return _chasers[0].view.global_transform * _chasers[0].view.rig.head_top(down)

func _fly(delta: float) -> void:
	if time < THROW:
		return
	if _pillow == null:
		_pillow = LevelKit.create(&"props/pillow_a")
		_pillow.scale = Vector3.ONE * 1.2
		for part: MeshInstance3D in _pillow.find_children("*", "MeshInstance3D", true, false):
			part.material_override = Particles.matte(PILLOW)
		add_child(_pillow)
		if _riders:
			_riders[0].clips.play(&"throw")
		cue.emit(&"throw")
	var head := _head(0.12)
	var t := (time - RELEASE) / FLIGHT
	if t <= 0.0:
		_pillow.position = Vector3(_x + 0.4, ROOF + 0.3, _z - 2.2)
		if _riders:
			_pillow.position = _riders[0].global_transform * _riders[0].rig.at[HumanRig.R_HAND] + Vector3.UP * 0.12
		_pillow_from = _pillow.position - Vector3(0.0, 0.0, _z)
	elif t < 1.0:
		var from := _pillow_from + Vector3(0.0, 0.0, _z)
		_pillow.position = from.lerp(head, t) + Vector3.UP * sin(PI * t) * 0.45
		_pillow.rotation = Vector3(-t * 8.0, t * 2.0, 0.0)
	elif not _hit:
		_hit = true
		Particles.flash(self, head + Vector3.BACK * 0.75, 0.42, Color("fff6d8"))
		_feathers(head + Vector3.BACK * 0.5)
		_pillow.position = head + Vector3.BACK * 0.3
		_pillow_speed = Vector3(1.5, 1.6, 2.4)
		cue.emit(&"hit")
		if _riders:
			MoodSign.laugh(_van.rig, (_riders[0].get_parent() as Node3D).position + Vector3.UP * (0.3 + _riders[0].tall * 0.55), _riders[0].tall)
	elif _pillow.position.y > 0.12:
		# Yüzünden sekip yanına düşer.
		_pillow_speed.y -= 9.8 * delta
		_pillow.position += _pillow_speed * delta
		_pillow.position.y = maxf(_pillow.position.y, 0.12)
		_pillow.rotation = _pillow.rotation.lerp(Vector3(0.0, 2.6, 0.0), 1.0 - exp(-6.0 * delta))

## Patlayan yastığın tüyleri: çevreye saçılır, döne döne iner.
func _feathers(at: Vector3) -> void:
	var p := Particles.burst(self, at, FEATHERS, 3.6, feather(), Color.WHITE, 4.0, 1.5)
	p.material_override = Particles.paper_paint()
	var m := (p.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.25
	m.direction = Vector3(0.0, 0.25, 1.0)
	m.spread = 85.0
	m.initial_velocity_min = 1.5
	m.initial_velocity_max = 6.5
	m.damping_min = 7.0
	m.damping_max = 9.0
	m.scale_min = 0.6
	m.scale_max = 1.15
	m.angular_velocity_min = 90.0
	m.angular_velocity_max = 260.0
	m.particle_flag_rotate_y = true
	p.process_material = m

## Ortasından kırık, uçları kalkık yaprak: hangi yandan bakılsa tüy gibi görünür.
static func feather() -> Mesh:
	return Particles.keep([&"feather"], func() -> Mesh:
		var pen := LowPoly.new()
		pen.place = Transform3D(Basis(Vector3.BACK, 0.5), Vector3.ZERO)
		var spine: Array[Vector3] = [Vector3(-0.17, 0.06, 0.0), Vector3(-0.08, 0.012, 0.0), Vector3(0.02, 0.0, 0.0), Vector3(0.11, 0.025, 0.0), Vector3(0.17, 0.08, 0.0)]
		var wide: Array[float] = [0.0, 0.050, 0.066, 0.046, 0.0]
		for side: float in [-1.0, 1.0]:
			var color := Color("dfe3f0") if side > 0.0 else Color("a9b0cc")
			for i in spine.size() - 1:
				var a := spine[i] + Vector3(0.0, wide[i] * 0.55, side * wide[i])
				var b := spine[i + 1] + Vector3(0.0, wide[i + 1] * 0.55, side * wide[i + 1])
				pen.triangle(spine[i], b, spine[i + 1], color)
				pen.triangle(spine[i], a, b, color)
		return pen.commit())

func _dim_lanterns() -> void:
	for i in _chasers.size():
		for light: OmniLight3D in _chasers[i].find_children("*", "OmniLight3D", true, false):
			light.visible = i < LANTERNS
			light.light_energy *= 0.6

## Kasadan altın taşar, yola saçılır.
func _pour_gold() -> void:
	for spot: Array in [[Vector3(0.0, 0.62, -1.75), 0.95], [Vector3(-0.1, ROOF - 0.08, -0.75), 1.0]]:
		var pile := LevelKit.create(&"decor/gold_pile_small")
		pile.position = spot[0]
		pile.scale = Vector3.ONE * float(spot[1])
		_van.rig.add_child(pile)
	var coins := Particles.coins(46, 1.0)
	var m: ParticleProcessMaterial = coins.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.6, 0.25, 0.1)
	m.direction = Vector3(0.0, 0.8, 0.6)
	m.spread = 28.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 5.0
	coins.position = Vector3(0.0, 1.0, -2.4)
	_van.rig.add_child(coins)

## Kameranın baktığı gökte havai fişek, yolun kenarından savrulan konfeti.
func _celebrate(delta: float) -> void:
	_boom_in -= delta
	if time < SHOTS[3] or _boom_in > 0.0:
		return
	_boom_in = FIREWORKS
	_booms += 1
	var side := 1.0 if _booms % 2 else -1.0
	var ahead := Vector3(-camera.basis.z.x, 0.0, -camera.basis.z.z).normalized().rotated(Vector3.UP, side * (0.12 + _booms % 3 * 0.14))
	var color := Particles.CONFETTI[_booms % Particles.CONFETTI.size()]
	Particles.burst(self, camera.position + ahead * 50.0 + Vector3.UP * (5.0 + _booms % 4 * 2.0), 70, 1.5, Particles.star_mesh(0.55), color, 15.0, 5.0)
	Particles.confetti(self, Vector3(_x + side * 3.2, 0.6, _z + 11.0), 60, Vector3(-side * 0.35, 1.0, 0.0).normalized(), 7.5)
	cue.emit(&"firework")

func _film() -> void:
	var z := _z
	camera.fov = 50.0
	_fill.light_energy = 0.0
	if time < SHOTS[1]:
		var at := maxf(_gate + 6.6, z + 6.9)
		# İskelenin kazıkları kameranın önünden geçmesin.
		camera.position = Vector3(_x - (1.75 if _road is GetawayPier else 2.5), 0.95, at)
		camera.look_at(Vector3(_x + 0.15, 1.9, at - 8.0))
	elif time < SHOTS[2]:
		camera.position = Vector3(_x - 1.0, 1.3, z - 2.9)
		camera.look_at(Vector3(_x + 0.3, 1.55, z - 9.0))
	elif time < SHOTS[3]:
		var t := (time - SHOTS[2]) / (SHOTS[3] - SHOTS[2])
		var wide := 1.2 if grand else 0.0
		camera.position = Vector3(_x - 5.6 - wide, 1.5, z - 4.6 - wide - 1.2 * t)
		camera.look_at(camera.position + Vector3(5.6, 0.35, 0.0))
		camera.fov = 48.0
		_fill.light_energy = 0.35
	elif time < SHOTS[4]:
		var t := time - SHOTS[3]
		var at := _chasers[0].position
		camera.position = at + Vector3(1.5 + t * 0.1, 1.15 + t * 0.12, -2.9 - t * 0.15)
		camera.look_at(at + Vector3(-0.5, 1.15, 6.0))
	elif grand:
		# Güneşe doğru: arkadan, çaprazdan.
		var t := time - SHOTS[4]
		camera.position = Vector3(_x - 3.6 + sin(t * 0.13) * 1.2, 2.5 + sin(t * 0.2) * 0.3, z - 7.4)
		camera.look_at(Vector3(_x + 0.2, 2.3, z))
		_fill.light_energy = 0.30
	else:
		# Arkadan koşan varsa çerçeve geriye kayar, dev için yukarı büyür.
		var t := time - SHOTS[4]
		var back := 1.6 if _late or _giants else 0.0
		var up := maxf(_tallest - 4.5, 0.0)
		camera.position = Vector3(_x - 5.6 - back * 0.4, 1.3 + sin(t * 0.21) * 0.3, z + 1.0 - back + sin(t * 0.13) * (3.0 - back))
		# Üstte başlığa, altta menüye yer kalır.
		camera.look_at(Vector3(_x, 2.1 + up * 0.45, z - 0.3 - back))
		camera.fov = 58.0 + back * 2.0 + up * 5.0
		_fill.light_energy = 0.55
