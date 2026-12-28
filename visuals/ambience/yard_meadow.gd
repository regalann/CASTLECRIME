class_name YardMeadow
extends Node3D
## Avlunun ve bahçenin yeri: kapılardan kamyonete çiğnenmiş patikalar, duvar diplerinde ot, şatoya özgü çiçek öbekleri;
## karlı şatoda ot yerine duvar diplerine yığılmış kar. Çarpışmaları yoktur; geçenin ayağının dibinde otlar yatar.
## Yerlerini plandan bulur, plana konmaz.

const GROUND := 0.02           # m, çim modelinin üst yüzü
const PATH := 1.3              # m, patikanın eni; alçak geçidinki yarısı kadardır
const STEP := 0.7              # m, patikanın bir parçası
const FEET := 5                # gölgelendiricideki dizinin boyu
const DIRT := Color("665744")
const CLUMP := Vector2i(4, 9)  # bir öbekteki çiçek

var _paint := ShaderMaterial.new()

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_paint.shader = preload("../materials/meadow.gdshader")
	_paint.set_shader_parameter(&"grass", theme.grass)
	_paint.set_shader_parameter(&"glow", theme.bloom_glow)
	var random := RandomNumberGenerator.new()
	random.seed = layout.rooms.size() * 101 + int(theme.grass.h * 1000.0)
	var snowy := theme.weather == CastleTheme.Weather.SNOW
	var grown: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	for yard in yards(layout):
		var roads := paths(layout, yard)
		if yard.floor_model == LevelLayout.GRASS:
			_lay(roads, theme, random)
			grown.append_array(tufts(layout, yard, roads, random))
		elif snowy:
			grown.append_array(drifts(layout, yard, random))
		blooms.append_array(flowers(layout, yard, roads, random))
	_plant(MeadowMesh.drift() if snowy else MeadowMesh.tuft(), grown, [Color("f2f9ff")])
	_plant(MeadowMesh.bloom(theme.bloom), blooms, theme.petals)

func _plant(mesh: Mesh, spots: Array[Transform3D], colors: Array[Color]) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = spots.size()
	for i in spots.size():
		node.multimesh.set_instance_transform(i, spots[i])
		node.multimesh.set_instance_custom_data(i, colors[i % colors.size()].srgb_to_linear())
	node.material_override = _paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _lay(roads: Array[PackedVector3Array], theme: CastleTheme, random: RandomNumberGenerator) -> void:
	var node := MeshInstance3D.new()
	node.mesh = MeadowMesh.road(roads, DIRT.lerp(theme.grass, 0.34), DIRT.lerp(theme.grass.darkened(0.22), 0.55), random)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 1.0
	paint.metallic_specular = 0.1
	node.material_override = paint
	node.position.y = GROUND
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## Otlar yürüyenin ayağının altında yatar; dev daha genişini yatırır.
func _process(_delta: float) -> void:
	_paint.set_shader_parameter(&"feet", feet(get_tree()))

## Gölgelendiricilere verilen oyuncu yerleri: xyz ayağı, w yatırdığı çemberin yarıçapı (m). Boş yerler çok aşağıdadır.
static func feet(tree: SceneTree) -> PackedVector4Array:
	var out := PackedVector4Array()
	for who: Node3D in tree.get_nodes_in_group(&"players"):
		var height: float = who.get(&"body_height") if &"body_height" in who else Tuning.HEIGHT_BASE
		if out.size() < FEET:
			out.append(Vector4(who.global_position.x, who.global_position.y, who.global_position.z, 0.35 + height * 0.16))
	while out.size() < FEET:
		out.append(Vector4(0.0, -100.0, 0.0, 0.1))
	return out

# ---- Plan -------------------------------------------------------------------------

static func yards(layout: LevelLayout) -> Array[LevelLayout.Room]:
	return layout.rooms.filter(func(r: LevelLayout.Room) -> bool: return r.open_sky and r.level == 0)

## Avlunun her kapısından, kamyonet oradaysa kasasının dibine, değilse avlunun ortasına giden patikalar.
## Noktalar aralıklıdır; y yolun enidir.
static func paths(layout: LevelLayout, yard: LevelLayout.Room) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var load_area := layout.extraction
	var hub := yard.rect.get_center()
	if yard.rect.has_point(Vector2(load_area.get_center().x, load_area.get_center().z)):
		hub = Vector2(load_area.get_center().x, load_area.position.z + 1.0)
	for o in layout.openings:
		if yard.id not in [o.a, o.b] or o.key.x != yard.level:
			continue
		var side := layout.edge_rooms(o.key).find(yard)
		var at := CastleWalls.facing(layout, o.key, side)
		var door := Vector2(at.origin.x, at.origin.z)
		var way := Vector2(at.basis.z.x, at.basis.z.z)
		var from := door + way * LevelLayout.WALL
		var reach := from.distance_to(hub)
		if reach < 1.0:
			continue
		var turn := from + way * minf(reach * 0.6, 3.5)
		var wide := PATH * (0.5 if o.edge == LevelLayout.Edge.CRAWL else 1.0)
		var road := PackedVector3Array()
		var count := ceili(reach / STEP)
		for i in count + 1:
			var t := float(i) / count
			var point := from.lerp(turn, t).lerp(turn.lerp(hub, t), t)
			road.append(Vector3(point.x, wide, point.y))
		out.append(road)
	return out

## Duvarların, ağaçların ve kuyunun dibinde sık, çimin ortasında seyrek ot öbekleri.
static func tufts(layout: LevelLayout, yard: LevelLayout.Room, roads: Array[PackedVector3Array], random: RandomNumberGenerator) -> Array[Transform3D]:
	var spots: Array[Vector2] = []
	for face in _bare_walls(layout, yard):
		for i in 5:
			var at := face.at * Vector3(random.randf_range(-1.9, 1.9), 0.0, random.randf_range(0.58, 0.95))
			spots.append(Vector2(at.x, at.z))
	for p in layout.pieces:
		if p.room == yard.id and not p.stacked:
			var box := p.box()
			var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(0.16)
			# Ağacın kutusu tepesi kadar geniştir, dibi gövdesindedir.
			if "tree" in String(p.model):
				flat = Rect2(p.pos.x, p.pos.z, 0.0, 0.0).grow(0.42)
			for i in 7:
				spots.append(_on_edge(flat, random.randf()))
	for i in int(yard.rect.get_area() / 5.0):
		spots.append(yard.rect.position + yard.rect.size * Vector2(random.randf(), random.randf()))
	var out: Array[Transform3D] = []
	for spot in spots:
		if is_free(layout, yard, spot, roads, 0.05):
			out.append(_stand(yard, spot, random, Vector2(0.7, 1.35)))
	return out

## Öbekler hâlinde, çoğu duvarlara yakın.
static func flowers(layout: LevelLayout, yard: LevelLayout.Room, roads: Array[PackedVector3Array], random: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var walls := _bare_walls(layout, yard)
	for i in int(yard.rect.get_area() / 30.0):
		var middle := yard.rect.position + yard.rect.size * Vector2(random.randf(), random.randf())
		if i % 3 != 0 and not walls.is_empty():
			var at := walls[random.randi() % walls.size()].at * Vector3(random.randf_range(-1.5, 1.5), 0.0, random.randf_range(0.9, 1.6))
			middle = Vector2(at.x, at.z)
		for k in random.randi_range(CLUMP.x, CLUMP.y):
			var spot := middle + Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.1, 0.95)
			if is_free(layout, yard, spot, roads, 0.12):
				out.append(_stand(yard, spot, random, Vector2(0.75, 1.3)))
	return out

## Duvar diplerine rüzgârın yığdığı kar.
static func drifts(layout: LevelLayout, yard: LevelLayout.Room, random: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for face in _bare_walls(layout, yard):
		for i in 2:
			var size := Vector3(random.randf_range(0.85, 1.1), random.randf_range(0.7, 1.5), random.randf_range(0.7, 1.3))
			out.append(face.at * Transform3D(Basis.from_scale(size), Vector3((i - 0.5) * 2.0, LevelLayout.FLOOR_TOP - 0.02, LevelLayout.WALL)))
	return out

## Avluya bakan, kapısı olmayan duvarlar.
static func _bare_walls(layout: LevelLayout, yard: LevelLayout.Room) -> Array[CastleWalls.Face]:
	return CastleWalls.faces(layout).filter(func(f: CastleWalls.Face) -> bool:
		return f.front == yard and f.key.x == yard.level and not LevelLayout.PASSAGES.has(layout.edges[f.key]))

static func _stand(yard: LevelLayout.Room, spot: Vector2, random: RandomNumberGenerator, sizes: Vector2) -> Transform3D:
	var floor_top := LevelLayout.FLOOR_TOP if yard.floor_model == LevelLayout.TILE else GROUND
	return Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(sizes.x, sizes.y)),
			Vector3(spot.x, yard.floor_y() + floor_top, spot.y))

## Dikdörtgenin çevresinde, `t` (0-1) payındaki nokta.
static func _on_edge(flat: Rect2, t: float) -> Vector2:
	var along := t * 2.0 * (flat.size.x + flat.size.y)
	if along < flat.size.x:
		return flat.position + Vector2(along, 0.0)
	along -= flat.size.x
	if along < flat.size.y:
		return flat.position + Vector2(flat.size.x, along)
	along -= flat.size.y
	if along < flat.size.x:
		return flat.end - Vector2(along, 0.0)
	return flat.position + Vector2(0.0, flat.size.y - (along - flat.size.x))

## Avlunun içinde; duvara, eşyaya, patikaya ve yükleme alanına değmiyor.
static func is_free(layout: LevelLayout, yard: LevelLayout.Room, spot: Vector2, roads: Array[PackedVector3Array], gap: float) -> bool:
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var cell := Vector2i(((spot + side * (LevelLayout.WALL + gap)) / LevelLayout.CELL).floor())
		if layout.occupant(yard.level, cell.x, cell.y) != yard:
			return false
	for road in roads:
		for point in road:
			if Vector2(point.x, point.z).distance_to(spot) < point.y / 2.0 + gap:
				return false
	var area := layout.extraction
	if Rect2(area.position.x, area.position.z, area.size.x, area.size.z).has_point(spot):
		return false
	return not layout.pieces.any(func(p: LevelLayout.Piece) -> bool:
		if p.room != yard.id or "tree" in String(p.model):
			return p.room == yard.id and Vector2(p.pos.x, p.pos.z).distance_to(spot) < 0.35 + gap
		var box := p.box()
		return Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(gap).has_point(spot))
