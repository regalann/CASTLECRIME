@tool
class_name Level
extends Node3D
## Bir `LevelLayout` planından şatoyu kurar. Sonuç her makinede aynıdır: eşyaların yerini `night_seed` belirler,
## düğüm adları ve nokta kimlikleri plan sırasından gelir.
## Gezinme haritası arka planda hazırlanır; soygun başlamadan `await level.wait_navigation()` beklenir.
## Sahne tek başına (F6) açılınca deneme oyuncusu, ışık ve etiketler eklenir.

## Yürünebilir alan haritaya girdi; bundan önce sorulan yollar boş veya yanlıştır.
signal navigation_ready

const NAV_RADIUS := 0.5
const NAV_HEIGHT := 2.0         # sahip; alçak geçitlere giremez
const SLOPE_STEP := 0.25
const BOUNDS_HEIGHT := 12.0      # çitin ardındaki görünmez duvar
## Kapı kanatlarını `etkilesim` takar; modellerdeki kanat silinir, açıklık boş kalır.
const DOOR_LEAVES: Array[String] = ["wall_doorway_door", "cell_door"]

@export var layout_script: GDScript
@export var show_ceilings := true
## Kaçıncı gün. Eşya değerleri o günün ganimetine göre ölçeklenir; sahneyi ağaca eklemeden önce yazılır.
@export_range(1, 100) var day := 1
## Rafların ve tabloların yüksekliği bu kadar kişiye göredir; sahneyi ağaca eklemeden önce yazılır.
@export_range(1, 5) var players := 2
## Gecenin sayısı: eşyalar buna göre yer değiştirir. 0 ise plandaki yerlerinde durur; sahneyi ağaca eklemeden önce yazılır.
@export var night_seed := 0

var layout: LevelLayout
var nav_region: NavigationRegion3D
var _navigation_is_ready := false
var _markers: Dictionary[LevelMarker.Kind, Array] = {}
var _models: Dictionary[LevelLayout.Piece, Node3D] = {}
var _doors: Dictionary[LevelLayout.Opening, Node3D] = {}
var _roots: Dictionary[StringName, Node3D] = {}

func _ready() -> void:
	build()
	if not Engine.is_editor_hint():
		EventBus.crew_size_changed.connect(fit_players)
	if not Engine.is_editor_hint() and get_tree().current_scene == self:
		add_child(preload("res://levels/dev/preview.gd").new())

## Türe göre noktalar, kimlik sırasıyla.
func markers(kind: LevelMarker.Kind) -> Array[LevelMarker]:
	var out: Array[LevelMarker] = []
	out.assign(_markers.get(kind, []))
	return out

## Etiketi `tag` olan engeller, kollar veya çareler.
func tagged(kind: LevelMarker.Kind, tag: StringName) -> Array[LevelMarker]:
	return markers(kind).filter(func(m: LevelMarker) -> bool: return m.tag == tag)

## Gecenin gözdesi olan eşyanın etiketi; yoksa boş.
func star() -> StringName:
	for m in markers(LevelMarker.Kind.LOOT):
		if m.star:
			return m.tag
	return &""

## Noktanın içinde olduğu oda; dışarıdaysa boş.
func room_at(pos: Vector3) -> StringName:
	return layout.room_at(to_local(pos))

func build() -> void:
	for child in get_children():
		if child.has_meta(&"built"):
			remove_child(child)
			child.queue_free()
	for d: Dictionary in [_markers, _models, _doors, _roots]:
		d.clear()
	layout = layout_script.new()
	if night_seed != 0:
		layout.shuffle_loot(night_seed)
	layout.fit(players)
	for group: StringName in [&"Floors", &"Ceilings", &"Walls", &"Stairs", &"Furniture", &"Markers"]:
		_roots[group] = Node3D.new()
		_add(_roots[group], group)
	_build_floors()
	_build_walls()
	_build_fences()
	_build_stairs()
	for p in layout.pieces:
		_models[p] = _model(&"Furniture", p.model, p.transform())
	_build_markers()
	_build_extraction()
	_build_driver_door()
	nav_region = NavigationRegion3D.new()
	nav_region.navigation_mesh = bake_navigation(NAV_RADIUS, NAV_HEIGHT)
	_add(nav_region, &"Navigation")
	_link_cell_doors()
	_navigation_is_ready = false
	if not Engine.is_editor_hint():
		_watch_navigation()

## Rafları ve noktalarını yeni oyuncu sayısına göre taşır. Alınmamış eşyaları `etkilesim` noktalarına oturtur.
func fit_players(count: int) -> void:
	count = clampi(count, 1, Tuning.MAX_PLAYERS)
	if count == players:
		return
	players = count
	layout.fit(players)
	for kind: LevelMarker.Kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.TREASURE, LevelMarker.Kind.SAFE]:
		var list := markers(kind)
		for p in layout.points:
			if p.kind == kind:
				list.pop_front().position = p.pos
				if p.piece and p.base > 0.0:
					_models[p.piece].position = p.piece.pos
	EventBus.castle_heights_changed.emit()

## Zindan kapısı, gezinme ağının karelerine göre dar kalır; iki yanını bir bağlantı birleştirir.
func _link_cell_doors() -> void:
	for o in layout.openings:
		if o.edge == LevelLayout.Edge.CELL:
			var across := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(o.yaw)) * 1.2
			var link := NavigationLink3D.new()
			link.start_position = o.pos + across
			link.end_position = o.pos - across
			nav_region.add_child(link)

## Harita hazırsa hemen, değilse hazır olunca döner.
func wait_navigation() -> void:
	if not _navigation_is_ready:
		await navigation_ready

func is_navigation_ready() -> bool:
	return _navigation_is_ready

## Haritadaki en yakın nokta bu bölümün bölgesine aitse, bölge haritaya girmiş ve
## önceki şatonun bölgesi çıkmış demektir.
func _watch_navigation() -> void:
	var region := nav_region
	var probe := to_global(region.navigation_mesh.get_vertices()[0])
	while is_instance_valid(region) and region == nav_region and is_inside_tree():
		var map := region.get_navigation_map()
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_closest_point_owner(map, probe) == region.get_rid():
			_navigation_is_ready = true
			navigation_ready.emit()
			return
		await get_tree().physics_frame

## Verilen ölçüde biri için yürünebilir alan. Kedi gibi küçükler için küçük ölçüyle çağırıp ayrı haritada kullan.
func bake_navigation(radius: float, height: float) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.agent_radius = ceilf(radius / mesh.cell_size) * mesh.cell_size
	mesh.agent_height = ceilf(height / mesh.cell_height) * mesh.cell_height
	mesh.agent_max_climb = SLOPE_STEP
	mesh.agent_max_slope = 50.0
	mesh.edge_max_error = 0.5      # köşeler sadeleşip dolaplara yaslanmasın
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, self)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	return mesh

# ---- Yapı -----------------------------------------------------------------------------

func _build_floors() -> void:
	var half := LevelLayout.CELL / 2.0
	for r in layout.rooms:
		for c in r.cells:
			var at := Vector3(c.x * LevelLayout.CELL + half, r.floor_y(), c.y * LevelLayout.CELL + half)
			_model(&"Floors", r.floor_model, Transform3D(Basis.IDENTITY, at))
			if not r.voids.has(Vector3i(r.level + 1, c.x, c.y)):
				_ceiling(r, at)
		for v in r.voids:
			if not r.voids.has(v + Vector3i(1, 0, 0)) and not layout.opens_to_sky(v):
				_ceiling(r, Vector3(v.y * LevelLayout.CELL + half, v.x * LevelLayout.STOREY, v.z * LevelLayout.CELL + half))

func _ceiling(r: LevelLayout.Room, floor_at: Vector3) -> void:
	if r.open_sky or not show_ceilings:
		return
	_model(&"Ceilings", &"structure/ceiling_wood_large", Transform3D(Basis.IDENTITY, floor_at + Vector3.UP * LevelLayout.CEILING))

func _build_walls() -> void:
	var opening_at: Dictionary[Vector4i, LevelLayout.Opening] = {}
	for o in layout.openings:
		opening_at[o.key] = o
	for key in layout.edges:
		var model := layout.edge_model(key)
		if model.is_empty():
			continue
		var yaw := 90.0 * key.y
		if opening_at.has(key):
			yaw = opening_at[key].yaw
		var node := _model(&"Walls", model, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), layout.edge_position(key)))
		if opening_at.has(key):
			_doors[opening_at[key]] = node
			for leaf in DOOR_LEAVES:
				for found in node.find_children(leaf, "", true, false):
					found.free()
	for corner: Vector3i in _corners():
		var at := Vector3(corner.y, corner.x, corner.z) * Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)
		_model(&"Walls", &"structure/pillar", Transform3D(Basis.IDENTITY, at))

## Üssün avlusu: çit ve ardında, kimse kıra çıkmasın diye görünmez duvar. Yolun ağzında çit yoktur.
func _build_fences() -> void:
	var bounds := StaticBody3D.new()
	for key in layout.edges:
		var edge := layout.edges[key]
		if edge != LevelLayout.Edge.FENCE and edge != LevelLayout.Edge.ROAD:
			continue
		var at := Transform3D(Basis(Vector3.UP, PI / 2.0 * key.y), layout.edge_position(key))
		if edge == LevelLayout.Edge.FENCE:
			for x: float in [-1.0, 1.0]:
				_model(&"Walls", &"decor/fence", at * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
		var shape := BoxShape3D.new()
		shape.size = Vector3(LevelLayout.CELL, BOUNDS_HEIGHT, 0.2)
		var node := CollisionShape3D.new()
		node.shape = shape
		node.transform = at * Transform3D(Basis.IDENTITY, Vector3.UP * BOUNDS_HEIGHT / 2.0)
		bounds.add_child(node)
	if bounds.get_child_count() == 0:
		bounds.free()
		return
	_add(bounds, &"Bounds")

## Duvarların köşe yaptığı veya bittiği yerler: (kat, x, z). Oradaki boşluğu sütun kapatır.
func _corners() -> Array[Vector3i]:
	var ends: Dictionary[Vector3i, Array] = {}
	for key in layout.edges:
		if layout.edges[key] in [LevelLayout.Edge.OPEN, LevelLayout.Edge.RAIL, LevelLayout.Edge.FENCE, LevelLayout.Edge.ROAD]:
			continue
		var from := Vector3i(key.x, key.w, key.z) if key.y == 0 else Vector3i(key.x, key.z, key.w)
		var step := Vector3i(0, 1, 0) if key.y == 0 else Vector3i(0, 0, 1)
		ends.get_or_add(from, []).append(step)
		ends.get_or_add(from + step, []).append(-step)
	var out: Array[Vector3i] = []
	for at in ends:
		var sides: Array = ends[at]
		if sides.size() == 1 or (sides.size() == 2 and sides[0] != -sides[1]):
			out.append(at)
	return out

func _build_stairs() -> void:
	for s in layout.stairs:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(s.yaw)), s.pos)
		_model(&"Stairs", &"structure/stairs_4m", t)
		for side in s.rails:
			_model(&"Stairs", &"structure/stairs_rail_4m", t * Transform3D(Basis.IDENTITY, Vector3(1.43 * side, 0, 0)))

func _model(group: StringName, key: StringName, at: Transform3D) -> Node3D:
	var node := LevelKit.create(key)
	node.transform = at
	node.name = "%s_%03d" % [String(key).get_file(), _roots[group].get_child_count()]
	_roots[group].add_child(node)
	return node

# ---- Noktalar ---------------------------------------------------------------------------

func _build_markers() -> void:
	# Toplam hep günün ganimeti kadardır; plandaki değerler yalnızca paydır. Kasanın payı ayrıdır.
	var locked := layout.points.any(func(p: LevelLayout.Point) -> bool: return p.locked)
	var in_safe := Castles.loot_total(day) * (CastleTuning.SAFE_SHARE if locked else 0.0)
	var outside := Castles.loot_total(day) - in_safe
	var weight := 0
	for p in layout.points:
		if p.kind == LevelMarker.Kind.LOOT:
			weight += layout.loot_weight(p)
	for p in layout.points:
		var m := _marker(p.kind, p.tag, p.room, p.pos, p.yaw)
		m.floor_y = p.floor_y
		m.path = p.path
		m.zone = p.zone
		m.settings = p.settings
		m.model = _models.get(p.piece)
		match p.kind:
			LevelMarker.Kind.LOOT:
				m.value = roundi((in_safe if p.locked else outside * layout.loot_weight(p) / weight) / 5.0) * 5
				m.star = p.star
				m.large = p.tag in LevelLayout.LARGE
				m.fragile = p.tag in LevelLayout.FRAGILE
			LevelMarker.Kind.HIDE:
				m.max_height = Tuning.HIDE_MAX[p.tag]
				# Kapağını, perdesini açan betik modeli noktanın altında arar.
				m.model.reparent(m)
	for o in layout.openings:
		var at := o.pos + Vector3.UP * LevelLayout.FLOOR_TOP
		var m := _marker(LevelMarker.Kind.DOOR, o.tag(), StringName("%s|%s" % [o.a, o.b]), at, o.yaw)
		m.floor_y = at.y
		m.opening = o.size()
		m.model = _doors[o]
		if o.lock:
			m.settings = { "lock": o.lock }

func _marker(kind: LevelMarker.Kind, tag: StringName, room: StringName, at: Vector3, yaw: float) -> LevelMarker:
	var m := LevelMarker.new()
	var list: Array = _markers.get_or_add(kind, [])
	m.kind = kind
	m.id = list.size()
	m.tag = tag
	m.room = room
	m.position = at
	m.rotation_degrees.y = yaw
	m.name = "%s%02d" % [String(LevelMarker.Kind.find_key(kind)).to_pascal_case(), m.id]
	m.add_to_group(LevelMarker.GROUPS[kind])
	list.append(m)
	_roots[&"Markers"].add_child(m)
	return m

func _build_extraction() -> void:
	if not layout.extraction.has_volume():
		return
	var zone := Area3D.new()
	zone.add_to_group(&"level_extraction")
	var shape := BoxShape3D.new()
	shape.size = layout.extraction.size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = layout.extraction.get_center()
	zone.add_child(node)
	_add(zone, &"Extraction")

## +Z yüzü arabadan dışarı bakar.
func _build_driver_door() -> void:
	if layout.driver_door == Vector3.INF:
		return
	var door := Marker3D.new()
	door.add_to_group(&"level_driver_door")
	door.position = layout.driver_door
	door.rotation.y = PI / 2.0
	_add(door, &"DriverDoor")

func _add(node: Node, node_name: StringName) -> void:
	node.name = node_name
	node.set_meta(&"built", true)
	add_child(node)
