class_name Cobwebs
extends Node3D
## Tavan köşelerinde örümcek ağları; bazılarından bir örümcek sarkar, biri yaklaşınca yukarı kaçar.

const SPAN := 0.75          # m, ağın duvar boyunca eni
const CAP := 0.5            # m, duvar tepeliğinin iç yüzü
const WALL := 0.33          # m, tepeliğin altında duvarın iç yüzü
const HIGH := 3.70          # m, ağın tutunduğu yer, katın zemininden
const SPIDERS := 5          # her bu kadar ağdan birinde

var _spiders: ShaderMaterial

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 13
	var webs := corners(layout).filter(func(_at: Transform3D) -> bool: return random.randf() < theme.webs)
	if webs.is_empty():
		return
	var paint := ShaderMaterial.new()
	paint.shader = preload("cobweb.gdshader")
	_scatter(_web(), webs, paint, random)
	var perches: Array = range(0, webs.size(), SPIDERS).map(func(i: int) -> Transform3D:
		var web: Transform3D = webs[i]
		return Transform3D(Basis.IDENTITY, web * Vector3(0.34, -0.05, 0.34)))
	_spiders = ShaderMaterial.new()
	_spiders.shader = preload("spider.gdshader")
	_scatter(_spider(), perches, _spiders, random)

func _process(_delta: float) -> void:
	if _spiders:
		_spiders.set_shader_parameter(&"feet", YardMeadow.feet(get_tree()))

func _scatter(mesh: Mesh, spots: Array, paint: Material, random: RandomNumberGenerator) -> void:
	var node := FlyerMesh.swarm(self, mesh, spots.size())
	for i in spots.size():
		node.multimesh.set_instance_transform(i, spots[i])
		node.multimesh.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), 0.0))
		node.multimesh.set_instance_color(i, Color.WHITE)
	node.extra_cull_margin = 1.5     # sarkan örümcek kendi mesh'inin dışına çıkar
	node.material_override = paint

## İki duvarın tavanda buluştuğu iç köşeler. Dönüşüm (1,0,0) ve (0,0,1)'i duvarlara, (0,-1,0)'ı köşenin aşağısına götürür.
static func corners(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for room in layout.rooms:
		if room.open_sky:
			continue
		var top := room.level + roundi(room.height / LevelLayout.STOREY) - 1
		for cell in room.cells:
			if layout.occupant(top, cell.x, cell.y) != room and top != room.level:
				continue
			for side: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
				var across := Vector4i(top, 1, cell.x + maxi(side.x, 0), cell.y)
				var along := Vector4i(top, 0, cell.y + maxi(side.y, 0), cell.x)
				if not (_is_wall(layout, across) and _is_wall(layout, along)):
					continue
				var middle := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5) * LevelLayout.CELL
				var way := Vector3(side.x, 0.0, side.y)
				var corner := middle + way * (LevelLayout.CELL / 2.0 - CAP) + Vector3.UP * (top * LevelLayout.STOREY + HIGH)
				var foot := way * (CAP - WALL) + Vector3.DOWN * SPAN
				out.append(Transform3D(Vector3(-side.x * SPAN, 0, 0), -foot, Vector3(0, 0, -side.y * SPAN), corner))
	return out

static func _is_wall(layout: LevelLayout, key: Vector4i) -> bool:
	return layout.edges.get(key, LevelLayout.Edge.OPEN) not in CastleWalls.SEE_THROUGH

static func _web() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)]:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(point)
	return tool.commit()

## Gövdesi, gözleri, sekiz bacağı ve tutunduğu ip; ip y > 0, örümcek y <= 0'dadır.
static func _spider() -> ArrayMesh:
	var dark := Color("2b2338")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := func(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
		tool.set_color(color)
		tool.set_normal((c - a).cross(b - a).normalized())
		for point: Vector3 in [a, b, c]:
			tool.add_vertex(point)
	var ball := func(at: Vector3, r: float, color: Color) -> void:
		for i in 6:
			var p := at + Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * r
			var q := at + Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0)) * r
			leaf.call(at + Vector3.UP * r, p, q, color)
			leaf.call(at + Vector3.DOWN * r, q, p, color)
	ball.call(Vector3(0, -0.055, 0), 0.055, dark)
	ball.call(Vector3(0, -0.118, 0.014), 0.034, dark)
	for side: float in [-1.0, 1.0]:
		ball.call(Vector3(side * 0.014, -0.126, 0.040), 0.012, Color.WHITE)
	for i in 8:
		var way := Vector3(cos(TAU * (i + 0.5) / 8.0), 0, sin(TAU * (i + 0.5) / 8.0))
		var hip := Vector3(0, -0.085, 0) + way * 0.025
		var knee := Vector3(0, -0.02, 0) + way * 0.105
		var wide := way.cross(Vector3.UP) * 0.007
		leaf.call(hip - wide, knee, hip + wide, dark)
		leaf.call(knee - wide, Vector3(0, -0.155, 0) + way * 0.125, knee + wide, dark)
	for way: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var wide := way * 0.003
		leaf.call(-wide, Vector3.UP - wide, Vector3.UP + wide, Color("9e9eae"))
		leaf.call(-wide, Vector3.UP + wide, wide, Color("9e9eae"))
	return tool.commit()
