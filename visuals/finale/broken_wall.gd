class_name BrokenWall
extends Node3D
## Avlunun, kamyonetin delip çıktığı duvarı. Önce sağlamdır; `burst()` gelince üstünde kamyonetle tepesindekilerin
## biçiminde bir delik kalır, taşları yola saçılır. +Z'si dışarı bakar.

const MODEL := &"structure/wall"
const RIM := 0.27                  # m, duvarın düz yüzünün ortadan uzaklığı
const JAG := 0.045                 # m, deliğin kenarının tırtığı
const HIGHEST := 3.36              # m, delik duvarın tepesindeki taş sırasına değmez
const ROOF := 2.38                 # m, deliğin kamyonet kısmının tepesi
const SPREAD := 0.80               # m, en dıştaki kafanın ortadan uzaklığı

var _whole := Node3D.new()
var _broken := MeshInstance3D.new()
var _theme: CastleTheme

## `span`: duvarın iki ucu, kamyonetin ortasına göre (m). `heights`: tepede oturanların boyları.
func setup(theme: CastleTheme, span: Vector2, heights: Array[float]) -> void:
	_theme = theme
	var stone := RoomWalls.outer(theme, TowerMesh.atlas())
	var mesh := DistantCastle.mesh_in(LevelKit.create(MODEL))
	var opening := _jagged(hole(heights))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_child(_whole)
	_broken.position.x = span.x + LevelLayout.CELL / 2.0   # taş örgüsü sağlam duvardakiyle aynı yerde kalsın
	for i in roundi((span.y - span.x) / LevelLayout.CELL):
		var wall := MeshInstance3D.new()
		wall.mesh = mesh
		wall.material_override = stone
		wall.position.x = span.x + (i + 0.5) * LevelLayout.CELL
		_whole.add_child(wall)
		_pierce(tool, mesh, wall.position.x, opening, _broken.position.x)
	_line(tool, opening, _broken.position.x)
	_broken.mesh = tool.commit()
	_broken.material_override = stone
	_broken.hide()
	add_child(_broken)

func burst() -> void:
	_whole.hide()
	_broken.show()
	var stone := Color("8d88a6") * _theme.stone
	for layer: Array in [[Vector3(0.42, 0.24, 0.26), 26, 9.0], [Vector3(0.20, 0.14, 0.16), 44, 12.0]]:
		var brick := BoxMesh.new()
		brick.size = layer[0]
		var bits := Particles.burst(self, global_position + Vector3(0.0, 1.3, 0.4), layer[1], 1.5, brick, Color.WHITE, layer[2], 15.0)
		bits.material_override = brick_paint(stone)
		var way := (bits.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		way.direction = Vector3(0.0, 0.55, 1.0)
		way.spread = 48.0
		way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		way.emission_box_extents = Vector3(1.1, 1.2, 0.2)
		bits.process_material = way
	# Toz üç ayrı yükseklikten çıkar, tek bir top gibi durmaz.
	var dust := Color((stone * 0.62).lerp(_theme.ambient, 0.4), 0.20)
	for side: float in [-1.0, 1.0]:
		for height: float in [0.3, 1.3, 2.4]:
			Particles.puff(self, global_position + Vector3(side * (1.6 - height * 0.2), height, 0.7), 10, 1.3, dust, 5.0, Vector3(side, 0.25, 0.8).normalized(), 42.0)

static func brick_paint(stone: Color) -> Material:
	return Particles.keep([&"brick", stone], func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = stone
		m.metallic_specular = 0.1
		return m)

## Kamyonetin ve üstünde yan yana kafaların önden görünüşü; en dıştakiler kollarını kaldırmıştır. Zeminden yukarı,
## tek parça.
static func hole(heights: Array[float]) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-1.18, -1.0), Vector2(-1.18, 1.05), Vector2(-1.44, 1.1), Vector2(-1.44, 1.5), Vector2(-1.18, 1.55),
		Vector2(-1.10, ROOF), Vector2(1.10, ROOF), Vector2(1.18, 1.55), Vector2(1.44, 1.5), Vector2(1.44, 1.1), Vector2(1.18, 1.05), Vector2(1.18, -1.0)])
	for i in heights.size():
		var x := lerpf(-SPREAD, SPREAD, float(i) / (heights.size() - 1)) if heights.size() > 1 else 0.0
		var head := BodyStretch.head_height(heights[i]) * 0.5
		var chin := minf(ROOF + (heights[i] - head * 2.0) * 0.26, HIGHEST - head * 1.7)
		out = _joined(out, PackedVector2Array([Vector2(x - head, ROOF - 0.1), Vector2(x - head * 0.55, chin + head * 0.3), Vector2(x + head * 0.55, chin + head * 0.3), Vector2(x + head, ROOF - 0.1)]))
		out = _joined(out, LowPoly.disc(Vector2(x, chin + head * 0.9), head, 9))
		for side: float in [-1.0, 1.0]:
			if side * x < SPREAD - 0.01 and heights.size() > 1:
				continue
			var elbow := Vector2(x + side * 0.46, ROOF + 0.20)
			out = _joined(out, _bar(Vector2(x, ROOF + 0.05), elbow, 0.17))
			out = _joined(out, _bar(elbow, elbow + Vector2(side * 0.10, 0.42), 0.17))
	return out

static func _bar(from: Vector2, to: Vector2, width: float) -> PackedVector2Array:
	var along := (to - from).normalized() * width / 2.0
	var side := along.orthogonal()
	return PackedVector2Array([from - along - side, to + along - side, to + along + side, from - along + side])

## İkisinin birleşiminin dış sınırı; arada kalan boşluklar da deliktir.
static func _joined(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var best := a
	var most := 0.0
	for shape in Geometry2D.merge_polygons(a, b):
		var box := Rect2(shape[0], Vector2.ZERO)
		for point in shape:
			box = box.expand(point)
		if box.get_area() > most:
			most = box.get_area()
			best = shape
	return best

## Kenarı taş taş kırılmış gibi sık ve düzensiz noktalı.
static func _jagged(outline: PackedVector2Array) -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var out := PackedVector2Array()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var steps := maxi(roundi(a.distance_to(b) / 0.3), 1)
		for k in steps:
			out.append(a.lerp(b, float(k) / steps) + Vector2(random.randf_range(-JAG, JAG), random.randf_range(-JAG, JAG)))
	return out

## Duvarın üçgenlerinin deliğin dışında kalanı. Öne taşan taş gölgelendiricide yer değiştirir, kesilemez: deliğin üstüne
## gelebilecek olan dökülür. `origin`: yeni mesh'in ortası.
static func _pierce(tool: SurfaceTool, mesh: Mesh, shift: float, opening: PackedVector2Array, origin: float) -> void:
	var data := MeshDataTool.new()
	data.create_from_surface(mesh, 0)
	for face in data.get_face_count():
		var corners := PackedInt32Array([data.get_face_vertex(face, 0), data.get_face_vertex(face, 1), data.get_face_vertex(face, 2)])
		var home := data.get_vertex_uv2(corners[0])
		if home.y > 0.0:
			var reach := RoomWalls.reach(home)
			reach.position.x += shift
			if not Geometry2D.intersect_polygons(opening, PackedVector2Array([reach.position, Vector2(reach.end.x, reach.position.y), reach.end, Vector2(reach.position.x, reach.end.y)])).is_empty():
				continue
			home.x += shift - origin
		var flat := PackedVector2Array()
		for corner in corners:
			var at := data.get_vertex(corner)
			flat.append(Vector2(at.x + shift, at.y))
		var area := (flat[1] - flat[0]).cross(flat[2] - flat[0])
		var kept: Array[PackedVector2Array] = [flat]
		if home.y > 0.0:
			pass
		elif absf(area) < 0.0004:   # yandan bakılan yüz
			if Geometry2D.is_point_in_polygon((flat[0] + flat[1] + flat[2]) / 3.0, opening):
				continue
		elif not Geometry2D.intersect_polygons(flat, opening).is_empty():
			kept = Geometry2D.clip_polygons(flat, opening)
		for piece in kept:
			var order := PackedInt32Array([0, 1, 2]) if piece == flat else Geometry2D.triangulate_polygon(piece)
			for i in range(0, order.size(), 3):
				var turned := (piece[order[i + 1]] - piece[order[i]]).cross(piece[order[i + 2]] - piece[order[i]]) * area < 0.0
				for k: int in ([0, 2, 1] if turned else [0, 1, 2]):
					var at := piece[order[i + k]]
					var share := _shares(at, flat, area) if absf(area) >= 0.0004 else Vector3(k == 0, k == 1, k == 2)
					tool.set_normal(_mix(share, data.get_vertex_normal(corners[0]), data.get_vertex_normal(corners[1]), data.get_vertex_normal(corners[2])).normalized())
					var uv := data.get_vertex_uv(corners[0]) * share.x + data.get_vertex_uv(corners[1]) * share.y + data.get_vertex_uv(corners[2]) * share.z
					tool.set_uv(uv)
					tool.set_uv2(home)
					tool.add_vertex(_mix(share, data.get_vertex(corners[0]), data.get_vertex(corners[1]), data.get_vertex(corners[2])) + Vector3.RIGHT * (shift - origin))

## Noktanın üçgenin köşelerine göre ağırlıkları.
static func _shares(at: Vector2, flat: PackedVector2Array, area: float) -> Vector3:
	var b := (at - flat[0]).cross(flat[2] - flat[0]) / area
	var c := (flat[1] - flat[0]).cross(at - flat[0]) / area
	return Vector3(1.0 - b - c, b, c)

static func _mix(share: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	return a * share.x + b * share.y + c * share.z

## Deliğin içi: kırılan taşın kalınlığı.
static func _line(tool: SurfaceTool, opening: PackedVector2Array, origin: float) -> void:
	var sign_ := 1.0 if Geometry2D.is_polygon_clockwise(opening) else -1.0
	tool.set_uv(TowerMesh.LIGHT)
	tool.set_uv2(Vector2.ZERO)
	for i in opening.size():
		var a := opening[i]
		var b := opening[(i + 1) % opening.size()]
		if maxf(a.y, b.y) < 0.0:
			continue
		var inward := (b - a).orthogonal().normalized() * sign_
		tool.set_normal(Vector3(inward.x, inward.y, 0.0))
		var corners: Array[Vector3] = [Vector3(a.x, a.y, RIM), Vector3(b.x, b.y, -RIM), Vector3(b.x, b.y, RIM), Vector3(a.x, a.y, RIM), Vector3(a.x, a.y, -RIM), Vector3(b.x, b.y, -RIM)]
		if (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(Vector3(inward.x, inward.y, 0.0)) < 0.0:
			corners.reverse()
		for corner in corners:
			tool.add_vertex(corner - Vector3.RIGHT * origin)
