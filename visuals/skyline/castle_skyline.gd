class_name CastleSkyline
extends Node3D
## Şatonun göğe çizilen yüzü: duvarların üstünde mazgal dişleri, köşelerde külahlı kuleler, çatının ortasında büyük
## kule, tepelerinde dalgalanan flamalar. Yerlerini plandan bulur, plana konmaz. Hepsi en üst katın tavanından
## yukarıdadır: odadan görünmez, kimseye çarpmaz.

const MERLON := Vector3(1.0, 0.8, 0.5)    # m
const POST := Vector3(1.04, 1.0, 1.04)    # m, duvarların birleştiği köşedeki diş
const TURRETS := 5                        # şatonun köşelerinde en çok
const APART := 9.0                        # m, iki kulenin arası en az
const ROOF := 0.22                        # m, çatı tahtaları duvarın tepesinden bu kadar aşağıda
const SMOKE := Color(0.78, 0.80, 0.90, 0.30)
## Uyanan sahibin yaktığı pencereler bu ışıkla parlar.
const GLOW := 2.2
## Rüzgârın estiği yön; bütün flamalar oraya uçuşur.
const WIND := Vector3(0.94, 0.0, -0.34)

enum Kind { TURRET, KEEP, WATCH }
## Kulenin boyu, türüne göre.
const SCALES: Dictionary[Kind, float] = { Kind.TURRET: 1.0, Kind.KEEP: 1.0, Kind.WATCH: 0.82 }

class Tower:
	var kind: Kind
	## Tabanının ortası, duvarın tepesinde.
	var at: Vector3
	## Altındaki taş konsolun çeyrekleri (0: +X+Z, sonra saat yönünde 90'ar derece). Odanın köşesine
	## girecek çeyrek konmaz.
	var brackets: Array[int] = []

## 0: ev uykuda, 1: sahip kovalıyor. Uyuyan pencerelerin de ışığı yanar.
var alarm := 0.0:
	set(value):
		alarm = value
		_shine()
## Elektrik kesilince pencereler söner.
var power := 1.0:
	set(value):
		power = value
		_shine()

var _theme: CastleTheme
var _awake: StandardMaterial3D
var _asleep: StandardMaterial3D

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_theme = theme
	_awake = _glass()
	_asleep = _glass()
	_shine()
	var stone := CastlePaint.material(theme, TowerMesh.atlas())
	var standing := towers(layout)
	var teeth := battlements(layout, standing)
	_repeat(TowerMesh.block(), teeth, stone)
	if theme.weather == CastleTheme.Weather.SNOW:
		_repeat(TowerMesh.snow_cap(), teeth, _paint())
	var stacks: Array[Transform3D] = []
	for spot in chimneys(layout, standing):
		stacks.append(Transform3D(Basis.IDENTITY, spot))
		add_child(smoke(spot + Vector3.UP * TowerMesh.CHIMNEY.y))
	_repeat(TowerMesh.chimney(), stacks, stone)
	_raise_towers(standing, stone)

func _raise_towers(standing: Array[Tower], stone: Material) -> void:
	var flags: Array[Transform3D] = []
	var brackets: Array[Transform3D] = []
	for keep: bool in [false, true]:
		var spots: Array[Transform3D] = []
		for tower in standing:
			if (tower.kind == Kind.KEEP) != keep:
				continue
			var size := Vector3.ONE * SCALES[tower.kind]
			# Aynı kalıptan çıkan kuleler birbirine benzemesin diye her biri başka yöne döner.
			var turn := TAU / TowerMesh.SIDES * (absi(roundi(tower.at.x * 3.0 + tower.at.z)) % TowerMesh.SIDES)
			spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(size), tower.at))
			var pole := spots[-1] * TowerMesh.flag_foot(keep)
			flags.append(Transform3D(Basis.looking_at(WIND.cross(Vector3.UP)).scaled(Vector3.ONE * (1.5 if keep else 0.85)), pole))
			for quarter in tower.brackets:
				brackets.append(Transform3D(Basis(Vector3.UP, -PI / 2.0 * quarter).scaled(size), tower.at))
		_repeat(TowerMesh.build(_theme, keep, [stone, _paint(), _awake, _asleep]), spots)
	_repeat(TowerMesh.bracket(), brackets, stone)
	_repeat(TowerMesh.flag(), flags, bunting(_theme))

## Şatonun armasını taşıyan, rüzgârda dalgalanan bez.
static func bunting(theme: CastleTheme) -> ShaderMaterial:
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("pennant.gdshader")
	cloth.set_shader_parameter(&"cloth", theme.cloth)
	cloth.set_shader_parameter(&"thread", theme.thread)
	cloth.set_shader_parameter(&"emblem", load("res://visuals/materials/emblems/%s.svg" % theme.emblem))
	return cloth

func _repeat(mesh: Mesh, spots: Array[Transform3D], paint: Material = null) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = spots.size()
	for i in spots.size():
		node.multimesh.set_instance_transform(i, spots[i])
	node.material_override = paint
	node.layers = CastlePaint.OUTER_LAYER
	add_child(node)

## Yükseldikçe rüzgârla yana yatan baca dumanı.
static func smoke(at: Vector3) -> GPUParticles3D:
	var p := Particles.smoke(14, 6.0, 1.9, SMOKE)
	p.process_material = Particles.keep([&"chimney"], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material
		m.direction = Vector3.UP
		m.spread = 7.0
		m.initial_velocity_min = 0.8
		m.initial_velocity_max = 1.1
		m.gravity = WIND * 0.16
		return m)
	p.preprocess = 6.0
	p.position = at
	return p

func _paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	m.metallic_specular = 0.2
	return m

func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("1b2036")
	m.emission_enabled = true
	return m

func _shine() -> void:
	if _awake == null:
		return
	var light := _theme.flame.lerp(_theme.alarm, alarm * 0.8)
	_awake.emission = light
	_awake.emission_energy_multiplier = GLOW * power
	_asleep.emission = light
	_asleep.emission_energy_multiplier = GLOW * alarm * power

# ---- Plan -------------------------------------------------------------------------

static func _is_roofed(layout: LevelLayout, level: int, cell: Vector2i) -> bool:
	return not CastleWalls.is_outdoors(layout.occupant(level, cell.x, cell.y))

## Üstü gökyüzü olan duvarlar: kenar -> dışarı bakan yanı (0 veya 1); iki yanı da avluysa -1.
static func rims(layout: LevelLayout) -> Dictionary[Vector4i, int]:
	var out: Dictionary[Vector4i, int] = {}
	for key in layout.edges:
		if key.x < 0 or layout.edges[key] in CastleWalls.SEE_THROUGH or layout.edges.has(key + Vector4i(1, 0, 0, 0)):
			continue
		var cells := layout.edge_cells(key)
		if cells.any(func(c: Vector2i) -> bool: return layout.occupant(key.x + 1, c.x, c.y) != null):
			continue
		var roofed: Array[bool] = [_is_roofed(layout, key.x, cells[0]), _is_roofed(layout, key.x, cells[1])]
		if roofed[0] and roofed[1]:
			continue
		if roofed[0] or roofed[1]:
			out[key] = roofed.find(false)
		else:
			out[key] = layout.edge_rooms(key).find(null)
	return out

## Duvar tepelerinin köşe noktaları (kat, x, z) -> orada birleşen duvarlar.
static func _joints(top_walls: Dictionary[Vector4i, int]) -> Dictionary[Vector3i, Array]:
	var out: Dictionary[Vector3i, Array] = {}
	for key in top_walls:
		for i in 2:
			var joint := Vector3i(key.x, key.w + i, key.z) if key.y == 0 else Vector3i(key.x, key.z, key.w + i)
			if not out.has(joint):
				out[joint] = []
			out[joint].append(key)
	return out

static func _is_corner(walls: Array) -> bool:
	return walls.any(func(key: Vector4i) -> bool: return key.y != walls[0].y)

## Köşenin çevresindeki dört kare; sırası konsol çeyreklerininki gibi +X+Z'den başlar, saat yönünde döner.
static func _around(joint: Vector3i) -> Array[Vector2i]:
	var at := Vector2i(joint.y, joint.z)
	return [at, at + Vector2i(-1, 0), at + Vector2i(-1, -1), at + Vector2i(0, -1)]

## Köşenin üstünde bir kat daha duvar veya oda var mı?
static func _is_buried(layout: LevelLayout, joint: Vector3i) -> bool:
	return _around(joint).any(func(c: Vector2i) -> bool: return layout.occupant(joint.x + 1, c.x, c.y) != null)

static func _point(joint: Vector3i) -> Vector3:
	return Vector3(joint.y * LevelLayout.CELL, (joint.x + 1) * LevelLayout.STOREY, joint.z * LevelLayout.CELL)

## Mazgal dişleri: her duvarın ortasında ve iki ucunda birer tane, kulenin durduğu köşede yok.
## 1 m'lik blok bununla çarpılır.
static func battlements(layout: LevelLayout, standing: Array[Tower]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var top_walls := rims(layout)
	for key in top_walls:
		out.append(_merlon(layout, key, top_walls[key], 0.0))
	var joints := _joints(top_walls)
	for joint in joints:
		var at := _point(joint)
		if _is_buried(layout, joint) or standing.any(func(t: Tower) -> bool: return t.at.distance_to(at) < 0.1):
			continue
		if _is_corner(joints[joint]):
			out.append(Transform3D(Basis.from_scale(POST), at))
		else:
			var key: Vector4i = joints[joint][0]
			var end := joint.y == key.w if key.y == 0 else joint.z == key.w
			out.append(_merlon(layout, key, top_walls[key], -1.0 if end else 1.0))
	return out

## `along`: duvarın hangi ucu; -1 batı veya kuzey, 0 ortası, 1 doğu veya güney.
static func _merlon(layout: LevelLayout, key: Vector4i, outward: int, along: float) -> Transform3D:
	var at := CastleWalls.facing(layout, key, maxi(outward, 0))
	var way := Vector3(LevelLayout.CELL / 2.0 * along, 0, 0) if key.y == 0 else Vector3(0, 0, LevelLayout.CELL / 2.0 * along)
	var out := at.basis.z * (LevelLayout.WALL - MERLON.z / 2.0 if outward >= 0 else 0.0)
	return Transform3D(at.basis * Basis.from_scale(MERLON), at.origin + Vector3.UP * LevelLayout.STOREY + way + out)

## Şöminenin ve ocağın tam üstünde, en üst çatıdan çıkan bacaların dibi.
static func chimneys(layout: LevelLayout, standing: Array[Tower]) -> Array[Vector3]:
	var fires: Array[Vector3] = []
	for p in layout.points:
		if p.kind == LevelMarker.Kind.LIGHT and p.tag == &"fireplace":
			fires.append(p.pos)
	for p in layout.pieces:
		if p.model == &"furniture/kitchen_stove":
			fires.append(p.pos)
	var out: Array[Vector3] = []
	for fire in fires:
		var cell := Vector2i(floori(fire.x / LevelLayout.CELL), floori(fire.z / LevelLayout.CELL))
		var level := floori(fire.y / LevelLayout.STOREY)
		while layout.occupant(level + 1, cell.x, cell.y) != null:
			level += 1
		if not _is_roofed(layout, level, cell):
			continue
		var spot := _chimney_spot(Vector2(fire.x, fire.z), (Vector2(cell) + Vector2.ONE * 0.5) * LevelLayout.CELL, standing)
		if spot != Vector2.INF:
			out.append(Vector3(spot.x, (level + 1) * LevelLayout.STOREY - ROOF, spot.y))
	return out

## Ateşin karesinde, mazgalların ve kulelerin dibine girmeyen, ateşe en yakın yer; yoksa INF.
static func _chimney_spot(fire: Vector2, middle: Vector2, standing: Array[Tower]) -> Vector2:
	var best := Vector2.INF
	for x in range(-1, 2):
		for z in range(-1, 2):
			var spot := middle + Vector2(x, z) * 0.9
			var clear := not standing.any(func(t: Tower) -> bool:
				return Vector2(t.at.x, t.at.z).distance_to(spot) < (3.8 if t.kind == Kind.KEEP else 2.6))
			if clear and spot.distance_to(fire) < best.distance_to(fire):
				best = spot
	return best

## Büyük kule en yüksek çatının içinde durur; öteki kuleler dışa bakan köşelerde, önce yükseklerde.
static func towers(layout: LevelLayout) -> Array[Tower]:
	var out: Array[Tower] = []
	var keep := _keep(layout)
	if keep:
		out.append(keep)
	var corners: Array[Tower] = []
	var joints := _joints(rims(layout))
	for joint in joints:
		if not _is_corner(joints[joint]) or _is_buried(layout, joint):
			continue
		var cells := _around(joint)
		var roofed := cells.filter(func(c: Vector2i) -> bool: return _is_roofed(layout, joint.x, c))
		var yards := cells.filter(func(c: Vector2i) -> bool: return layout.occupant(joint.x, c.x, c.y) != null and c not in roofed)
		var tower := Tower.new()
		tower.at = _point(joint)
		if roofed.size() == 1:
			tower.kind = Kind.TURRET
		elif roofed.is_empty() and yards.size() == 1:
			tower.kind = Kind.WATCH
		else:
			continue
		for quarter in 4:
			if cells[quarter] not in roofed:
				tower.brackets.append(quarter)
		corners.append(tower)
	var yard := _yard(layout)
	corners.sort_custom(func(a: Tower, b: Tower) -> bool:
		return _rank(a, yard) > _rank(b, yard))
	var turrets := 0
	for tower in corners:
		if tower.kind == Kind.TURRET and turrets >= TURRETS:
			continue
		if out.any(func(t: Tower) -> bool: return Vector2(t.at.x - tower.at.x, t.at.z - tower.at.z).length() < APART):
			continue
		out.append(tower)
		turrets += int(tower.kind == Kind.TURRET)
	return out

## Önce yüksek olan, sonra avluya yakın olan.
static func _rank(tower: Tower, yard: Vector2) -> float:
	return tower.at.y * 10.0 - Vector2(tower.at.x, tower.at.z).distance_to(yard)

## En büyük avlunun ortası.
static func _yard(layout: LevelLayout) -> Vector2:
	var best: LevelLayout.Room = null
	for room in layout.rooms:
		if room.open_sky and (best == null or room.cells.size() > best.cells.size()):
			best = room
	return best.rect.get_center() if best else Vector2.ZERO

## Dört yanı da aynı çatı olan köşelerden en yükseği; eşitlerde avlunun ortasından yana 12 m'ye en yakını.
static func _keep(layout: LevelLayout) -> Tower:
	var best: Tower = null
	var closest := 0.0
	var yard := _yard(layout)
	var levels := layout.floors.keys()
	levels.sort()
	levels.reverse()
	for level: int in levels:
		if best or level < 0:
			break
		var rows := layout.floors[level]
		for z in range(1, rows.size()):
			for x in range(1, rows[0].length()):
				var joint := Vector3i(level, x, z)
				if _is_buried(layout, joint) or not _around(joint).all(func(c: Vector2i) -> bool: return _is_roofed(layout, level, c)):
					continue
				var tower := Tower.new()
				tower.kind = Kind.KEEP
				tower.at = _point(joint)
				var off := absf(absf(tower.at.x - yard.x) - 12.0) + absf(tower.at.z - yard.y) * 0.5
				if best == null or off < closest:
					best = tower
					closest = off
	return best
