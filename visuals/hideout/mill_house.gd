class_name MillHouse
extends Node3D
## Üssün dışarıdan görünüşü: kulenin ahşap tepesi ve kubbesi, avluya bakan yüzünde ağır ağır dönen kanatlar, yan evlerin
## kırmızı çatıları, tüten baca. Yerlerini plandan bulur; hepsi duvarların üstünde ya da dışındadır, kimseye çarpmaz.

const MILL := &"mill"
const HUB := 10.0          # m, milin yerden yüksekliği; kanadın ucu avlu kapısının üstünden geçer
const REACH := 1.15        # m, kanatların duvardan uzaklığı
const TURN := 14.0         # sn, bir tur
const GUST := 0.35         # rüzgârın kabarıp dinmesi, turun payı olarak
const WINDOW := Vector2(0.62, 1.0)
const FLAG := 1.5
const CHIMNEY := 1.75      # bacanın abartısı; çatının üstüne çıksın diye

var _sails: MeshInstance3D
var _time := 0.0

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var mill := layout.room_by_id(MILL)
	var top := mill.floor_y() + ceilf(mill.height / LevelLayout.STOREY) * LevelLayout.STOREY
	var middle := mill.rect.get_center()
	var half := mill.rect.size.x / 2.0 + LevelLayout.WALL
	_add(MillMesh.crown(half, theme), Vector3(middle.x, top, middle.y))
	var glass := _glass(theme)
	for k in 4:
		_light_window(Vector3(middle.x, top, middle.y), k, glass)
	_fly(Vector3(middle.x, top + MillMesh.crown_top(), middle.y), theme)
	var front := Vector3(middle.x, mill.floor_y() + HUB, mill.rect.end.y + LevelLayout.WALL)
	_add(MillMesh.bearing(REACH), front)
	_sails = _add(MillMesh.sails(), front + Vector3.BACK * REACH)
	# Kıpırdayan gölge, kapıdaki meşalelerin gölgesini her karede baştan çizdirir; avlunun yarı yükü oydu.
	_sails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for wing in wings(layout):
		var out := Vector2(MillMesh.EAVE + LevelLayout.WALL, MillMesh.EAVE + LevelLayout.WALL)
		if is_equal_approx(wing.rect.position.x, mill.rect.end.x):
			out.x = 0.0
		if is_equal_approx(wing.rect.end.x, mill.rect.position.x):
			out.y = 0.0
		var spot := wing.rect.get_center()
		_add(MillMesh.gable(wing.rect.size, out, theme), Vector3(spot.x, wing_top(wing), spot.y))
	for at in CastleSkyline.chimneys(layout, []):
		var stack := _add(TowerMesh.chimney(), at)
		stack.material_override = CastlePaint.material(theme, TowerMesh.atlas())
		stack.scale.y = CHIMNEY
		add_child(CastleSkyline.smoke(at + Vector3.UP * TowerMesh.CHIMNEY.y * CHIMNEY))

## Kulenin yanındaki evler: üstünde başka oda olmayan, kapalı odalar.
static func wings(layout: LevelLayout) -> Array[LevelLayout.Room]:
	return layout.rooms.filter(func(room: LevelLayout.Room) -> bool:
		var level := roundi(wing_top(room) / LevelLayout.STOREY)
		return room.id != MILL and not CastleWalls.is_outdoors(room) and room.cells.all(func(c: Vector2i) -> bool: return layout.occupant(level, c.x, c.y) == null))

## Odanın duvarlarının tepesi.
static func wing_top(room: LevelLayout.Room) -> float:
	return room.floor_y() + ceilf(room.height / LevelLayout.STOREY) * LevelLayout.STOREY

func _add(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = LowPoly.paint()
	node.layers = CastlePaint.OUTER_LAYER
	node.position = at
	add_child(node)
	return node

static func _glass(theme: CastleTheme) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("1b2036")
	m.emission_enabled = true
	m.emission = theme.flame
	m.emission_energy_multiplier = CastleSkyline.GLOW
	return m

## Ahşap gövdenin dört yüzündeki pencere; güneydeki kanatların ardında kalır.
func _light_window(foot: Vector3, k: int, glass: Material) -> void:
	var turn := Basis(Vector3.UP, PI / 2.0 * k)
	var up := 0.38
	var out := lerpf(MillMesh.DRUM_WIDE.x, MillMesh.DRUM_WIDE.y, up) * cos(PI / MillMesh.SIDES)
	var lean := atan2(MillMesh.DRUM_WIDE.x - MillMesh.DRUM_WIDE.y, MillMesh.DRUM)
	var place := Transform3D(turn, foot + Vector3.UP * (MillMesh.DECK + MillMesh.DRUM * up)) * Transform3D(Basis(Vector3.RIGHT, -lean), Vector3(0.0, 0.0, out))
	var pen := LowPoly.new()
	MillMesh.box(pen, Vector3(-WINDOW.x - 0.12, -WINDOW.y / 2.0 - 0.12, -0.05), Vector3(WINDOW.x + 0.12, WINDOW.y / 2.0 + 0.12, 0.05), MillMesh.BEAM)
	for x: float in [-1.0, 0.0, 1.0]:
		MillMesh.box(pen, Vector3(x * WINDOW.x - 0.05, -WINDOW.y / 2.0, 0.0), Vector3(x * WINDOW.x + 0.05, WINDOW.y / 2.0, 0.10), MillMesh.BEAM)
	var frame := _add(pen.commit(), Vector3.ZERO)
	frame.transform = place
	var pane := QuadMesh.new()
	pane.size = Vector2(WINDOW.x * 2.0, WINDOW.y)
	var light := _add(pane, Vector3.ZERO)
	light.material_override = glass
	light.transform = place.translated_local(Vector3(0.0, 0.0, 0.07))

## Kubbenin tepesinde hırsızların maskeli flaması.
func _fly(foot: Vector3, theme: CastleTheme) -> void:
	var pen := LowPoly.new()
	pen.lathe(PackedVector2Array([Vector2(0.05, 2.6), Vector2(0.07, 0.0)]), 6, MillMesh.BEAM)
	_add(pen.commit(), foot)
	var flag := _add(TowerMesh.flag(), foot + Vector3.UP * 2.6)
	flag.material_override = CastleSkyline.bunting(theme)
	flag.basis = Basis.looking_at(CastleSkyline.WIND.cross(Vector3.UP)).scaled(Vector3.ONE * FLAG)

func _process(delta: float) -> void:
	_time += delta
	if _sails:
		_sails.rotation.z = angle(_time)

## Kanatların `time` saniye sonraki açısı; önden bakınca saat yönünün tersine döner, rüzgârla hızlanıp yavaşlar.
static func angle(time: float) -> float:
	return fposmod(TAU / TURN * (time + GUST * TURN / TAU * sin(time * TAU / TURN / 1.7)), TAU)
