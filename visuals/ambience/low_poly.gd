class_name LowPoly
extends RefCounted
## Kodla kurulan küçük süslerin kalemi: levha, çubuk, tornalanmış gövde, ip ve zincir. Köşeler kendi rengini taşır.

const ROPE := Color("8d7450")
const IRON := Color("4b4d58")
const PATCH := 16.0           # m, büyük salonda birlikte çizilen parçanın boyu

## Bundan sonra çizilenin yeri ve duruşu.
var place := Transform3D.IDENTITY
## Verilirse köşenin saydamlığı, bu yükseklikten kaç metre aşağıda olduğunu taşır; gölgelendirici onunla sallar.
var hung_at := INF

var _tool := SurfaceTool.new()

func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func commit() -> ArrayMesh:
	return _tool.commit()

## Köşelerin rengini gösteren, ışık alan ortak boya.
static func paint() -> StandardMaterial3D:
	return Particles.keep([&"low poly"], func() -> Resource:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		return m)

## Toprağınki parlamaz: alçaktaki ay yolun kenarını ağartmasın.
static func earth() -> StandardMaterial3D:
	return Particles.keep([&"low poly earth"], func() -> Resource:
		var m: StandardMaterial3D = paint().duplicate()
		m.roughness = 1.0
		m.metallic_specular = 0.1
		return m)

## Tek parça modelin mesh'i.
static func model(key: StringName) -> Mesh:
	var scene := LevelKit.create(key)
	var mesh := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	return mesh

## Modelin resmini ve cilasını, onu boyayacak gölgelendiriciye verir.
static func wear(skin: ShaderMaterial, mesh: Mesh) -> void:
	var own := mesh.surface_get_material(0) as BaseMaterial3D
	skin.set_shader_parameter(&"atlas", own.albedo_texture)
	skin.set_shader_parameter(&"finish", own.roughness_texture)

## Aynı şeyden çok sayıda; hepsi tek seferde çizilir. `colors` verilirse sırayla gölgelendiriciye gider (INSTANCE_CUSTOM),
## `tints` köşelerin rengiyle çarpılır.
static func many(mesh: Mesh, spots: Array[Transform3D], skin: Material = paint(), colors: Array[Color] = [], shadows := false, tints: Array[Color] = []) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = not colors.is_empty()
	# Vulkan bilmeyen eski kartlarda, rengi verilmeyen parça simsiyah çizilir.
	node.multimesh.use_colors = node.multimesh.use_custom_data or not tints.is_empty()
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = spots.size()
	for i in spots.size():
		node.multimesh.set_instance_transform(i, spots[i])
		if node.multimesh.use_colors:
			node.multimesh.set_instance_color(i, tints[i % tints.size()] if tints else Color.WHITE)
		if colors:
			node.multimesh.set_instance_custom_data(i, colors[i % colors.size()].srgb_to_linear())
	node.material_override = skin
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## `many` gibi, ama her odanınki ayrı çizilir.
static func many_by_room(layout: LevelLayout, mesh: Mesh, spots: Array[Transform3D], skin: Material = paint(), colors: Array[Color] = [], shadows := false) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	for part in _parts(layout, spots):
		var at: Array[Transform3D] = []
		var own: Array[Color] = []
		for i in part:
			at.append(spots[i])
			if colors:
				own.append(colors[i % colors.size()])
		out.append(many(mesh, at, skin, own, shadows))
	return out

## Yerleri odalarına, büyük salonu da parçalara ayırır.
static func by_room(layout: LevelLayout, spots: Array) -> Array:
	return _parts(layout, spots).map(func(part: PackedInt32Array) -> Array[Transform3D]:
		var at: Array[Transform3D] = []
		for i in part:
			at.append(spots[i])
		return at)

## Birlikte çizileceklerin sıraları. Bakılmayan odanınki çizilmesin, uzaktaki hafiflesin; eski kartlarda da hepsi yanındaki
## meşaleden ışık alsın: orada birlikte çizilenlere en çok on altı lamba vurur.
static func _parts(layout: LevelLayout, spots: Array) -> Array[PackedInt32Array]:
	var parts: Dictionary[Array, PackedInt32Array] = {}
	for i in spots.size():
		var at: Vector3 = spots[i].origin
		var key := [layout.room_at(at + Vector3.UP * 0.3), floori(at.x / PATCH), floori(at.z / PATCH)]
		if not parts.has(key):
			parts[key] = PackedInt32Array()
		parts[key].append(i)
	return parts.values()

func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var p := place * a
	var q := place * b
	var r := place * c
	_tool.set_color(color)
	_tool.set_normal((r - p).cross(q - p).normalized())
	for point: Vector3 in [p, q, r]:
		if hung_at < INF:
			_tool.set_color(Color(color, clampf(hung_at - point.y, 0.0, 1.0)))
		_tool.add_vertex(point)

## Kurabiye gibi: `outline` (x, z) biçiminde, `low` ile `high` arasında, kenarları biraz koyu.
func slab(outline: PackedVector2Array, low: float, high: float, color: Color) -> void:
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var triangles := Geometry2D.triangulate_polygon(outline)
	for i in range(0, triangles.size(), 3):
		var a := outline[triangles[i]]
		var b := outline[triangles[i + 1]]
		var c := outline[triangles[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			b = outline[triangles[i + 2]]
			c = outline[triangles[i + 1]]
		triangle(Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), Vector3(c.x, high, c.y), color)
		triangle(Vector3(a.x, low, a.y), Vector3(c.x, low, c.y), Vector3(b.x, low, b.y), color)
	var side := color.darkened(0.25)
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		triangle(Vector3(p.x, low, p.y), Vector3(q.x, low, q.y), Vector3(q.x, high, q.y), side)
		triangle(Vector3(p.x, low, p.y), Vector3(q.x, high, q.y), Vector3(p.x, high, p.y), side)

## Duvara paralel levha. `outline`: (x, y), yukarısı +Y; `near` ile `far` arasında kalınlaşır (z).
func board(outline: PackedVector2Array, near: float, far: float, color: Color) -> void:
	var before := place
	place = before * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	var flat := PackedVector2Array()
	for p in outline:
		flat.append(Vector2(p.x, -p.y))
	slab(flat, near, far, color)
	place = before

func box(rect: Rect2, near: float, far: float, color: Color) -> void:
	board(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), near, far, color)

func bar(from: Vector2, to: Vector2, width: float, near: float, far: float, color: Color) -> void:
	var side := (to - from).normalized().orthogonal() * width / 2.0
	board(PackedVector2Array([from - side, to - side, to + side, from + side]), near, far, color)

func strip(from: Vector2, to: Vector2, width: float, low: float, high: float, color: Color) -> void:
	var side := (to - from).normalized().orthogonal() * width / 2.0
	slab(PackedVector2Array([from - side, to - side, to + side, from + side]), low, high, color)

## Ekseni Y olan döner gövde. `profile`: (yarıçap, y), yukarıdan aşağıya.
func lathe(profile: PackedVector2Array, sides: int, color: Color) -> void:
	for i in profile.size() - 1:
		for k in sides:
			var way := Vector2.RIGHT.rotated(TAU * k / sides)
			var next := Vector2.RIGHT.rotated(TAU * (k + 1) / sides)
			var a := _around(profile[i], way)
			var b := _around(profile[i], next)
			var c := _around(profile[i + 1], next)
			var d := _around(profile[i + 1], way)
			if profile[i].x > 0.0:
				triangle(a, c, b, color)
			if profile[i + 1].x > 0.0:
				triangle(a, d, c, color)

func ball(at: Vector3, radius: float, sides: int, color: Color) -> void:
	var profile := PackedVector2Array()
	for i in 5:
		profile.append(Vector2(sin(PI * i / 4.0) if i % 4 else 0.0, cos(PI * i / 4.0)) * radius)
	var before := place
	place = place.translated_local(at)
	lathe(profile, sides, color)
	place = before

func rope(length: float, width := 0.014, color := ROPE) -> void:
	lathe(PackedVector2Array([Vector2(width / 2.0, 0.0), Vector2(width / 2.0, -length)]), 4, color)

func chain(length: float) -> void:
	var before := place
	for i in roundi(length / 0.06):
		place = before * Transform3D(Basis(Vector3.UP, PI / 2.0 * (i % 2)), Vector3.DOWN * (i * 0.06 + 0.035))
		slab(PackedVector2Array([Vector2(-0.022, -0.006), Vector2(0.022, -0.006), Vector2(0.022, 0.006), Vector2(-0.022, 0.006)]), -0.038, 0.038, IRON)
	place = before

## `lobes`: kenarı kaç yerinden dışarı taşar.
static func disc(center: Vector2, radius: float, points: int, wobble := 0.0, lobes := 3.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points:
		var turn := TAU * i / points
		out.append(center + Vector2.RIGHT.rotated(turn) * radius * (1.0 + wobble * sin(turn * lobes) + wobble * 0.4 * cos(turn * 2.0)))
	return out

static func _around(p: Vector2, way: Vector2) -> Vector3:
	return Vector3(way.x * p.x, p.y, way.y * p.x)
