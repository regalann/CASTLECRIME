class_name NightDrive
extends FinaleStage
## "Yoldayız": üsten çıkıldı, şato kuruluyor. Kamyonet gece yolunda gider, ekip tepesindedir; yolun iki yanı gidilen
## şatonundur. Süresi yoktur, soygun başlayana kadar sürer. Şato kurulurken oyun donar ve ekranda ilk karelerden biri
## kalır: sahne perdesiz açılır, ilk karesinde de tamamdır. Yazı arayüzündür, ekranın altında durur.

const SPEED := 9.0         # m/sn
const START := GetawayRoad.PART * 2.6   # m, yolun arkasında da ağaç olsun
const GROUND := Getaway.GROUND
const EYE := Vector3(-5.3, 1.35, 4.3)   # m, kameranın kamyonete göre yeri
const LOOK := Vector3(0.1, 1.62, 0.1)   # m, baktığı yer; altta yazıya yol kalır
const VIEW := 50.0         # derece
const TALLER := 5.0        # derece, sığmayan devin her metresi için
const RUN_UP := 12         # adım; ilk karede kamyonet çoktan yoldadır, herkes yerine oturmuştur
const RUN_UP_STEP := 1.0 / 30.0   # sn
const BUMPS := 1.15        # sn, iki tümsek arası
const FILL := 0.55         # ay arkada kalır, yüzleri kameranın yanından gelen ışık seçtirir
const DUST := Color(0.40, 0.37, 0.40, 0.20)
## Önce kameranın yüzünü gördüğü yerler dolar: şoförün tepesi, yan, arka. Yandaki, arkadakilerin önünü kapatmayacak
## kadar öndedir.
const SEATING: Array[Transform3D] = [
	GetawayVan.SEATS[1],
	Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(-0.88, GetawayVan.ROOF, -0.1)),
	GetawayVan.SEATS[0],
	GetawayVan.SEATS[2],
]
## Tepeye sığmayan devlerin kamyonete göre yerleri (x, z); yanından koşarlar.
const GIANTS: Array[Vector2] = [Vector2(2.6, -2.6), Vector2(3.4, 1.4), Vector2(3.0, -6.6), Vector2(4.6, -1.0), Vector2(4.6, -9.6)]

var _road: GetawayRoad
var _van := GetawayVan.new()
var _giants: Array[Runner] = []
var _before := START       # kamyonetin önceki ve son fizik adımındaki z'si
var _now := START
var _z := START            # gösterildiği yer
var _bumped := 0
var _started := false
var _up := 0.0             # m, en uzun devin çerçeveden taşan boyu

func opened() -> float:
	return 1.0

func setup(_layout: LevelLayout, theme: CastleTheme, crew: Array[Actor]) -> void:
	air.use_theme(theme)
	air.moon.rotation_degrees = Vector3(-17.0, 146.0, 0.0)
	_road = GetawayPier.new() if theme.outside == CastleTheme.Outside.SEA else GetawayRoad.new()
	add_child(_road)
	_road.setup(theme)
	add_child(_van)
	_van.build()
	_van.running = true
	_van.position = Vector3(0.0, GROUND, START)
	var aboard: Array[Actor] = []
	for actor in crew:
		if actor.tall > GetawayVan.GIANT:
			_giants.append(_run(actor, GIANTS[_giants.size()]))
			_up = maxf(_up, actor.tall - 4.0)
		else:
			aboard.append(actor)
	_van.board(self, aboard, null, SEATING)
	var fill := DirectionalLight3D.new()
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	fill.light_color = theme.moonlight
	fill.light_energy = FILL
	fill.light_specular = 0.0
	fill.rotation_degrees = Vector3(-24.0, -62.0, 0.0)
	add_child(fill)
	var views := _van.riders.duplicate()
	for giant in _giants:
		views.append(giant.view)
	for i in RUN_UP:
		_step(RUN_UP_STEP)
		_van.position.z = _now
		for view in views:
			view._physics_process(RUN_UP_STEP)
			view._process(RUN_UP_STEP)
	_play(0.0)

func _run(actor: Actor, at: Vector2) -> Runner:
	var runner := Runner.new(actor)
	runner.way = Vector3(at.x, 0.0, at.y)
	runner.position = Vector3(at.x, GROUND, _now + at.y)
	runner.rotation.y = PI
	add_child(runner)
	return runner

func _step(delta: float) -> void:
	_before = _now
	_now += SPEED * delta
	for i in _giants.size():
		_giants[i].position.z = _now + _giants[i].way.z + sin(_clock * 0.9 + i) * 0.35

func _play(_delta: float) -> void:
	var z := lerpf(_before, _now, Engine.get_physics_interpolation_fraction())
	_van.roll(z - _z)
	_z = z
	_van.position.z = z
	_road.follow(z)
	if not _started and time > 0.0:
		_started = true
		cue.emit(&"drive")
	if time > (_bumped + 0.6) * BUMPS:
		_bumped += 1
		_van.thump(Vector3(0.0, 0.0, 0.7 if _bumped % 2 else -0.7), 0.55)
	for i in _van.riders.size():
		var rider := _van.riders[i]
		if rider.clips.is_idle() and time > 0.8 + i * 0.35:
			rider.clips.play(&"laugh" if (i + int(time)) % 3 else &"cheer")
	camera.position = Vector3(0.0, 0.0, z) + EYE + Vector3(-_up * 0.5, 0.0, sin(time * 0.35) * 0.5)
	camera.look_at(Vector3(0.0, 0.0, z) + LOOK + Vector3.UP * _up * 0.35)
	camera.fov = VIEW + _up * TALLER
