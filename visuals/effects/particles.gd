class_name Particles
extends RefCounted
## Parçacıkların ortak kurulumu. Hepsi köşeli küçük mesh'lerdir, doku kullanmaz.

static var _materials: Dictionary[Color, StandardMaterial3D] = {}
static var _smokes: Dictionary[Color, StandardMaterial3D] = {}
static var _shrinks: CurveTexture
static var _grows: CurveTexture
static var _fades: GradientTexture1D
static var _dot: GradientTexture2D

static func make(amount: int, lifetime: float, mesh: Mesh, color: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.material_override = glow(color)
	var m := ParticleProcessMaterial.new()
	if _shrinks == null:
		_shrinks = _curve([Vector2(0.0, 0.2), Vector2(0.12, 1.0), Vector2(0.6, 0.85), Vector2(1.0, 0.0)])
	m.scale_curve = _shrinks
	p.process_material = m
	return p

## Kenarları yumuşak, yükseldikçe büyüyüp dağılan duman veya buğu. `size` en büyük hâlinin çapıdır (m).
static func smoke(amount: int, lifetime: float, size: float, color: Color) -> GPUParticles3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var p := make(amount, lifetime, quad, color)
	p.material_override = _smoke_paint(color)
	var m: ParticleProcessMaterial = p.process_material
	if _grows == null:
		_grows = _curve([Vector2(0.0, 0.25), Vector2(1.0, 1.0)])
		_fades = ramp([0.0, 0.15, 0.5, 1.0], [Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	m.scale_curve = _grows
	m.color_ramp = _fades
	m.scale_min = 0.6
	m.scale_max = 1.0
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.direction = Vector3.UP
	m.gravity = Vector3.ZERO
	return p

## Bir kez patlayıp kendini siler.
static func burst(parent: Node, at: Vector3, amount: int, lifetime: float, mesh: Mesh, color: Color, speed: float, gravity := 6.0) -> GPUParticles3D:
	var p := make(amount, lifetime, mesh, color)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3.UP
	m.spread = 65.0
	m.initial_velocity_min = speed * 0.5
	m.initial_velocity_max = speed
	m.gravity = Vector3.DOWN * gravity
	m.angular_velocity_min = -360.0
	m.angular_velocity_max = 360.0
	m.angle_min = -180.0
	m.angle_max = 180.0
	p.one_shot = true
	p.explosiveness = 0.95
	p.top_level = true
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

static func glow(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[color] = m
	return _materials[color]

static func _smoke_paint(color: Color) -> StandardMaterial3D:
	if not _smokes.has(color):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = color
		m.albedo_texture = soft_dot()
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		# Kameraya yapışan duman ekranı kaplamasın, duvara girince kenarı kesilmesin.
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 0.3
		m.distance_fade_max_distance = 1.2
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.25
		_smokes[color] = m
	return _smokes[color]

## Ortası dolu, kenarı eriyen beyaz benek.
static func soft_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.gradient = ramp([0.0, 0.45, 1.0], [Color.WHITE, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0)]).gradient
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
	return _dot

static func ramp(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture1D:
	var texture := GradientTexture1D.new()
	texture.gradient = Gradient.new()
	texture.gradient.offsets = offsets
	texture.gradient.colors = colors
	return texture

static func box_mesh(size: float) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	return mesh

static func puff_mesh(size: float) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh

static func coin_mesh() -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.07
	mesh.bottom_radius = 0.07
	mesh.height = 0.02
	mesh.radial_segments = 10
	mesh.rings = 0
	return mesh

## Dört köşeli yıldız; iki yüzünden de görünür.
static func star_mesh(size: float, points := 4, inner := 0.32) -> Mesh:
	var outline := PackedVector2Array()
	for i in points * 2:
		var r := size * (1.0 if i % 2 == 0 else inner)
		outline.append(Vector2.UP.rotated(i * PI / points) * r)
	return flat_mesh(outline)

static func arrow_mesh(direction := 1.0, size := 0.07) -> Mesh:
	return flat_mesh(PackedVector2Array([
		Vector2(0, size * direction), Vector2(size, 0), Vector2(size * 0.35, 0), Vector2(size * 0.35, -size * direction),
		Vector2(-size * 0.35, -size * direction), Vector2(-size * 0.35, 0), Vector2(-size, 0),
	]), true)

static func heart_mesh(size: float) -> Mesh:
	var outline := PackedVector2Array()
	for i in 18:
		var t := TAU * i / 18.0
		outline.append(Vector2(sin(t) ** 3 * 16.0, 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * size / 16.0)
	return flat_mesh(outline, true)

## Düz çizimi ince bir plakaya çevirir. `crossed` ise dik ikinci kopya da eklenir, her yandan görünür.
static func flat_mesh(outline: PackedVector2Array, crossed := false) -> Mesh:
	var points := PackedVector3Array()
	var triangles := Geometry2D.triangulate_polygon(outline)
	for copy in (2 if crossed else 1):
		for flip in 2:
			for i in range(0, triangles.size(), 3):
				for k: int in ([0, 1, 2] if flip == 0 else [0, 2, 1]):
					var p := outline[triangles[i + k]]
					points.append(Vector3(p.x, p.y, 0) if copy == 0 else Vector3(0, p.y, p.x))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func _curve(points: Array[Vector2]) -> CurveTexture:
	var texture := CurveTexture.new()
	texture.curve = Curve.new()
	for point in points:
		texture.curve.add_point(point)
	texture.width = 32
	return texture
