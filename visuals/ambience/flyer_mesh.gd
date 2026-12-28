class_name FlyerMesh
extends RefCounted
## Uçanların köşeli mesh'leri, boyası ve sürüsü. +Z ileri, kanatlar ±X. Köşe rengi örneğin rengiyle çarpılır.

const DIM := Color(0.62, 0.62, 0.62)
const BEAK := Color(1.6, 0.8, 0.2)
const FIRE := Color(1.0, 1.0, 1.0, 0.0)      # saydamlığı 0 olan köşe alevdir, ancak üflerken görünür
const MOUTH := Vector3(0, 0.15, 0.98)

static func build(kind: CastleTheme.Flyer) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		CastleTheme.Flyer.GULL: _bird(tool, 0.78, 0.12, 0.34)
		CastleTheme.Flyer.GOOSE: _bird(tool, 0.85, 0.34, 0.42)
		CastleTheme.Flyer.DRAKE: _drake(tool)
		CastleTheme.Flyer.BALLOON: _balloon(tool)
		_: _bat(tool, 1.0)
	return tool.commit()

static func moth() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_leaf(tool, [Vector3(0, 0, 0.01), Vector3(side * 0.045, 0, 0.025), Vector3(side * 0.035, 0, -0.022)], Color.WHITE)
	return tool.commit()

## Başın çevresinde dönen tombul civciv.
static func chick() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body(tool, Vector3(0, 0.0, -0.075), Vector3(0, 0.0, 0.06), 0.048, 0.048, Color.WHITE)
	_body(tool, Vector3(0, 0.045, 0.0), Vector3(0, 0.05, 0.085), 0.038, 0.038, Color.WHITE)
	_body(tool, Vector3(0, 0.045, 0.06), Vector3(0, 0.04, 0.115), 0.013, 0.013, BEAK)
	for side: float in [-1.0, 1.0]:
		_leaf(tool, [Vector3(side * 0.02, 0.015, 0.03), Vector3(side * 0.12, 0.02, 0.01), Vector3(side * 0.02, 0.01, -0.045)], DIM)
	return tool.commit()

## Boş sürü; her örneğin yeri, rengi ve uçuşu (`custom_data`, anlamı `flyer.gdshader` içinde) sonra verilir.
static func swarm(parent: Node, mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.use_colors = true
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func wings(size: float, flap: float, glide: float, jitter: float, rise: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("flyer.gdshader")
	m.set_shader_parameter(&"size", size)
	m.set_shader_parameter(&"flap", flap)
	m.set_shader_parameter(&"glide", glide)
	m.set_shader_parameter(&"jitter", jitter)
	m.set_shader_parameter(&"rise", rise)
	m.set_shader_parameter(&"mouth", MOUTH)
	return m

static func _leaf(tool: SurfaceTool, points: Array[Vector3], color: Color) -> void:
	tool.set_color(color)
	tool.set_normal((points[2] - points[0]).cross(points[1] - points[0]).normalized())
	for point in points:
		tool.add_vertex(point)

## İki ucu sivri, dört yüzlü gövde.
static func _body(tool: SurfaceTool, tail: Vector3, nose: Vector3, width: float, tall: float, color: Color) -> void:
	var middle := tail.lerp(nose, 0.6)
	var ring: Array[Vector3] = [middle + Vector3(0, tall, 0), middle + Vector3(width, 0, 0), middle - Vector3(0, tall, 0), middle - Vector3(width, 0, 0)]
	for i in 4:
		var shade := color if i in [0, 3] else color * DIM
		_leaf(tool, [nose, ring[(i + 1) % 4], ring[i]], shade)
		_leaf(tool, [tail, ring[i], ring[(i + 1) % 4]], shade)

static func _bat(tool: SurfaceTool, size: float) -> void:
	_body(tool, Vector3(0, 0, -0.16) * size, Vector3(0, 0.02, 0.17) * size, 0.06 * size, 0.06 * size, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		_leaf(tool, [Vector3(side * 0.01, 0.05, 0.10) * size, Vector3(side * 0.05, 0.16, 0.09) * size, Vector3(side * 0.06, 0.03, 0.08) * size], Color.WHITE)
		var shoulder := Vector3(side * 0.03, 0.02, 0.08) * size
		var wrist := Vector3(side * 0.28, 0.05, 0.15) * size
		var tip := Vector3(side * 0.58, 0.0, 0.0) * size
		var notch := Vector3(side * 0.36, 0.01, -0.02) * size
		var finger := Vector3(side * 0.30, 0.0, -0.17) * size
		var inner := Vector3(side * 0.16, 0.01, -0.06) * size
		var root := Vector3(side * 0.03, 0.0, -0.15) * size
		_leaf(tool, [shoulder, wrist, inner], Color.WHITE)
		_leaf(tool, [shoulder, inner, root], DIM)
		_leaf(tool, [wrist, tip, notch], Color.WHITE)
		_leaf(tool, [wrist, notch, finger], DIM)
		_leaf(tool, [wrist, finger, inner], Color.WHITE)

## `span` tek kanadın, `neck` boynun boyu (m).
static func _bird(tool: SurfaceTool, span: float, neck: float, chord: float) -> void:
	_body(tool, Vector3(0, 0, -0.34), Vector3(0, 0.03, 0.24), 0.10, 0.09, Color.WHITE)
	_body(tool, Vector3(0, 0.03, 0.16), Vector3(0, 0.07, 0.26 + neck), 0.045, 0.045, Color.WHITE)
	_leaf(tool, [Vector3(-0.025, 0.07, 0.23 + neck), Vector3(0.0, 0.06, 0.36 + neck), Vector3(0.025, 0.07, 0.23 + neck)], BEAK)
	_leaf(tool, [Vector3(0, 0.0, -0.26), Vector3(-0.11, 0, -0.48), Vector3(0.11, 0, -0.48)], DIM)
	for side: float in [-1.0, 1.0]:
		var elbow_front := Vector3(side * span * 0.48, 0.10, 0.13)
		var elbow_back := Vector3(side * span * 0.46, 0.08, 0.10 - chord * 0.75)
		var tip := Vector3(side * span, 0.02, -0.08)
		_leaf(tool, [Vector3(side * 0.05, 0.03, 0.14), elbow_front, elbow_back], Color.WHITE)
		_leaf(tool, [Vector3(side * 0.05, 0.03, 0.14), elbow_back, Vector3(side * 0.05, 0.02, 0.14 - chord)], Color.WHITE)
		_leaf(tool, [elbow_front, tip, elbow_back], DIM)

static func _drake(tool: SurfaceTool) -> void:
	_bat(tool, 2.1)
	_body(tool, Vector3(0, 0.02, 0.20), Vector3(0, 0.20, 0.78), 0.06, 0.06, Color.WHITE)
	_body(tool, Vector3(0, 0.17, 0.66), Vector3(0, 0.16, 1.02), 0.09, 0.07, Color.WHITE)
	_body(tool, Vector3(0, 0.06, -1.15), Vector3(0, 0.0, -0.12), 0.06, 0.06, DIM)
	for side: float in [-1.0, 1.0]:
		_leaf(tool, [Vector3(0, 0.05, -1.05), Vector3(side * 0.15, 0.06, -1.14), Vector3(0, 0.07, -1.38)], Color.WHITE)
	_body(tool, MOUTH, MOUTH + Vector3(0, -0.05, 0.85), 0.13, 0.13, FIRE)

static func _balloon(tool: SurfaceTool) -> void:
	const RINGS: Array[Vector2] = [Vector2(0.03, -0.42), Vector2(0.20, -0.24), Vector2(0.32, 0.02), Vector2(0.27, 0.26), Vector2(0.0, 0.40)]
	for i in RINGS.size() - 1:
		for side in 7:
			var a := TAU * side / 7.0
			var b := TAU * (side + 1) / 7.0
			var low := RINGS[i]
			var high := RINGS[i + 1]
			var shade := Color.WHITE * (0.70 + 0.10 * i)
			var corners: Array[Vector3] = [Vector3(cos(a) * low.x, low.y, sin(a) * low.x), Vector3(cos(a) * high.x, high.y, sin(a) * high.x), Vector3(cos(b) * high.x, high.y, sin(b) * high.x), Vector3(cos(b) * low.x, low.y, sin(b) * low.x)]
			_leaf(tool, [corners[0], corners[1], corners[2]], shade)
			_leaf(tool, [corners[0], corners[2], corners[3]], shade)
	_leaf(tool, [Vector3(-0.008, -0.42, 0), Vector3(0.008, -0.42, 0), Vector3(0.03, -1.35, 0.02)], DIM)
