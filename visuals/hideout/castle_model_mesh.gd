class_name CastleModelMesh
extends RefCounted
## Harita masasındaki küçük şatonun parçaları. Şato asıl planından çizilir: odaların kaç kat olduğu, avlusu ve
## kuleleri aynıdır; kuleler ve mazgallar uzaktan okunsun diye büyütülür. Ölçüler metredir, tabanın üstü y = LAND'dir.

const BOARD := 0.30        # m, tabanın eni
const LAND := 0.022        # m, toprağın masadan yüksekliği
const CASTLE := 0.215      # m, şatonun uzun yanı
const BACK := 0.022        # m, şato tabanın ortasından bu kadar geride durur; önü bekçiye kalır
const TALL := 1.5          # katların enine göre abartısı
const TOWER := 1.45        # kulelerin abartısı
const YARD_WALL := 2.6     # m, planda
const TOOTH := Vector3(1.3, 1.1, 0.9)   # m, planda
const TREES := 11
const WOOD := Color("4a3222")
const RIM := Color("c79a4a")
const STONE := Color("a9a294")
const WATER := Color("2b6f7c")
const SNOW := Color("eef6ff")

var _layout: LevelLayout
var _theme: CastleTheme
var _random := RandomNumberGenerator.new()
var _stone: Color
var _roof: Color
var _scale := 1.0          # plandaki bir metre
var _middle := Vector2.ZERO
var _tops: Dictionary[Vector2i, int] = {}   # kare -> kaç katlı; 0 avlu
var _towers: Array[CastleSkyline.Tower] = []

func _init(layout: LevelLayout, theme: CastleTheme) -> void:
	_layout = layout
	_theme = theme
	_random.seed = theme.id.hash()
	_stone = STONE * theme.stone
	_roof = Color("6b5140") * theme.wood
	if theme.weather == CastleTheme.Weather.SNOW:
		_roof = SNOW
	_towers = CastleSkyline.towers(layout)
	var bounds := Rect2i()
	for level: int in layout.floors:
		for z in layout.floors[level].size():
			for x in layout.floors[level][z].length():
				var room := layout.occupant(level, x, z) if level >= 0 else null
				if room == null:
					continue
				var cell := Vector2i(x, z)
				bounds = bounds.merge(Rect2i(cell, Vector2i.ONE)) if _tops else Rect2i(cell, Vector2i.ONE)
				_tops[cell] = maxi(_tops.get(cell, 0), 0 if CastleWalls.is_outdoors(room) else level + 1)
	_scale = CASTLE / (maxi(bounds.size.x, bounds.size.y) * LevelLayout.CELL)
	_middle = Vector2(bounds.position * 2 + bounds.size) * LevelLayout.CELL / 2.0

## Plandaki noktanın maketteki yeri.
func at(point: Vector3) -> Vector3:
	return Vector3((point.x - _middle.x) * _scale, LAND + point.y * _scale * TALL, (point.z - _middle.y) * _scale - BACK)

## Flamanın direğe bağlandığı yer: büyük kulenin tepesi.
func flag_foot() -> Vector3:
	var tallest: CastleSkyline.Tower = null
	for tower in _towers:
		if tallest == null or _tip(tower).y > _tip(tallest).y:
			tallest = tower
	return _tip(tallest) + Vector3.UP * 0.030 if tallest else at(Vector3(_middle.x, 12.0, _middle.y))

## Kapının önü.
func gate() -> Vector3:
	return at(_gate_face().origin)

## Kamyonetin girdiği kapı, planda: yükleme yerinin güneyindeki dış duvar.
func _gate_face() -> Transform3D:
	var x := _layout.extraction.get_center().x
	var south := 0
	for cell in _tops:
		if cell.x == floori(x / LevelLayout.CELL):
			south = maxi(south, cell.y + 1)
	return Transform3D(Basis.IDENTITY, Vector3(x, 0.0, south * LevelLayout.CELL))

func _tip(tower: CastleSkyline.Tower) -> Vector3:
	return at(tower.at) + Vector3.UP * _tower_size(tower).y

## Kulenin gövdesinin yarıçapı (x) ve külahın tepesinin yüksekliği (y).
func _tower_size(tower: CastleSkyline.Tower) -> Vector2:
	var size: Dictionary = TowerMesh.KEEP if tower.kind == CastleSkyline.Kind.KEEP else TowerMesh.TURRET
	return Vector2(size.radius, size.shaft + size.roof) * _scale * TOWER * CastleSkyline.SCALES[tower.kind]

# ---- Taban --------------------------------------------------------------------------

## Tahta altlık ve üstündeki toprak, deniz ya da kar.
func base() -> ArrayMesh:
	var pen := LowPoly.new()
	pen.slab(_plate(BOARD), 0.0, 0.012, WOOD)
	pen.slab(_plate(BOARD - 0.012), 0.012, LAND - 0.003, WOOD.lightened(0.12))
	var land := _theme.grass
	if _theme.weather == CastleTheme.Weather.SNOW:
		land = SNOW
	elif _theme.outside == CastleTheme.Outside.SEA:
		land = WATER
	pen.slab(_plate(BOARD - 0.026), LAND - 0.003, LAND, land)
	return pen.commit()

## Seçilen şatonun tabanını çeviren çıta.
func rim() -> ArrayMesh:
	var pen := LowPoly.new()
	var outer := _plate(BOARD - 0.004)
	var inner := _plate(BOARD - 0.018)
	for i in outer.size():
		var k := (i + 1) % outer.size()
		pen.slab(PackedVector2Array([outer[i], outer[k], inner[k], inner[i]]), 0.012, 0.0155, Color.WHITE)
	return pen.commit()

## Köşeleri kesik kare.
static func _plate(width: float) -> PackedVector2Array:
	var half := width / 2.0
	var cut := half - 0.028
	return PackedVector2Array([Vector2(-cut, -half), Vector2(cut, -half), Vector2(half, -cut), Vector2(half, cut),
		Vector2(cut, half), Vector2(-cut, half), Vector2(-half, cut), Vector2(-half, -cut)])

func _forest(pen: LowPoly) -> void:
	var leaves := _theme.grass.darkened(0.22)
	if _theme.weather == CastleTheme.Weather.SNOW:
		leaves = Color("8fb4c8")
	var around := Rect2(at(Vector3(_middle.x, 0, _middle.y)).x - CASTLE / 2.0, -CASTLE / 2.0 - BACK, CASTLE, CASTLE).grow(0.006)
	var planted: Array[Vector2] = []
	for i in TREES * 12:
		var spot := Vector2(_random.randf_range(-0.125, 0.125), _random.randf_range(-0.125, 0.125))
		var crowded := planted.any(func(other: Vector2) -> bool: return other.distance_to(spot) < 0.020)
		if planted.size() == TREES or crowded or (around.has_point(spot) and _is_near_castle(spot)) or spot.y > 0.088:
			continue
		planted.append(spot)
		var tall := _random.randf_range(0.026, 0.040)
		pen.place = Transform3D(Basis(Vector3.UP, _random.randf() * TAU), Vector3(spot.x, LAND, spot.y))
		pen.lathe(PackedVector2Array([Vector2(0.0016, tall * 0.4), Vector2(0.0022, 0.0)]), 5, WOOD.lightened(0.15))
		var leaf := leaves.lightened(_random.randf_range(0.0, 0.15))
		pen.lathe(PackedVector2Array([Vector2(0.0, tall), Vector2(tall * 0.20, tall * 0.55), Vector2(0.0, tall * 0.52)]), 6, leaf.lightened(0.12))
		pen.lathe(PackedVector2Array([Vector2(0.0, tall * 0.72), Vector2(tall * 0.27, tall * 0.24), Vector2(0.0, tall * 0.20)]), 6, leaf)
	pen.place = Transform3D.IDENTITY

func _is_near_castle(spot: Vector2) -> bool:
	var plan := Vector2(spot.x, spot.y + BACK) / _scale + _middle
	var cell := Vector2i((plan / LevelLayout.CELL).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			if _tops.has(cell + Vector2i(x, z)):
				return true
	return false

func _waves(pen: LowPoly) -> void:
	for i in 26:
		var spot := Vector2(_random.randf_range(-0.118, 0.118), _random.randf_range(-0.125, 0.125))
		if _is_near_castle(spot):
			continue
		var half := Vector2(_random.randf_range(0.006, 0.012), 0.0)
		pen.strip(spot - half, spot + half, 0.0022, LAND, LAND + 0.0016, WATER.lightened(0.45))

# ---- Şato ---------------------------------------------------------------------------

## Odalar, avlu, duvarlar, kuleler; çevresinde orman ya da dalgalar. Örtünün altındayken çizilmez.
func castle() -> ArrayMesh:
	var pen := LowPoly.new()
	if _theme.outside == CastleTheme.Outside.SEA:
		_waves(pen)
	else:
		_forest(pen)
	_build(pen)
	return pen.commit()

## Çevresi olmadan yalnızca şato.
func keep() -> ArrayMesh:
	var pen := LowPoly.new()
	_build(pen)
	return pen.commit()

func _build(pen: LowPoly) -> void:
	for cell in _tops:
		var top := _tops[cell]
		var roof := _roof.lightened(_random.randf_range(0.0, 0.07)) if top else _theme.grass.lightened(0.10)
		if top == 0 and _theme.weather == CastleTheme.Weather.SNOW:
			roof = SNOW.darkened(0.06)
		var y := top * LevelLayout.STOREY if top else 0.25
		var corners: Array[Vector3] = []
		for corner: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i.ONE, Vector2i(0, 1)]:
			corners.append(at(Vector3(cell.x + corner.x, 0.0, cell.y + corner.y) * LevelLayout.CELL + Vector3.UP * y))
		pen.triangle(corners[0], corners[1], corners[2], roof)
		pen.triangle(corners[0], corners[2], corners[3], roof)
		for side in 4:
			_wall(pen, cell, side)
	for tower in _towers:
		_raise(pen, tower)
	_open_gate(pen)

## Dış duvarın önüne çıkan kapı kulesi: iki ayak, üstünde mazgallı kemer, içinde tahta kapı.
func _open_gate(pen: LowPoly) -> void:
	var face := _gate_face()
	for side: float in [-1.0, 1.0]:
		_block(pen, face.translated_local(Vector3(side * 2.2, 2.4, 0.0)), Vector3(1.5, 4.8, 1.8), _stone.lightened(0.10))
		_block(pen, face.translated_local(Vector3(side * 2.2, 5.2, 0.0)), Vector3(1.1, 0.9, 1.3), _stone.darkened(0.18))
	_block(pen, face.translated_local(Vector3(0.0, 4.0, 0.0)), Vector3(3.2, 1.4, 1.5), _stone.lightened(0.04))
	_quad(pen, face, Vector2(-1.45, 0.0), Vector2(1.45, 3.4), 0.3, WOOD.lightened(0.10))

## Karenin bir yanının dışarı bakan yüzü; +Z dışarıdadır, dibi duvarın ortasındadır.
static func _face(cell: Vector2i, side: int) -> Transform3D:
	var turn := Basis(Vector3.UP, PI / 2.0 * side)
	return Transform3D(turn, Vector3(cell.x + 0.5, 0.0, cell.y + 0.5) * LevelLayout.CELL + turn.z * LevelLayout.CELL / 2.0)

func _beyond(cell: Vector2i, side: int) -> int:
	return _tops.get(cell + [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][side], -1)

func _wall(pen: LowPoly, cell: Vector2i, side: int) -> void:
	var top := _tops[cell]
	var next := _beyond(cell, side)
	if next >= top:
		return
	var high := top * LevelLayout.STOREY if top else YARD_WALL
	var face := _face(cell, side)
	var half := LevelLayout.CELL / 2.0
	var color := _stone.lightened(_random.randf_range(0.0, 0.06))
	if top:
		_quad(pen, face, Vector2(-half, maxi(next, 0) * LevelLayout.STOREY), Vector2(half, high), 0.0, color)
	else:
		_block(pen, face.translated_local(Vector3(0.0, high / 2.0, -0.35)), Vector3(LevelLayout.CELL, high, 0.7), color)
	for i in 2:
		_block(pen, face.translated_local(Vector3((i - 0.5) * half, high + TOOTH.y / 2.0, -TOOTH.z / 2.0)), TOOTH, _stone.darkened(0.18))

## Yüzün üstünde, `out` kadar dışarıda duran düz dikdörtgen; ölçüler planda.
func _quad(pen: LowPoly, face: Transform3D, low: Vector2, high: Vector2, out: float, color: Color) -> void:
	var a := at(face * Vector3(low.x, high.y, out))
	var b := at(face * Vector3(high.x, high.y, out))
	var c := at(face * Vector3(high.x, low.y, out))
	var d := at(face * Vector3(low.x, low.y, out))
	pen.triangle(a, b, c, color)
	pen.triangle(a, c, d, color)

## Altı görünmeyen kutu.
func _block(pen: LowPoly, middle: Transform3D, size: Vector3, color: Color) -> void:
	for side in 4:
		var turn := Transform3D(Basis(Vector3.UP, PI / 2.0 * side), Vector3.ZERO)
		var wide := size.x if side % 2 == 0 else size.z
		var deep := size.z if side % 2 == 0 else size.x
		_quad(pen, middle * turn, Vector2(-wide, -size.y) / 2.0, Vector2(wide, size.y) / 2.0, deep / 2.0, color)
	var up: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		up.append(at(middle * (Vector3(corner.x, 1.0, corner.y) * size / 2.0)))
	pen.triangle(up[0], up[1], up[2], color.lightened(0.08))
	pen.triangle(up[0], up[2], up[3], color.lightened(0.08))

func _raise(pen: LowPoly, tower: CastleSkyline.Tower) -> void:
	var size: Dictionary = TowerMesh.KEEP if tower.kind == CastleSkyline.Kind.KEEP else TowerMesh.TURRET
	var k := _scale * TOWER * CastleSkyline.SCALES[tower.kind]
	pen.place = Transform3D(Basis.IDENTITY, at(tower.at))
	var r: float = size.radius * k
	var shaft: float = size.shaft * k
	var roof: float = size.roof * k
	pen.lathe(PackedVector2Array([Vector2(r, shaft), Vector2(r, -LevelLayout.STOREY * _scale * 0.5)]), 8, _stone.lightened(0.05))
	pen.lathe(PackedVector2Array([Vector2(0.0, shaft), Vector2(r * 1.3, shaft), Vector2(r * 1.2, shaft * 0.82), Vector2(r, shaft * 0.72)]), 8, _stone.darkened(0.12))
	var low := Vector2(r * 1.55, shaft)
	for i in 3:
		var high := Vector2(r * 1.55 * pow(1.0 - (i + 1) / 3.0, 1.2), shaft + roof * (i + 1) / 3.0)
		pen.lathe(PackedVector2Array([high, low]), 8, _theme.roof if i % 2 == 0 else _theme.roof_band)
		low = high
	pen.ball(Vector3(0.0, shaft + roof, 0.0), 0.0022, 5, _theme.thread)
	pen.place = Transform3D.IDENTITY

## Pencerelerin camı; ayrı mesh'tir, seçilen şatonunki yanar.
func panes() -> ArrayMesh:
	var pen := LowPoly.new()
	_random.seed = _theme.id.hash() + 1
	for cell in _tops:
		for side in 4:
			for storey in range(maxi(_beyond(cell, side), 0), _tops[cell]):
				if _random.randf() < 0.55:
					var foot := storey * LevelLayout.STOREY
					_quad(pen, _face(cell, side), Vector2(-0.55, foot + 1.0), Vector2(0.55, foot + 2.7), 0.06, Color.WHITE)
	# Kapının iki yanındaki meşaleler.
	for side: float in [-1.0, 1.0]:
		_quad(pen, _gate_face().translated_local(Vector3(side * 2.2, 0.0, 0.0)), Vector2(-0.35, 2.2), Vector2(0.35, 3.2), 0.96, Color.WHITE)
	for tower in _towers:
		var size := _tower_size(tower)
		for i in 4:
			var turn := Basis(Vector3.UP, TAU * (i * 2 + 0.5) / 8.0 + PI / 2.0)
			var shaft: float = (TowerMesh.KEEP if tower.kind == CastleSkyline.Kind.KEEP else TowerMesh.TURRET).shaft * _scale * TOWER
			var w := size.x * 0.28
			var foot := at(tower.at) + turn.z * (size.x * cos(PI / 8.0) + 0.0003) + Vector3.UP * shaft * 0.38
			var up := Vector3.UP * w * 2.4
			var across := turn.x * w
			pen.triangle(foot - across + up, foot + across + up, foot + across, Color.WHITE)
			pen.triangle(foot - across + up, foot + across, foot - across, Color.WHITE)
	return pen.commit()

# ---- Örtü ---------------------------------------------------------------------------

const WEAVE := 24          # örtünün bir yanındaki kare
const EDGE: Array[float] = [0.168, 0.165, 0.153]   # m, ortadan: eteğin ucu, kenar şeridinin üstü, tabanın kenarı
const HEM_TOP := 0.012     # m, kenar şeridinin masadan yüksekliği
const SETTLE := 40         # kumaşın oturması için geçiş
const SAG := 0.00025       # m, her geçişte ağırlığıyla bu kadar çöker
const TIP := 0.011         # m, kule tepelerinin bezi kaldırdığı yarıçap
const FOLD := 0.004        # m, etekteki kıvrımın derinliği
const CLOTH := Color("3a4f8c")
const HEM := Color("c9b48a")
const PATCH := Color("a4553e")

## Şatonun üstüne atılmış bez: kulelerin ve çatıların üstünde gerilir, kenarları tabandan masaya sarkar.
## `figure`: bekçinin tepesi.
func cover(figure: Vector3) -> ArrayMesh:
	var line := _threads()
	var under := _under(line, figure)
	var heights := under.duplicate()
	for pass_index in SETTLE:
		for z in range(3, WEAVE - 2):
			for x in range(3, WEAVE - 2):
				var i := z * (WEAVE + 1) + x
				var pulled := (heights[i - 1] + heights[i + 1] + heights[i - WEAVE - 1] + heights[i + WEAVE + 1]) / 4.0 - SAG
				heights[i] = maxf(under[i], pulled)
	var points := PackedVector3Array()
	for z in WEAVE + 1:
		for x in WEAVE + 1:
			var spot := Vector2(line[x], line[z])
			var ring := mini(mini(x, WEAVE - x), mini(z, WEAVE - z))
			if ring < 2:
				spot += spot.normalized() * FOLD * sin((spot.x - spot.y) * 150.0) * (1.0 if ring == 0 else 0.6)
			points.append(Vector3(spot.x, heights[z * (WEAVE + 1) + x], spot.y))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for z in WEAVE:
		for x in WEAVE:
			var i := z * (WEAVE + 1) + x
			var edge := x == 0 or z == 0 or x == WEAVE - 1 or z == WEAVE - 1
			var patch := x in [6, 7, 8] and z in [16, 17, 18]
			tool.set_color(HEM if edge else (PATCH if patch else CLOTH))
			for corner: int in [i, i + 1, i + WEAVE + 2, i, i + WEAVE + 2, i + WEAVE + 1]:
				tool.add_vertex(points[corner])
	tool.index()
	tool.generate_normals()
	return tool.commit()

## Dokumanın çizgilerinin ortadan uzaklığı; kenardakiler sıktır.
static func _threads() -> PackedFloat32Array:
	var line := PackedFloat32Array()
	for i in WEAVE + 1:
		var ring := mini(i, WEAVE - i)
		var side := -1.0 if i < WEAVE / 2.0 else 1.0
		line.append(side * EDGE[ring] if ring < 3 else lerpf(-EDGE[2], EDGE[2], float(i - 2) / (WEAVE - 4)))
	return line

## Bezin her düğümünün altında ne kadar yüksek bir şey var.
func _under(line: PackedFloat32Array, figure: Vector3) -> PackedFloat32Array:
	var tips: Array[Vector3] = [figure]
	for tower in _towers:
		tips.append(_tip(tower) + Vector3.UP * 0.002)
	var under := PackedFloat32Array()
	for z in WEAVE + 1:
		for x in WEAVE + 1:
			var ring := mini(mini(x, WEAVE - x), mini(z, WEAVE - z))
			if ring < 2:
				under.append(0.002 if ring == 0 else HEM_TOP)
				continue
			var spot := Vector2(line[x], line[z])
			var high := LAND + 0.004
			var plan := Vector2(spot.x, spot.y + BACK) / _scale + _middle
			var storeys: int = _tops.get(Vector2i((plan / LevelLayout.CELL).floor()), 0)
			if storeys and ring > 2:
				high = at(Vector3.UP * storeys * LevelLayout.STOREY).y + 0.010
			for tip in tips:
				var away := Vector2(tip.x, tip.z).distance_to(spot)
				if away < TIP:
					high = maxf(high, tip.y - away * 0.5)
			under.append(high)
	return under
