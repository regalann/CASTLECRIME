class_name TowerMesh
extends RefCounted
## Kulelerin, mazgalın ve flamanın köşeli mesh'leri. Taşlar duvar modellerinin atlasından renk alır,
## külah ve direk kendi renklerini köşelerinde taşır. Hepsinin tabanı duvarın tepesindedir (y = 0).

const SIDES := 8
## Duvarın açık taşının ve tepesindeki koyu taşın atlastaki yeri.
const LIGHT := Vector2(0.172, 0.134)
const DARK := Vector2(0.060, 0.121)
const SUNK := 0.23         # m, kulenin dibi çatı tahtalarına bu kadar girer
const CHIMNEY := Vector3(0.95, 2.3, 0.95)
const POLE := 1.5          # m
const WOOD := Color("4a3428")
const ICE := Color("d6efff")
const SNOW := Color("f4faff")

enum Part { STONE, ROOF, AWAKE, ASLEEP }

## Köşedeki kulenin ve büyük kulenin ölçüleri (m).
const TURRET := { "radius": 1.45, "shaft": 2.3, "roof": 3.5, "rows": 5, "bend": 0.35 }
const KEEP := { "radius": 2.7, "shaft": 6.2, "roof": 6.6, "rows": 7, "bend": 0.7 }

static func atlas() -> Texture2D:
	return _wall_paint().albedo_texture

static func _wall_paint() -> BaseMaterial3D:
	var wall := LevelKit.create(&"structure/wall")
	var paint := (wall.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
	wall.free()
	return paint

## Flama direğinin tepesi; külah eğri olduğu için kulenin ortasında değildir.
static func flag_foot(keep: bool) -> Vector3:
	var size: Dictionary = KEEP if keep else TURRET
	return Vector3(size.bend, _eaves(size) + size.roof + POLE * (1.6 if keep else 1.0), 0.0)

## Külahın başladığı yükseklik.
static func _eaves(size: Dictionary) -> float:
	return size.shaft + size.radius * 0.62

## `paints`: Part sırasıyla dört malzeme.
static func build(theme: CastleTheme, keep: bool, paints: Array[Material]) -> ArrayMesh:
	var size: Dictionary = KEEP if keep else TURRET
	var parts: Array[SurfaceTool] = []
	for i in Part.size():
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts.append(tool)
	var r: float = size.radius
	var top: float = size.shaft
	var crown := r * 0.62
	var stone := parts[Part.STONE]
	_turn(stone, [Vector2(r, -SUNK), Vector2(r, top)], [LIGHT])
	_turn(stone, [Vector2(r, -0.02), Vector2(r * 1.09, 0.0), Vector2(r * 1.09, 0.30), Vector2(r, 0.42)], [DARK, DARK, DARK])
	# Tepede dışa taşan taç
	_turn(stone, [Vector2(r, top - 0.05), Vector2(r * 1.24, top + crown * 0.45), Vector2(r * 1.24, top + crown), Vector2(r, top + crown)], [DARK, LIGHT, DARK])
	_roof(parts[Part.ROOF], theme, size, r * 1.24)
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for side in SIDES:
		var face := _face_at(side, r)
		var rows := 2 if keep else 1
		for row in rows:
			var foot := top * ((0.30 if row == 0 else 0.64) if keep else 0.32)
			if (side + row) % 2 == 0:
				var part := parts[Part.AWAKE if (side + row * 3) % 4 == 0 else Part.ASLEEP]
				_window(stone, part, face.translated_local(Vector3(0, foot, 0)), Vector2(0.62, 1.45) if keep else Vector2(0.46, 1.05))
			else:
				for i in 2 if keep else 1:
					var at := Vector3(random.randf_range(-0.18, 0.18) * r, foot + random.randf_range(0.0, 0.9) + i * 0.5, 0.0)
					_box(stone, face.translated_local(at), Vector3(random.randf_range(0.42, 0.66), 0.24, 0.09), LIGHT)
	var out := ArrayMesh.new()
	for i in parts.size():
		parts[i].commit(out)
		out.surface_set_material(i, paints[i])
	return out

## Cadı şapkası gibi kıvrılan, sıra sıra kiremitli külah; tepesinde direk.
static func _roof(tool: SurfaceTool, theme: CastleTheme, size: Dictionary, eaves_radius: float) -> void:
	var rows: int = size.rows
	var foot := _eaves(size)
	var reach := eaves_radius * 1.22
	var under := theme.roof.darkened(0.55)
	var line: Array[Vector2] = [Vector2(eaves_radius * 0.8, foot - 0.04)]
	var colors: Array = []
	for i in rows:
		var low := pow(1.0 - float(i) / rows, 1.25) * reach
		var high := pow(1.0 - float(i + 1) / rows, 1.25) * reach
		line.append(Vector2(low * (1.0 if i == 0 else 1.13), foot + size.roof * i / rows - 0.05))
		line.append(Vector2(maxf(high, 0.05), foot + size.roof * (i + 1) / rows))
		colors.append(under)
		colors.append(theme.roof if i % 2 == 0 else theme.roof_band)
	var bend := func(y: float) -> Vector3:
		var t := clampf((y - foot) / size.roof, 0.0, 1.0)
		return Vector3(size.bend * t * t, 0.0, 0.0)
	_turn(tool, line, colors, bend)
	var tip := Vector3(size.bend, foot + size.roof - 0.1, 0.0)
	var pole := flag_foot(size == KEEP).y - tip.y
	var lift := func(_y: float) -> Vector3: return Vector3(tip.x, 0.0, 0.0)
	_turn(tool, [Vector2(0.05, tip.y), Vector2(0.05, tip.y + pole)], [WOOD], lift)
	_turn(tool, [Vector2(0.03, tip.y), Vector2(0.16, tip.y + 0.13), Vector2(0.03, tip.y + 0.28)], [theme.thread, theme.thread], lift)
	_turn(tool, [Vector2(0.03, tip.y + pole - 0.05), Vector2(0.10, tip.y + pole + 0.05), Vector2(0.0, tip.y + pole + 0.2)], [theme.thread, theme.thread], lift)
	if theme.weather == CastleTheme.Weather.SNOW:
		for i in SIDES * 2:
			var at := Vector3(reach * 0.93, foot - 0.06, 0.0).rotated(Vector3.UP, TAU * (i + 0.5) / (SIDES * 2))
			_icicle(tool, at, 0.35 + 0.3 * absf(sin(i * 2.7)))

static func _icicle(tool: SurfaceTool, at: Vector3, length: float) -> void:
	for i in 3:
		var a := at + Vector3(0.09, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 3.0)
		var b := at + Vector3(0.09, 0.0, 0.0).rotated(Vector3.UP, TAU * (i + 1) / 3.0)
		_fan(tool, [a, at + Vector3.DOWN * length, b], ICE)

## Kulenin altındaki taş konsolun +X+Z çeyreği.
static func bracket() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = TURRET.radius
	var line: Array[Vector2] = [Vector2(r * 0.26, -1.7), Vector2(r * 0.55, -1.2), Vector2(r * 0.68, -1.2), Vector2(r * 0.86, -0.62), Vector2(r * 1.0, -0.62), Vector2(r * 1.09, 0.0)]
	var uvs: Array = [LIGHT, DARK, LIGHT, DARK, LIGHT]
	var flat := cos(PI / SIDES)
	var angles: Array[float] = [0.0, PI / 8.0, PI * 3.0 / 8.0, PI / 2.0]
	for i in line.size() - 1:
		for side in 3:
			var ends: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(side + 1, i + 1), Vector2i(side, i + 1), Vector2i(side, i), Vector2i(side + 1, i)]:
				var point := line[corner.y]
				var reach := point.x * (flat if corner.x in [0, 3] else 1.0)
				ends.append(Vector3(cos(angles[corner.x]) * reach, point.y, sin(angles[corner.x]) * reach))
			_fan(tool, ends, uvs[i])
	return tool.commit()

## Tabanı yerde duran 1 m'lik mazgal dişi; üst dilimi koyu taştır.
static func block() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_solid(tool, AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.80, 1.0)), LIGHT)
	_solid(tool, AABB(Vector3(-0.54, 0.80, -0.56), Vector3(1.08, 0.20, 1.12)), DARK)
	return tool.commit()

## Mazgal dişinin üstüne yığılmış kar; ölçüleri dişinkidir.
static func snow_cap() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LOW := 0.60
	const HIGH := 0.42
	for i in 4:
		var turn := Basis(Vector3.UP, PI / 2.0 * i)
		_fan(tool, [turn * Vector3(-LOW, 1.10, LOW), turn * Vector3(LOW, 1.10, LOW), turn * Vector3(LOW, 0.94, LOW), turn * Vector3(-LOW, 0.94, LOW)], SNOW)
		_fan(tool, [turn * Vector3(-HIGH, 1.26, HIGH), turn * Vector3(HIGH, 1.26, HIGH), turn * Vector3(LOW, 1.10, LOW), turn * Vector3(-LOW, 1.10, LOW)], SNOW)
	_fan(tool, [Vector3(-HIGH, 1.26, -HIGH), Vector3(HIGH, 1.26, -HIGH), Vector3(HIGH, 1.26, HIGH), Vector3(-HIGH, 1.26, HIGH)], SNOW)
	return tool.commit()

## Tabanı çatıda duran baca; ağzı koyu taştır.
static func chimney() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := CHIMNEY
	_solid(tool, AABB(Vector3(-size.x / 2.0, 0.0, -size.z / 2.0), Vector3(size.x, size.y - 0.3, size.z)), LIGHT)
	_solid(tool, AABB(Vector3(-size.x * 0.62, size.y - 0.42, -size.z * 0.62), Vector3(size.x * 1.24, 0.26, size.z * 1.24)), DARK)
	_solid(tool, AABB(Vector3(-size.x * 0.40, size.y - 0.16, -size.z * 0.40), Vector3(size.x * 0.80, 0.16, size.z * 0.80)), DARK)
	return tool.commit()

## Direğin tepesinden +X'e uzanan, ucu çatallı flama; UV'si boyunca ve eninde 0-1'dir.
static func flag() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	const PIECES := 8
	var edge := func(i: int, side: float) -> Vector2:
		var t := float(i) / PIECES
		return Vector2(t * 1.7, -0.5 + side * lerpf(0.5, 0.32, t))
	for i in PIECES:
		var points: Array[Vector2] = [edge.call(i, 1.0), edge.call(i + 1, 1.0), edge.call(i + 1, -1.0), edge.call(i, -1.0)]
		var order: Array[int] = [0, 1, 2, 0, 2, 3]
		if i == PIECES - 1:
			points.append(Vector2(1.7 * (i + 0.1) / PIECES, -0.5))
			order = [0, 1, 4, 0, 4, 3, 4, 2, 3]
		for k in order:
			tool.set_uv(Vector2(points[k].x / 1.7, -points[k].y))
			tool.add_vertex(Vector3(points[k].x, points[k].y, 0.0))
	return tool.commit()

# ---- Çizim ------------------------------------------------------------------------

## (yarıçap, yükseklik) çizgisini kulenin ekseni çevresinde döndürür. `looks`: her parçanın atlastaki yeri veya rengi.
static func _turn(tool: SurfaceTool, line: Array[Vector2], looks: Array, bend := Callable()) -> void:
	for i in line.size() - 1:
		for side in SIDES:
			var ends: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(side + 1, i + 1), Vector2i(side, i + 1), Vector2i(side, i), Vector2i(side + 1, i)]:
				var point := line[corner.y]
				var angle := TAU * (corner.x + 0.5) / SIDES
				var shift: Vector3 = bend.call(point.y) if bend.is_valid() else Vector3.ZERO
				ends.append(Vector3(cos(angle) * point.x, point.y, sin(angle) * point.x) + shift)
			_fan(tool, ends, looks[i])

## Dışarıdan bakınca saat yönünde dizili köşelerin düz yüzü.
static func _fan(tool: SurfaceTool, points: Array[Vector3], look: Variant) -> void:
	var normal := (points[-1] - points[1]).cross(points[2] - points[1]) if points.size() > 3 else (points[2] - points[0]).cross(points[1] - points[0])
	tool.set_normal(normal.normalized())
	if look is Color:
		tool.set_color(look)
	else:
		tool.set_uv(look)
	for i in range(1, points.size() - 1):
		for point: Vector3 in [points[0], points[i], points[i + 1]]:
			tool.add_vertex(point)

## Yan yüzün dibinin ortası; +Z dışarı bakar.
static func _face_at(side: int, radius: float) -> Transform3D:
	var angle := TAU * (side + 1) / SIDES
	var out := Vector3(cos(angle), 0.0, sin(angle))
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), out * radius * cos(PI / SIDES))

## Yüzün üstünde duran, arkası boş kutu; `at` arka yüzünün ortasıdır.
static func _box(tool: SurfaceTool, at: Transform3D, size: Vector3, uv: Vector2) -> void:
	_solid(tool, AABB(Vector3(-size.x / 2.0, -size.y / 2.0, 0.0), size), uv, at)

static func _solid(tool: SurfaceTool, box: AABB, uv: Vector2, at := Transform3D.IDENTITY) -> void:
	for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0)]:
		var points: Array[Vector3] = []
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			points.append(at * (box.get_center() + turn * Vector3(corner.x, corner.y, 1.0) * box.size / 2.0))
		_fan(tool, points, uv)

## Sivri kemerli pencere: taş çerçeve, önünde ışıklı cam, camın üstünde ince çubuklar.
static func _window(stone: SurfaceTool, glass: SurfaceTool, at: Transform3D, size: Vector2) -> void:
	var frame := _arch(size + Vector2(0.24, 0.24), -0.12)
	var front: Array[Vector3] = []
	for point in frame:
		front.append(at * Vector3(point.x, point.y, 0.08))
	_fan(stone, front, DARK)
	for i in frame.size():
		var a := frame[i]
		var b := frame[(i + 1) % frame.size()]
		_fan(stone, [at * Vector3(a.x, a.y, 0.0), at * Vector3(b.x, b.y, 0.0), at * Vector3(b.x, b.y, 0.08), at * Vector3(a.x, a.y, 0.08)], DARK)
	var pane: Array[Vector3] = []
	for point in _arch(size, 0.0):
		pane.append(at * Vector3(point.x, point.y, 0.09))
	_fan(glass, pane, Vector2.ZERO)
	_box(stone, at.translated_local(Vector3(0, size.y * 0.48, 0.09)), Vector3(0.05, size.y * 0.94, 0.03), DARK)
	_box(stone, at.translated_local(Vector3(0, size.y * 0.42, 0.09)), Vector3(size.x, 0.05, 0.03), DARK)

## Sivri kemerin köşeleri, sol alttan saat yönünde.
static func _arch(size: Vector2, foot: float) -> Array[Vector2]:
	var w := size.x / 2.0
	return [Vector2(-w, foot), Vector2(-w, foot + size.y * 0.62), Vector2(-w * 0.62, foot + size.y * 0.85), Vector2(0, foot + size.y),
			Vector2(w * 0.62, foot + size.y * 0.85), Vector2(w, foot + size.y * 0.62), Vector2(w, foot)]
