class_name Getaway
extends FinaleStage
## Kazanılan soygunun son sahnesi: kamyonet avlunun duvarını delip çıkar, sahip pijamasıyla peşine düşer, tepedeki
## hırsızlardan biri kafasına yastık atar. Sonra kamyonet yoluna gider. Geç kalan arkadaş arkasından, tepesine
## sığmayan dev yanından koşar.

const DRIVE := 9.5         # m/sn
const RUSH := 12.0         # m/sn, duvara doğru
const START := 8.5         # m, duvarın arkasından
const NOSE := 2.3          # m, kamyonetin ortasından burnuna
const GROUND := 0.05       # m, yolun üstü
## Çekimlerin başladığı anlar (sn): önden, sahibin yüzü, yandan, sahibin arkasından, sonra yolculuk.
const SHOTS: Array[float] = [0.0, 2.1, 3.0, 4.6, 6.4]
const THROW := 3.35        # sn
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
const CATCH_UP := 1.3      # m, sahip düşünce geç kalanların ilki kamyonete bu kadar yaklaşır
const HOP := Vector2(3.0, 3.6)   # m, devin duvardan atlayışı: duvardan uzaklığı ve yüksekliği

class Chaser extends Node3D:
	var state := EventBus.OwnerState.CHASING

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
var _owner := Chaser.new()
var _owner_view := OwnerView.new()
var _owner_speed := 0.0
var _pillow: Node3D
var _pillow_from := Vector3.ZERO
var _pillow_speed := Vector3.ZERO
var _x := 0.0              # yolun ortası
var _gate := 0.0           # delinen duvarın z'si
var _speed := RUSH
var _before := 0.0         # kamyonetin önceki ve son fizik adımındaki z'si
var _now := 0.0
var _z := NAN              # gösterildiği yer
var _burst := false
var _hit := false
var _fill := DirectionalLight3D.new()

func length() -> float:
	return SHOTS[-1]

func setup(layout: LevelLayout, theme: CastleTheme, crew: Array[Actor]) -> void:
	air.use_theme(theme)
	air.moon.rotation_degrees = Vector3(-21.0, 192.0, 0.0)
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
	add_child(_owner)
	_owner.position = Vector3(_x + 0.75, GROUND, _now - 7.0)
	_owner.rotation.y = PI
	_owner_view.castle = theme.id
	_owner.add_child(_owner_view)
	ChaseDust.behind(_owner, DUST, 44)
	# Yan çekimde ay arkada kalır; kameranın yanından gelen ışık yüzleri seçtirir.
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_fill.light_color = theme.moonlight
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
	# Sahip önce yetişecek gibi olur, yastığı yiyince olduğu yerde kalır.
	if _clock > HIT:
		_owner_speed = move_toward(_owner_speed, 0.0, delta * 50.0)
	else:
		var gap := _now - _owner.position.z
		_owner_speed = move_toward(_owner_speed, _speed + clampf((gap - 6.3) * 1.5, -2.0, 4.0), delta * 24.0)
	_owner.position.z += _owner_speed * delta
	if _late and _clock > HIT:
		_late[0].way.z = move_toward(_late[0].way.z, LATE[0].y + CATCH_UP, delta * 0.5)
	for i in _late.size():
		var runner := _late[i]
		runner.position.x = _x + runner.way.x + sin(_clock * 1.3 + i * 2.0) * 0.14
		runner.position.z = _now + runner.way.z + sin(_clock * 0.9 + i) * 0.30
	for i in _giants.size():
		_step_giant(_giants[i], i, delta)

## Dev duvarın arkasında bekler, kamyonet uzaklaşınca üstünden atlayıp yetişir.
func _step_giant(giant: Runner, i: int, delta: float) -> void:
	if _clock < SHOTS[1] - 0.2 + i * 0.35:
		return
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
	_film()

func _act() -> void:
	var head := _owner_view.global_transform * _owner_view.rig.head_top(0.2)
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
		elif rider.clips.is_idle() and time > 0.9 + i * 0.23 and (i > 0 or absf(time - THROW) > 0.9):
			rider.clips.play(&"laugh" if (i + int(time)) % 3 else &"cheer")
	for i in _giants.size():
		if _giants[i].view.clips.is_idle() and time > SHOTS[-1] and int(time + i) % 7 == 0:
			_giants[i].view.clips.play(&"laugh")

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
	var head := _owner_view.global_transform * _owner_view.rig.head_top(0.12)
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
		_owner_view.dazed(INF)
		DizzyStars.spin(_owner_view.bone_socket(&"Head"), INF)
		Particles.flash(self, head + Vector3.BACK * 0.75, 0.42, Color("fff6d8"))
		_feathers(head + Vector3.BACK * 0.5)
		_pillow.position = head + Vector3.BACK * 0.3
		_pillow_speed = Vector3(1.5, 1.6, 2.4)
		cue.emit(&"hit")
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
		camera.position = Vector3(_x - 5.6, 1.5, z - 4.6 - 1.2 * t)
		camera.look_at(camera.position + Vector3(5.6, 0.35, 0.0))
		camera.fov = 48.0
		_fill.light_energy = 0.35
	elif time < SHOTS[4]:
		var t := time - SHOTS[3]
		camera.position = _owner.position + Vector3(1.5 + t * 0.1, 1.15 + t * 0.12, -2.9 - t * 0.15)
		camera.look_at(_owner.position + Vector3(-0.5, 1.15, 6.0))
	else:
		# Arkadan koşan varsa çerçeve geriye kayar, dev için yukarı büyür.
		var t := time - SHOTS[4]
		var back := 1.6 if _late or _giants else 0.0
		var up := maxf(_tallest - 4.5, 0.0)
		camera.position = Vector3(_x - 5.6 - back * 0.4, 1.3 + sin(t * 0.21) * 0.3, z + 1.0 - back + sin(t * 0.13) * (3.0 - back))
		camera.look_at(Vector3(_x, 1.75 + up * 0.45, z - 0.3 - back))
		camera.fov = 52.0 + back * 2.0 + up * 5.0
		_fill.light_energy = 0.55
