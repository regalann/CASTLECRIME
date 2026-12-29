class_name NightWatch
extends FinaleStage
## Ana menünün arkası: kamyonet yolun kenarında, ekip tepesinde, karşı tepede ışıkları yanan bir şato. Arada biri
## ötekine boy verir. Başlığın arkasına sakin bir gök, kelimelerin arkasına koyu bir çayır düşer.

const GROUND := Getaway.GROUND
const EYE := Vector3(-6.05, 1.6, -11.9)  # m, kameranın yeri; kamyonet başlangıç noktasındadır, önü +Z
const LOOK := Vector3(-4.35, 2.61, 0.0)
const VIEW := 50.0         # derece, 16:9 ekranda; daha dar ekranda en aynı kalır
const WIDE := 16.0 / 9.0
const ROAD := -30.0        # m, yolun ilk parçasının yeri; sokak feneri kamyonetin ilerisine düşsün
const CASTLE := Vector3(-50.0, 5.7, 96.0)   # m
const CASTLE_SIZE := 26.0  # m, uzun yanı
const CASTLE_TALL := 17.5  # m, kulesi bundan uzun olan küçülür, başlığa değmez
const CASTLE_TURN := PI + 0.4
const HILL := Vector2(32.0, 6.5)        # m, tepenin yarı eni ve boyu
const FILL := 0.55
const WATER := 1 << 1      # yalnız denizin göründüğü ışık katmanı
const SETTLE := 12         # adım, ilk karede herkes yerine oturmuş olsun
const TURN := 6.5          # sn, iki boy verişin arası
const GIVING := 2.8        # sn
const RATE := 0.36         # m/sn
const SHORTEST := 0.8      # m, bundan kısa kalacak olan vermez
const TALLEST := 2.6
const TALLEST_UP := 1.5    # m, tavanda ayakta duran bundan uzarsa başlığa girer
## Yüzü kameraya dönük yerler: arka kapının üstünde iki, yolun yanında iki kişi.
const SEATING: Array[Transform3D] = [
	GetawayVan.SEATS[2],
	GetawayVan.SEATS[0],
	Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(-0.88, GetawayVan.ROOF, -0.9)),
	Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(-0.88, GetawayVan.ROOF, 0.2)),
]

var day := 1

var _van := GetawayVan.new()
var _castle: Node3D
var _hose: HeightHose
var _giver: VanRider
var _receiver: VanRider
var _turn := 0
var _random := RandomNumberGenerator.new()

func opened() -> float:
	return 1.0

func setup(_layout: LevelLayout, theme: CastleTheme, crew: Array[Actor]) -> void:
	air.use_theme(theme)
	var at_sea := theme.outside == CastleTheme.Outside.SEA
	air.moon.rotation_degrees = Vector3(-7.0, -21.0, 0.0)
	air.moon.light_specular = 0.0   # ay karşıdadır, kamyonetin camında patlamasın
	var road: GetawayRoad = GetawayPier.new() if at_sea else OpenRoad.new()
	add_child(road)
	road.setup(theme)
	road.position.z = ROAD
	road.follow(-ROAD)
	if at_sea:
		_shine_on(road._ground)
	add_child(_van)
	_van.build()
	_van.running = false
	_van.lights.wait()
	_van.position.y = GROUND
	_van.board(self, crew, null, SEATING)
	_raise_castle(theme)
	var fill := DirectionalLight3D.new()
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	fill.light_color = theme.moonlight
	fill.light_energy = FILL
	fill.light_specular = 0.0
	fill.rotation_degrees = Vector3(-20.0, 200.0, 0.0)
	add_child(fill)
	for i in SETTLE:
		for rider in _van.riders:
			rider._physics_process(1.0 / 30.0)
			rider._process(1.0 / 30.0)
	_play(0.0)

## Ayın sudaki yolu: yalnız denizi gören, neredeyse yalnız parıltısı olan ikinci bir ışık.
func _shine_on(sea: MeshInstance3D) -> void:
	sea.layers |= WATER
	var shine := DirectionalLight3D.new()
	shine.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	shine.light_color = air.moon.light_color
	shine.light_cull_mask = WATER
	shine.light_energy = air.moon.light_energy * 0.1
	shine.light_specular = 8.0
	shine.rotation = air.moon.rotation
	add_child(shine)

func _raise_castle(theme: CastleTheme) -> void:
	var pen := LowPoly.new()
	var line := PackedVector2Array()
	for i in 7:
		line.append(Vector2(HILL.x * i / 6.0, HILL.y * (0.5 + 0.5 * cos(PI * i / 6.0))))
	pen.lathe(line, 18, theme.grass.darkened(0.30))
	var hill := MeshInstance3D.new()
	hill.mesh = pen.commit()
	hill.material_override = LowPoly.earth()
	hill.position = Vector3(CASTLE.x, GROUND - 0.05, CASTLE.z)
	add_child(hill)
	_castle = CastleModel.from_afar(day, CASTLE_SIZE)
	_castle.position = CASTLE + Vector3.UP * GROUND
	_castle.rotation.y = CASTLE_TURN
	var keep: MeshInstance3D = _castle.get_child(0)
	_castle.scale *= minf(CASTLE_TALL / (keep.transform * keep.get_aabb()).end.y, 1.0)
	add_child(_castle)

func _step(delta: float) -> void:
	var turn := int(_clock / TURN)
	if turn != _turn:
		_turn = turn
		_begin()
	if _hose == null:
		return
	var given := minf(RATE * delta, minf(_giver.tall - SHORTEST, _room(_receiver)))
	if given <= 0.0 or fmod(_clock, TURN) > GIVING:
		_finish()
		return
	_giver.resize(_giver.tall - given)
	_receiver.resize(_receiver.tall + given)

## Daha uzayabileceği boy (m).
func _room(rider: VanRider) -> float:
	return (TALLEST_UP if rider.standing else TALLEST) - rider.tall

## En uzun iki kişiden biri, uzayacak yeri en çok olan iki kişiden birine verir.
func _begin() -> void:
	var line := _van.riders.duplicate()
	line.sort_custom(func(a: VanRider, b: VanRider) -> bool: return a.tall > b.tall)
	_giver = line[_random.randi() % 2]
	line.erase(_giver)
	line.sort_custom(func(a: VanRider, b: VanRider) -> bool: return _room(a) > _room(b))
	_receiver = line[_random.randi() % 2]
	_hose = HeightHose.between(_giver.get_parent() as Node3D, _receiver.get_parent() as Node3D)
	add_child(_hose)

func _finish() -> void:
	_hose.stop()
	_hose = null
	_receiver.clips.play(&"cheer")
	for rider in _van.riders:
		if rider != _receiver and rider != _giver and rider.clips.is_idle():
			rider.clips.play(&"laugh")

func _play(_delta: float) -> void:
	# Sırası gelen şatoya bakar, ötekiler önüne.
	var looker := int(time / 3.7) % maxi(_van.riders.size(), 1)
	for i in _van.riders.size():
		_van.riders[i].target = CASTLE + Vector3.UP * 6.0 if i == looker and time > 3.7 else Vector3.INF
	camera.position = EYE + Vector3(sin(time * 0.21) * 0.14, sin(time * 0.33) * 0.05, 0.0)
	camera.look_at(LOOK)
	var shape := camera.get_viewport().get_visible_rect().size if camera.is_inside_tree() else Vector2(WIDE, 1.0)
	var narrow := shape.x / shape.y < WIDE
	camera.keep_aspect = Camera3D.KEEP_WIDTH if narrow else Camera3D.KEEP_HEIGHT
	camera.fov = rad_to_deg(atan(tan(deg_to_rad(VIEW * 0.5)) * WIDE)) * 2.0 if narrow else VIEW

## Karşıdaki şatonun önü açıktır: ağaçlar kamyonetin öte yanındadır. Kelimelerin arkasına çiçek düşmez.
class OpenRoad extends GetawayRoad:
	const NEAR := 2        # parça; kameranın önündekiler

	func _trees() -> Array[Transform3D]:
		return super().filter(func(at: Transform3D) -> bool: return at.origin.x > 0.0)

	func _tufts(count: int) -> Array[Transform3D]:
		var bare := count == BLOOMS and _parts.size() <= NEAR
		return super(count).filter(func(at: Transform3D) -> bool: return not bare or at.origin.x > 0.0)
