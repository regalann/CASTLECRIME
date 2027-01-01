class_name MoteShapes
extends RefCounted
## Havada süzülenlerin biçimi: kıvrık tüy, çanak taç yaprağı, kıvrılmış kâğıt, baloncuk, kar kristali, minik hayalet.
## Parçacık yalnız dikine döndüğü için düz olanlar yatık çizilir; döndükçe yüzünü de kenarını da gösterirler.
## Köşeler kendi rengini taşır, boyası beyazdır. `size` en uzun boydur (m).

const LEAN := 0.85        # rad, düz olanların yatıklığı

## Ortası kabarık, iki yanından birer kez yarılmış tüy.
static func feather(size: float, color: Color) -> Mesh:
	return Particles.keep([&"feather", size, color], func() -> Mesh:
		const LEFT: Array[float] = [0.02, 0.08, 0.13, 0.155, 0.06, 0.15, 0.14, 0.10, 0.01]
		const RIGHT: Array[float] = [0.02, 0.09, 0.14, 0.155, 0.16, 0.15, 0.05, 0.11, 0.01]
		var quill := color.darkened(0.30)
		var down := color.darkened(0.10)
		var rows: Array[PackedVector3Array] = [_row(-0.012, 0.012, -0.02, 0.0, -0.5)]
		var tones: Array[PackedColorArray] = [PackedColorArray([quill, quill, quill])]
		for i in LEFT.size():
			var t := i / float(LEFT.size() - 1)
			rows.append(_row(-LEFT[i], RIGHT[i], 0.07 * sin(t * 4.0), 0.16 * sin(t * PI), lerpf(-0.30, 0.44, t)))
			var edge := down.lerp(color, minf(t * 2.5, 1.0))
			tones.append(PackedColorArray([edge, quill.lerp(color, t * 0.6), edge]))
		return _sheet(rows, tones, size, LEAN * 0.7))

## Tüyün bir sırası: iki kenarı ortasından alçak ve uca doğru kayıktır.
static func _row(left: float, right: float, side: float, high: float, along: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(side + left, along - left * 0.45, high + left * 0.35), Vector3(side, along, high), Vector3(side + right, along + right * 0.45, high - right * 0.35),
	])

## Ucu çentikli, içi çukur taç yaprağı; dibi açık renktir.
static func petal(size: float, color: Color) -> Mesh:
	return Particles.keep([&"petal", size, color], func() -> Mesh:
		const WIDE: Array[float] = [0.07, 0.30, 0.46, 0.44, 0.26]
		var rows: Array[PackedVector3Array] = []
		var tones: Array[PackedColorArray] = []
		for i in WIDE.size():
			var t := i / float(WIDE.size() - 1)
			var row := PackedVector3Array()
			var tone := PackedColorArray()
			for k in 5:
				var u := k / 2.0 - 1.0
				var notch := 0.10 * absf(u) if i == WIDE.size() - 1 else 0.0
				row.append(Vector3(u * WIDE[i], t - 0.5 + notch - 0.10 * u * u * t, 1.2 * (u * WIDE[i]) ** 2 + 0.55 * (t - 0.45) ** 2))
				tone.append(color.lerp(Color.WHITE, 0.75 * (1.0 - t)) if k != 2 else color.lerp(Color.WHITE, 0.5 * (1.0 - t)).darkened(0.08))
			rows.append(row)
			tones.append(tone)
		return _sheet(rows, tones, size))

## Uzunlamasına kıvrılmış kâğıt parçası; rengini parçacık verir.
static func paper(size: float) -> Mesh:
	return Particles.keep([&"curled paper", size], func() -> Mesh:
		var rows: Array[PackedVector3Array] = []
		var tones: Array[PackedColorArray] = []
		for i in 6:
			var t := i / 5.0
			var curl := 0.15 * sin(t * 5.0)
			var tone := Color.WHITE.darkened(clampf(-curl * 2.0, 0.0, 1.0))
			rows.append(PackedVector3Array([Vector3(-0.30, t - 0.5, curl), Vector3(0.30, t - 0.5, curl + 0.05)]))
			tones.append(PackedColorArray([tone, tone]))
		return _sheet(rows, tones, size))

## Yüzü hep kameraya dönen baloncuk: parlak kenar, saydam iç ve iki yansıma.
static func bubble(size: float, color: Color) -> Mesh:
	return Particles.keep([&"bubble", size, color], func() -> Mesh:
		const EDGES: Array[Vector2] = [Vector2(0.0, 0.06), Vector2(0.37, 0.12), Vector2(0.44, 0.70), Vector2(0.5, 0.95)]    # yarıçap, saydamlık
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in EDGES.size() - 1:
			_arc(tool, Vector2(0.0, TAU), 16, EDGES[i], EDGES[i + 1], false, color, size)
		_arc(tool, Vector2(1.9, 2.9), 5, Vector2(0.25, 1.0), Vector2(0.36, 1.0), true, color.lerp(Color.WHITE, 0.85), size)
		_arc(tool, Vector2(5.0, 5.5), 3, Vector2(0.29, 1.0), Vector2(0.35, 1.0), true, color.lerp(Color.WHITE, 0.85), size)
		return tool.commit())

## Yay. `low` ve `high`: iç ve dış kenarın yarıçapı, saydamlığı. `tapered` ise uçları incelir.
static func _arc(tool: SurfaceTool, span: Vector2, steps: int, low: Vector2, high: Vector2, tapered: bool, color: Color, size: float) -> void:
	for i in steps:
		var corners := PackedVector3Array()
		var tones := PackedColorArray()
		for pick: Vector2i in [Vector2i(i, 0), Vector2i(i, 1), Vector2i(i + 1, 1), Vector2i(i + 1, 0)]:
			var along := pick.x / float(steps)
			var edge := high if pick.y == 1 else low
			var far := lerpf((low.x + high.x) * 0.5, edge.x, sin(along * PI)) if tapered else edge.x
			var way := Vector2.RIGHT.rotated(lerpf(span.x, span.y, along)) * far
			corners.append(Vector3(way.x, way.y, 0.01 if tapered else 0.0))
			tones.append(Color(color, edge.y))
		_quad(tool, corners, tones, size)

## Altı kollu kar kristali.
static func crystal(size: float, color: Color) -> Mesh:
	return Particles.keep([&"crystal", size, color], func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_color(color)
		for i in 6:
			for bar: PackedVector2Array in [PackedVector2Array([Vector2.ZERO, Vector2(0.0, 0.5)]), PackedVector2Array([Vector2(0.0, 0.22), Vector2(0.15, 0.38)]), PackedVector2Array([Vector2(0.0, 0.22), Vector2(-0.15, 0.38)])]:
				var thick := bar[0].direction_to(bar[1]).orthogonal() * 0.042
				for p: Vector2 in [bar[0] - thick, bar[0] + thick, bar[1]]:
					var at := p.rotated(TAU * i / 6.0)
					tool.add_vertex(Vector3(at.x, at.y, 0.0).rotated(Vector3.RIGHT, -LEAN) * size)
		return tool.commit())

## Döndükçe yanıp sönen dört köşeli pırıltı; ortası aktır.
static func spark(size: float, color: Color) -> Mesh:
	return Particles.keep([&"spark", size, color], func() -> Mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			for corner: Array in [[Vector2.ZERO, color.lerp(Color.WHITE, 0.8)], [_star_tip(i), color], [_star_tip(i + 1), color]]:
				var at: Vector2 = corner[0]
				tool.set_color(corner[1])
				tool.add_vertex(Vector3(at.x, at.y, 0.0) * size)
		return tool.commit())

static func _star_tip(i: int) -> Vector2:
	return Vector2.DOWN.rotated(i * PI / 4.0) * (0.5 if i % 2 == 0 else 0.13)

## Yüzü hep kameraya dönen minik hayalet; eteği dalgalı, aşağı doğru erir.
static func ghost(size: float, color: Color) -> Mesh:
	return Particles.keep([&"tiny ghost", size, color], func() -> Mesh:
		var outline := PackedVector2Array()
		for i in 11:
			outline.append(Vector2(0.0, 0.14) + Vector2.RIGHT.rotated(PI * i / 10.0) * Vector2(0.34, 0.36))
		for i in 7:
			outline.append(Vector2(-0.36 + 0.12 * i, -0.50 if i % 2 == 1 else (-0.44 if i in [0, 6] else -0.34)))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in Geometry2D.triangulate_polygon(outline):
			tool.set_color(Color(color.lerp(Color.WHITE, 0.25 + 0.5 * outline[i].y), smoothstep(-0.62, 0.10, outline[i].y) * 0.85))
			tool.add_vertex(Vector3(outline[i].x, outline[i].y, 0.0) * size)
		var dark := color.darkened(0.82)
		for spot: PackedVector2Array in [PackedVector2Array([Vector2(-0.13, 0.17), Vector2(0.055, 0.085)]), PackedVector2Array([Vector2(0.13, 0.17), Vector2(0.055, 0.085)]), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.045)])]:
			for i in 8:
				for p: Vector2 in [Vector2.ZERO, Vector2.RIGHT.rotated(TAU * i / 8.0), Vector2.RIGHT.rotated(TAU * (i + 1) / 8.0)]:
					var at := spot[0] + p * spot[1]
					tool.set_color(dark)
					tool.add_vertex(Vector3(at.x, at.y, 0.02) * size)
		return tool.commit())

static func _quad(tool: SurfaceTool, corners: PackedVector3Array, tones: PackedColorArray, size: float) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(tones[i])
		tool.add_vertex(corners[i] * size)

## Sıra sıra noktalardan kumaş gibi bir yüzey.
static func _sheet(rows: Array[PackedVector3Array], tones: Array[PackedColorArray], size: float, lean := LEAN) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			var corners := PackedVector3Array()
			var shades := PackedColorArray()
			for pick: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				corners.append(rows[pick.x][pick.y].rotated(Vector3.RIGHT, -lean))
				shades.append(tones[pick.x][pick.y])
			_quad(tool, corners, shades, size)
	tool.generate_normals()
	return tool.commit()
