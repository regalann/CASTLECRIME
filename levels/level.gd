@tool
class_name Level
extends Node3D
## Bir `LevelLayout` planından gri kutu bölümü kurar. Sonuç her makinede aynıdır:
## rastgelelik yoktur, düğüm adları ve nokta kimlikleri plan sırasından gelir.
## Gezinme haritası arka planda hazırlanır; soygun başlamadan `await level.wait_navigation()` beklenir.
## Sahne tek başına (F6) açılınca deneme oyuncusu, ışık ve etiketler eklenir.

## Yürünebilir alan haritaya girdi; bundan önce sorulan yollar boş veya yanlıştır.
signal navigation_ready

const SKIN := 0.15              # her oda ortak duvarın kendi yarısını kurar
const SLAB := 0.3
const STEP_RISE := 0.2
const BAR_GAP := 0.3
const NAV_RADIUS := 0.5
const NAV_HEIGHT := 2.0         # sahip; alçak geçitlere giremez
const COLORS: Dictionary[LevelLayout.Look, Color] = {
	LevelLayout.Look.FLOOR: Color(0.50, 0.44, 0.38),
	LevelLayout.Look.WALL: Color(0.68, 0.66, 0.62),
	LevelLayout.Look.WOOD: Color(0.52, 0.35, 0.22),
	LevelLayout.Look.STONE: Color(0.46, 0.48, 0.52),
	LevelLayout.Look.STAND: Color(0.80, 0.62, 0.25),
	LevelLayout.Look.HIDE: Color(0.25, 0.55, 0.45),
	LevelLayout.Look.FABRIC: Color(0.62, 0.25, 0.25),
	LevelLayout.Look.GRASS: Color(0.34, 0.45, 0.30),
}

@export var layout_script: GDScript
@export var show_ceilings := true
## Kaçıncı gün. Eşya değerleri o günün hedefiyle birlikte artar; sahneyi ağaca eklemeden önce yazılır.
@export_range(1, 100) var day := 1

var layout: LevelLayout
var nav_region: NavigationRegion3D
var _navigation_is_ready := false
var _markers: Dictionary[LevelMarker.Kind, Array] = {}
var _tools: Dictionary[StringName, Dictionary] = {}
var _bodies: Dictionary[StringName, StaticBody3D] = {}

func _ready() -> void:
	build()
	if not Engine.is_editor_hint() and get_tree().current_scene == self:
		add_child(preload("res://levels/dev/preview.gd").new())

## Türe göre noktalar, kimlik sırasıyla.
func markers(kind: LevelMarker.Kind) -> Array[LevelMarker]:
	var out: Array[LevelMarker] = []
	out.assign(_markers.get(kind, []))
	return out

## Noktanın içinde olduğu oda; dışarıdaysa boş.
func room_at(pos: Vector3) -> StringName:
	var p := to_local(pos)
	for r in layout.rooms:
		if r.rect.has_point(Vector2(p.x, p.z)):
			return r.id
	return &""

func build() -> void:
	for child in get_children():
		if child.has_meta(&"built"):
			remove_child(child)
			child.queue_free()
	_markers.clear()
	_tools.clear()
	_bodies.clear()
	layout = layout_script.new()
	for r in layout.rooms:
		_build_room(r)
	for b in layout.blocks:
		_box(b.room, b.box, b.look)
	for s in layout.stairs:
		_build_stairs(s)
	_commit_meshes()
	_build_markers()
	_build_extraction()
	nav_region = NavigationRegion3D.new()
	nav_region.navigation_mesh = bake_navigation(NAV_RADIUS, NAV_HEIGHT)
	_add(nav_region, "Navigation")
	_navigation_is_ready = false
	if not Engine.is_editor_hint():
		_watch_navigation()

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

## Verilen ölçüde biri için yürünebilir alan. Kedi için küçük ölçüyle çağırıp ayrı haritada kullan.
func bake_navigation(radius: float, height: float) -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.agent_radius = radius
	mesh.agent_height = height
	mesh.agent_max_climb = 0.25
	mesh.agent_max_slope = 45.0
	mesh.edge_max_error = 0.5      # köşeler sadeleşip dolaplara yaslanmasın
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, self)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	return mesh

func _build_room(r: LevelLayout.Room) -> void:
	var body := StaticBody3D.new()
	_add(body, String(r.id).to_pascal_case())
	_bodies[r.id] = body
	_tools[r.id] = {}
	var a := r.rect.position
	var e := r.rect.end
	_box(r.id, AABB(Vector3(a.x, -SLAB, a.y), Vector3(r.rect.size.x, SLAB, r.rect.size.y)), r.floor_look)
	if show_ceilings and not r.open_sky:
		_box(r.id, AABB(Vector3(a.x, r.height, a.y), Vector3(r.rect.size.x, SLAB, r.rect.size.y)), LevelLayout.Look.WALL)
	_wall(r, false, a.y, a.y, a.x, e.x)
	_wall(r, false, e.y, e.y - SKIN, a.x, e.x)
	_wall(r, true, a.x, a.x, a.y + SKIN, e.y - SKIN)
	_wall(r, true, e.x, e.x - SKIN, a.y + SKIN, e.y - SKIN)

## Bir odanın tek kenarı. `line` ortak sınır, `inner` odanın kendi yarısının başladığı yerdir.
func _wall(r: LevelLayout.Room, on_x: bool, line: float, inner: float, from: float, to: float) -> void:
	var height := r.height
	var cuts: Array[LevelLayout.Opening] = []
	for o in layout.openings:
		if (o.a == r.id or o.b == r.id) and o.on_x == on_x and is_equal_approx(o.line, line):
			var pair := StringName("%s|%s" % [o.a, o.b])
			if pair in layout.bars:
				if o.a == r.id:
					_bars(r, o, from, to)
				return
			cuts.append(o)
	# Avlunun şatoya bakan yüzü cephedir, komşu odalar kadar yükselir.
	if r.open_sky:
		for other in layout.rooms:
			if not on_x and is_equal_approx(other.rect.end.y, line):
				height = maxf(height, other.height + SLAB)
	cuts.sort_custom(func(p: LevelLayout.Opening, q: LevelLayout.Opening) -> bool: return p.center < q.center)
	var at := from
	for o in cuts:
		var left := o.center - o.size.x / 2.0
		_panel(r, on_x, inner, at, left, 0.0, height)
		_panel(r, on_x, inner, left, left + o.size.x, o.size.y, height)
		at = left + o.size.x
	_panel(r, on_x, inner, at, to, 0.0, height)

func _panel(r: LevelLayout.Room, on_x: bool, inner: float, from: float, to: float, y0: float, y1: float) -> void:
	if to - from < 0.001 or y1 - y0 < 0.001:
		return
	var box := AABB(Vector3(from, y0, inner), Vector3(to - from, y1 - y0, SKIN))
	if on_x:
		box = AABB(Vector3(inner, y0, from), Vector3(SKIN, y1 - y0, to - from))
	_box(r.id, box, LevelLayout.Look.WALL)

func _bars(r: LevelLayout.Room, o: LevelLayout.Opening, from: float, to: float) -> void:
	var half := o.size.x / 2.0
	var at := from
	while at <= to:
		if absf(at - o.center) >= half:
			_panel_bar(r, o, at, 0.0)
		at += BAR_GAP
	_panel_bar(r, o, o.center - half, 0.0)
	_panel_bar(r, o, o.center + half, 0.0)
	var top := AABB(Vector3(o.line - 0.05, o.size.y, from), Vector3(0.1, r.height - o.size.y, to - from))
	if not o.on_x:
		top = AABB(Vector3(from, o.size.y, o.line - 0.05), Vector3(to - from, r.height - o.size.y, 0.1))
	_box(r.id, top, LevelLayout.Look.STONE)

func _panel_bar(r: LevelLayout.Room, o: LevelLayout.Opening, at: float, y0: float) -> void:
	var center := Vector2(o.line, at) if o.on_x else Vector2(at, o.line)
	_box(r.id, AABB(Vector3(center.x - 0.03, y0, center.y - 0.03), Vector3(0.06, o.size.y, 0.06)), LevelLayout.Look.STONE)

## Görünen basamak, çarpışması eğik düzlem: oyuncu ve sahip takılmadan çıkar.
func _build_stairs(s: LevelLayout.Stairs) -> void:
	var rise := s.to.y - s.from.y
	var run := Vector3(s.to.x - s.from.x, 0, s.to.z - s.from.z)
	var side := run.normalized().cross(Vector3.UP) * s.width / 2.0
	var steps := roundi(rise / STEP_RISE)
	for i in steps:
		var p := s.from + run * (float(i) / steps) - side
		var q := s.from + run * (float(i + 1) / steps) + side
		p.y = 0.0
		q.y = s.from.y + rise * (i + 1) / steps
		var box := AABB(p, Vector3.ZERO).expand(q)
		_mesh(s.room, box, LevelLayout.Look.STONE)
	var points := PackedVector3Array()
	for edge: Vector3 in [side, -side]:
		points.append_array([
			Vector3(s.from.x, 0, s.from.z) + edge, s.from + edge,
			Vector3(s.to.x, 0, s.to.z) + edge, s.to + edge,
		])
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var node := CollisionShape3D.new()
	node.shape = shape
	_bodies[s.room].add_child(node)

func _box(room: StringName, box: AABB, look: LevelLayout.Look) -> void:
	_mesh(room, box, look)
	var shape := BoxShape3D.new()
	shape.size = box.size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = box.get_center()
	_bodies[room].add_child(node)

func _mesh(room: StringName, box: AABB, look: LevelLayout.Look) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box.size
	if not _tools[room].has(look):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[room][look] = tool
	_tools[room][look].append_from(mesh, 0, Transform3D(Basis.IDENTITY, box.get_center()))

## Oda başına tek mesh; her görünüm tek yüzey, çizim sayısı düşük kalır.
func _commit_meshes() -> void:
	var materials: Dictionary[LevelLayout.Look, StandardMaterial3D] = {}
	for look in COLORS:
		var m := StandardMaterial3D.new()
		m.albedo_color = COLORS[look]
		m.roughness = 0.9
		materials[look] = m
	for room in _tools:
		var mesh := ArrayMesh.new()
		for look: LevelLayout.Look in _tools[room]:
			_tools[room][look].commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, materials[look])
		var instance := MeshInstance3D.new()
		instance.name = "Mesh"
		instance.mesh = mesh
		_bodies[room].add_child(instance)
	_tools.clear()

func _build_markers() -> void:
	var root := Node3D.new()
	_add(root, "Markers")
	for p in layout.points:
		var m := _marker(root, p.kind, p.tag, p.room, p.pos)
		m.rotation_degrees.y = p.yaw
		m.value = _value_today(p.value)
		m.large = p.large
		m.fragile = p.fragile
		if p.kind == LevelMarker.Kind.HIDE:
			m.max_height = LevelLayout.HIDE_MAX[p.tag]
	for o in layout.openings:
		var pos := Vector3(o.line, 0, o.center) if o.on_x else Vector3(o.center, 0, o.line)
		var m := _marker(root, LevelMarker.Kind.DOOR, o.tag, StringName("%s|%s" % [o.a, o.b]), pos)
		m.rotation_degrees.y = 90.0 if o.on_x else 0.0
		m.opening = o.size

## Planda yazan değer 1. gün içindir.
func _value_today(base: int) -> int:
	return roundi(base * float(DayRules.quota(day)) / DayRules.quota(1))

func _marker(root: Node3D, kind: LevelMarker.Kind, tag: StringName, room: StringName, pos: Vector3) -> LevelMarker:
	var m := LevelMarker.new()
	var list: Array = _markers.get_or_add(kind, [])
	m.kind = kind
	m.id = list.size()
	m.tag = tag
	m.room = room
	m.position = pos
	m.name = "%s%02d" % [String(LevelMarker.Kind.find_key(kind)).to_pascal_case(), m.id]
	m.add_to_group(LevelMarker.GROUPS[kind])
	list.append(m)
	root.add_child(m)
	return m

func _build_extraction() -> void:
	if not layout.extraction.has_volume():
		return
	var area := Area3D.new()
	area.add_to_group(&"level_extraction")
	var shape := BoxShape3D.new()
	shape.size = layout.extraction.size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = layout.extraction.get_center()
	area.add_child(node)
	_add(area, "Extraction")

func _add(node: Node, node_name: String) -> void:
	node.name = node_name
	node.set_meta(&"built", true)
	add_child(node)
