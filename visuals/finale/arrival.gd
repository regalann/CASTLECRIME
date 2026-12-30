class_name Arrival
extends FinaleStage
## Bir şatoya ilk geliş: kamyonet yolda yanaşır, farlarını söndürüp sessizce süzülür, tepedekiler "şşş" der. Sonra
## oyuncunun gireceği şatonun içinden iki görüntü gelir: oranın nöbetçisi ve yatağında horlayan sahibi. Perde sahibin
## yüzünde kapanır, oyuncunun gözünde açılır. Yol şatodan +Z'ye gider, kamyonet -Z'ye gelir.

const OUTSIDE := 2.6       # sn, yoldaki görüntü
const GUARD := 1.3         # sn, nöbetçininki
const SLEEPER := 1.6       # sn, sahibinki
const CLOSING := 0.5       # sn, perdenin kapanması
const REVEAL := 0.4        # sn, oyuncunun gözünde açılması
const ROLL := 10.0         # m/sn, geldiği hız
const GLIDE := 3.0         # m/sn, farlar sönünce indiği hız
const SLOWING := 6.0       # m/sn²
const LIGHTS_OUT := 1.15   # sn
const HUSH := 0.75         # sn, eller ağza gider
const WISH := 1.25         # sn, farlar sönünce şatonun üstünden yıldız kayar, fırtınalı gecede arkasında şimşek çakar
const WISH_AT := Vector3(34.0, -14.0, -158.0)   # derece: yerden yüksekliği, solda kaldığı açı, yolunun yönü
const BOLT_AT := Vector3(36.0, 174.0, 0.95)     # `_strike`
const WATCH := Vector3(-3.1, 0.95, 25.0)   # m, kameranın duvara göre yeri
const LOOK := Vector3(0.4, 3.6, 15.0)      # m, baktığı yer; sağ üstte şatonun adı yazar, tepedekiler altında kalır
const RISE := Vector3(0.0, 0.7, -1.6)      # m, kameranın yoldaki görüntü boyunca gittiği yol
const PASSES := 0.35       # sn, kamyonetin burnu kameranın yanından bu anda geçer
const VIEW := 50.0         # derece, şatonun içindeki kameranın açısı
const GROUND := Getaway.GROUND
## Tepeye sığmayan devlerin kamyonete göre yerleri (x, z); arkasından parmak ucunda gelirler.
const GIANTS: Array[Vector2] = [Vector2(2.4, 5.6), Vector2(3.4, 0.6), Vector2(3.0, 10.6), Vector2(4.6, 5.0), Vector2(4.4, 14.0)]
const SNEAK := 0.35        # devlerin çömelmesi

## Oyuncunun içine gireceği şato ve alevleri; `setup`tan önce yazılır. Şato yazılmazsa film yolda biter.
var castle: Level
var lights: CastleLights

var _castle := DistantCastle.new()
var _road: GetawayRoad
var _wall := BrokenWall.new()
var _van := GetawayVan.new()
var _giants: Array[Runner] = []
var _star: ShootingStars   # kaymamış yıldız; kapalı gökte ve kaydıktan sonra null
var _storm := false        # şimşek henüz çakmadı
var _x := 0.0              # yolun ortası
var _gate := 0.0           # duvarın z'si
var _speed := ROLL
var _before := 0.0         # kamyonetin önceki ve son fizik adımındaki z'si
var _now := 0.0
var _z := NAN              # gösterildiği yer
var _cues: Dictionary[StringName, float] = { &"arrive": 0.0, &"shush": HUSH + 0.05 }   # sn, henüz çıkmamış sesler
## Şatonun içindeki görüntüler: CastleShot bulan işlev ve bittiği an (sn). Canlılar gezinir, yerleri sırası gelince aranır.
var _views: Array[Array] = []
var _shot: CastleShot      # ekrandaki
var _shown := 0            # kaçıncı görüntü ekranda; 0 yol
var _eye := Camera3D.new()

func length() -> float:
	return _views[-1][1] if _views else OUTSIDE

func opened() -> float:
	if time >= length():
		return smoothstep(0.0, REVEAL, time - length())
	return minf(super(), 1.0 - smoothstep(length() - CLOSING, length() - 0.05, time))

func middle() -> Vector2:
	if source != Source.WINDOW or _shown < _views.size():
		return super()
	return _eye.unproject_position(_shot.subject()) / window.get_visible_rect().size

func is_over() -> bool:
	return time > length() + REVEAL

func skip() -> void:
	_clock = maxf(_clock, length())
	time = maxf(time, length())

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
	add_child(_wall)
	_wall.position = Vector3(_x, 0.0, _gate)
	_wall.setup(theme, Vector2(_castle.gap_from - _x, _castle.gap_to - _x), [])
	_now = _gate + WATCH.z + Getaway.NOSE + ROLL * PASSES
	_before = _now
	add_child(_van)
	_van.rotation.y = PI
	_van.position = Vector3(_x, GROUND, _now)
	_van.build()
	var aboard: Array[Actor] = []
	for actor in crew:
		if actor.tall > GetawayVan.GIANT:
			_giants.append(_tiptoe(actor, GIANTS[_giants.size()]))
		else:
			aboard.append(actor)
	_van.board(self, aboard)
	if castle:
		_open_window(theme.id)
	if ShootingStars.are_over(theme):
		_star = ShootingStars.new()
		add_child(_star)
	_storm = theme.storm
	_play(0.0)

func _tiptoe(actor: Actor, at: Vector2) -> Runner:
	var giant := Runner.new(actor)
	giant.way = Vector3(at.x, 0.0, at.y)
	giant.position = Vector3(_x + at.x, GROUND, _now + at.y)
	add_child(giant)
	giant.view.crouch = SNEAK
	return giant

func _open_window(id: StringName) -> void:
	window = SubViewport.new()
	window.world_3d = castle.get_world_3d()
	add_child(window)
	window.add_child(_eye)
	_eye.fov = VIEW
	_eye.make_current()
	for view: Array in [[CastleShot.of_guard.bind(castle, id), GUARD], [CastleShot.of_owner.bind(castle), SLEEPER]]:
		if (view[0] as Callable).call():
			_views.append([view[0], length() + float(view[1])])

func _step(delta: float) -> void:
	_before = _now
	if _clock > LIGHTS_OUT:
		_speed = move_toward(_speed, GLIDE, SLOWING * delta)
	_now -= _speed * delta
	for giant in _giants:
		giant.position.z = _now + giant.way.z

func _play(_delta: float) -> void:
	if time >= length():
		if source != Source.PLAYER:
			source = Source.PLAYER
			_light_up(null)
	elif time >= OUTSIDE:
		_peek()
	else:
		_approach()

## Kamyonet kameranın yanından geçip şatoya yanaşır.
func _approach() -> void:
	var z := lerpf(_before, _now, Engine.get_physics_interpolation_fraction())
	if not is_nan(_z):
		_van.roll(_z - z)
	_z = z
	_van.position.z = z
	_road.follow(z - _road.position.z)
	if time > LIGHTS_OUT:
		_van.lights.coast()
		_van.sneaking = true
	if _star and time > WISH:
		_star.centre = camera.position
		_star.fly(deg_to_rad(WISH_AT.x), deg_to_rad(WISH_AT.y), deg_to_rad(WISH_AT.z))
		_star = null
	if _storm and time > WISH:
		_strike(BOLT_AT)
		_storm = false
	for what: StringName in _cues.keys():
		if time >= _cues[what]:
			_cues.erase(what)
			cue.emit(what)
	var gate := Vector3(_x, 0.0, _gate)
	camera.position = gate + WATCH + RISE * (time / OUTSIDE)
	camera.look_at(gate + LOOK)
	camera.fov = 58.0
	for i in _van.riders.size():
		var rider := _van.riders[i]
		var facing_us := i != 1   # şoförün tepesindeki şatoya bakar
		rider.target = camera.global_position if facing_us else Vector3(_x, 5.0, _gate)
		rider.hush = smoothstep(HUSH, HUSH + 0.25, time - i * 0.12) if facing_us else 0.0

## Şatonun içi.
func _peek() -> void:
	source = Source.WINDOW
	while _shown == 0 or time >= _views[_shown - 1][1]:
		_shown += 1
		_shot = (_views[_shown - 1][0] as Callable).call()
		_shot.place(_eye, 0.0)
		_light_up(_eye)
		cue.emit(&"snore" if _shown == _views.size() else &"peek")
	var from: float = _views[_shown - 2][1] if _shown > 1 else OUTSIDE
	_shot.place(_eye, inverse_lerp(from, _views[_shown - 1][1], time))

func _light_up(eye: Camera3D) -> void:
	if lights:
		lights.cut_to(eye)
