class_name Particles
extends RefCounted
## Parçacıkların ortak kurulumu. Hepsi köşeli küçük mesh'lerdir, doku kullanmaz.

## Gözün bundan yakınındaki hız çizgisi ve cam soluklaşır, kırık ve yıldız silinir: birkaç cm ötede ekranı kaplarlardı.
## Saydam olmayan nokta nokta silinir, o yüzden ancak dibe girince başlar.
const IN_FACE := 0.6     # m
const SOLID_IN_FACE := 0.3
const CLIP := 0.1        # m, kamera bundan yakındakini keser
const CONFETTI: Array[Color] = [Color("ff4f6d"), Color("ffd23f"), Color("3fd0ff"), Color("6ee06a"), Color("c07aff")]

static var _kept: Dictionary[Array, Resource] = {}

## Aynı anahtarla istenen mesh, boya veya hareket bir kez kurulur ve elde tutulur. Her efekt kendininkini kurup
## silseydi, efekt her çıktığında gölgelendiricisi yeniden derlenir, oyun bir an takılırdı.
static func keep(key: Array, build: Callable) -> Resource:
	if not _kept.has(key):
		_kept[key] = build.call()
	return _kept[key]

## Hareketi (`process_material`) yalnızca bu düğümündür, sonradan değiştirilebilir.
static func make(amount: int, lifetime: float, mesh: Mesh, color: Color) -> GPUParticles3D:
	return _node(amount, lifetime, mesh, glow(color), _motion())

static func _node(amount: int, lifetime: float, mesh: Mesh, paint: Material, motion: ParticleProcessMaterial) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.draw_pass_1 = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.material_override = paint
	p.process_material = motion
	return p

## Belirip küçülerek söner.
static func _motion() -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.scale_curve = _curve([Vector2(0.0, 0.2), Vector2(0.12, 1.0), Vector2(0.6, 0.85), Vector2(1.0, 0.0)])
	return m

## Kenarları yumuşak, yükseldikçe büyüyüp dağılan duman veya buğu. `size` en büyük hâlinin çapıdır (m).
## Kameraya `near` metreden yakın olan soluklaşır, burnunun dibindeki duman oyuncunun önünü kapatmaz.
static func smoke(amount: int, lifetime: float, size: float, color: Color, near := 1.2) -> GPUParticles3D:
	return _node(amount, lifetime, _quad(size), _smoke_paint(color, near), _drift())

static func _quad(size: float) -> Mesh:
	return keep([&"quad", size], func() -> Mesh:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * size
		return quad)

static func _drift() -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.scale_curve = _curve([Vector2(0.0, 0.25), Vector2(1.0, 1.0)])
	m.color_ramp = ramp([0.0, 0.15, 0.5, 1.0], [Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	m.scale_min = 0.6
	m.scale_max = 1.0
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.direction = Vector3.UP
	m.gravity = Vector3.ZERO
	return m

## Bir kez patlayıp kendini siler.
static func burst(parent: Node, at: Vector3, amount: int, lifetime: float, mesh: Mesh, color: Color, speed: float, gravity := 6.0) -> GPUParticles3D:
	return _once(parent, at, _node(amount, lifetime, mesh, glow(color), keep([&"burst", speed, gravity], func() -> Resource:
		var m := _motion()
		m.direction = Vector3.UP
		m.spread = 65.0
		m.initial_velocity_min = speed * 0.5
		m.initial_velocity_max = speed
		m.gravity = Vector3.DOWN * gravity
		m.angular_velocity_min = -360.0
		m.angular_velocity_max = 360.0
		m.angle_min = -180.0
		m.angle_max = 180.0
		return m)))

## Kendi çevresinde dönerek savrulan altınlar. Kameranın dibindeki soluklaşır.
static func coins(amount: int, lifetime: float) -> GPUParticles3D:
	var m := _motion()
	m.particle_flag_rotate_y = true
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -720.0
	m.angular_velocity_max = 720.0
	m.gravity = Vector3.DOWN * 9.0
	return _node(amount, lifetime, _coin(), ink(Color.WHITE, 1.6), m)

## Bir kez fışkıran altınlar; kendini siler.
static func coin_burst(parent: Node, at: Vector3, amount: int, speed: float) -> void:
	var p := coins(amount, 1.2)
	p.process_material = keep([&"coin burst", speed], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material
		m.direction = Vector3.UP
		m.spread = 65.0
		m.initial_velocity_min = speed * 0.5
		m.initial_velocity_max = speed
		return m)
	_once(parent, at, p)

static func _coin() -> Mesh:
	return keep([&"coin"], func() -> Mesh:
		var pen := LowPoly.new()
		pen.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		pen.slab(LowPoly.disc(Vector2.ZERO, 0.075, 12), -0.010, 0.010, Color("d18a1c"))
		pen.slab(LowPoly.disc(Vector2.ZERO, 0.054, 12), -0.013, 0.013, Color("ffd84a"))
		return pen.commit())

## Bir kez çıkıp dağılan yumuşak toz veya buğu; kendini siler. `size` en büyük hâlinin çapıdır (m), `way` düğümün
## kendi eksenindedir.
static func puff(parent: Node, at: Vector3, amount: int, size: float, color: Color, speed: float, way := Vector3.UP, spread := 85.0, near := 1.2) -> GPUParticles3D:
	return _once(parent, at, _node(amount, 0.9, _quad(size), _smoke_paint(color, near), keep([&"puff", size, speed, way, spread], func() -> Resource:
		var m := _drift()
		# Üst üste binip tek bir top gibi durmasınlar.
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = size * 0.35
		m.direction = way
		m.spread = spread
		m.initial_velocity_min = speed * 0.4
		m.initial_velocity_max = speed
		m.damping_min = speed
		m.damping_max = speed * 1.5
		return m)))

## Çarpma anında bir kez parlayan sivri yıldız ve çevresine saçılan küçükleri; hep kameraya bakar. `size` yarıçaptır (m).
static func flash(parent: Node, at: Vector3, size: float, color: Color) -> void:
	for layer: Array in [[1, 0.28, star_mesh(size, 9, 0.55), 0.0], [9, 0.55, star_mesh(size * 0.2), size * 6.0]]:
		var p := burst(parent, at, layer[0], layer[1], layer[2], color, layer[3], 0.0)
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD

## Savrulanın arkasında kalan hız çizgileri; `way` gittiği yön (birim), `size` çizginin boyu (m).
static func streaks(parent: Node, at: Vector3, amount: int, size: float, spread: float, way: Vector3, color: Color) -> void:
	var p := _once(parent, at, _node(amount, 0.32, keep([&"streak", size], func() -> Mesh:
		var line := BoxMesh.new()
		line.size = Vector3(size * 0.03, size, size * 0.03)
		return line), glow(color), keep([&"streaks", size, spread], func() -> Resource:
			var m := _motion()
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = spread
			m.direction = Vector3.UP
			m.spread = 4.0
			m.initial_velocity_min = size * 2.0
			m.initial_velocity_max = size * 4.0
			m.gravity = Vector3.ZERO
			return m)))
	# Parçacıklar düğümün +Y'sine gider; düğüm gidilen yöne yatırılır.
	p.global_basis = Basis(Quaternion(Vector3.UP, way))

static func _once(parent: Node, at: Vector3, p: GPUParticles3D) -> GPUParticles3D:
	p.one_shot = true
	# Açık doğan düğümü yeniden açmayı Godot yarıda kesme sayar, `finished` hiç gelmez.
	p.emitting = false
	p.explosiveness = 0.95
	p.top_level = true
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

## Bir kez fışkırıp süzülerek inen renkli kâğıtlar. `way`: fışkırdığı yön.
static func confetti(parent: Node, at: Vector3, amount: int, way: Vector3, speed: float, spread := 28.0) -> GPUParticles3D:
	return _once(parent, at, _node(amount, 3.4, _paper(), paper_paint(), keep([&"confetti", way, speed, spread], func() -> Resource:
		var m := ParticleProcessMaterial.new()
		m.color_initial_ramp = mixed(CONFETTI)
		m.scale_curve = _curve([Vector2(0.0, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.0)])
		m.scale_min = 0.7
		m.scale_max = 1.3
		m.direction = way
		m.spread = spread
		m.initial_velocity_min = speed * 0.4
		m.initial_velocity_max = speed
		m.damping_min = speed * 0.45
		m.damping_max = speed * 0.7
		m.gravity = Vector3.DOWN * 2.2
		m.angle_min = -180.0
		m.angle_max = 180.0
		m.angular_velocity_min = -420.0
		m.angular_velocity_max = 420.0
		m.particle_flag_rotate_y = true
		m.turbulence_enabled = true
		m.turbulence_noise_strength = 0.8
		m.turbulence_noise_scale = 3.0
		m.turbulence_influence_min = 0.03
		m.turbulence_influence_max = 0.10
		return m)))

static func _paper() -> Mesh:
	return keep([&"paper"], func() -> Mesh:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.06, 0.10)
		return quad)

static func paper_paint() -> StandardMaterial3D:
	return keep([&"paper paint"], func() -> Material:
		var m := _inked(Color.WHITE)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)

## Parçacıkların rengi bu listeden rastgele seçilsin diye.
static func mixed(colors: Array[Color]) -> GradientTexture1D:
	return keep([&"mixed", colors], func() -> Resource:
		var texture := GradientTexture1D.new()
		texture.gradient = Gradient.new()
		texture.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var offsets := PackedFloat32Array()
		for i in colors.size():
			offsets.append(float(i) / colors.size())
		texture.gradient.offsets = offsets
		texture.gradient.colors = PackedColorArray(colors)
		return texture)

## Köşeli alev topları: sarı doğar, kızararak söner. `size` en büyük hâlinin yarıçapıdır (m).
static func fire(amount: int, lifetime: float, size: float) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.color_ramp = ramp([0.0, 0.16, 0.5, 1.0], [Color("fff0a0"), Color("ffb42e"), Color("f2601a"), Color("a3200c")])
	m.scale_curve = _curve([Vector2(0.0, 0.25), Vector2(0.55, 1.0), Vector2(1.0, 0.0)])
	m.scale_min = 0.5
	m.scale_max = 1.0
	m.angle_min = -180.0
	m.angle_max = 180.0
	return _node(amount, lifetime, puff_mesh(size), _inked(Color.WHITE), m)

static func glow(color: Color) -> StandardMaterial3D:
	return keep([&"glow", color], func() -> Material:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_fade_near(m, IN_FACE if color.a < 1.0 else SOLID_IN_FACE)
		return m)

## Işık alan düz renk; kırık parçaları karanlık odada parlamasın.
static func matte(color: Color) -> StandardMaterial3D:
	return keep([&"matte", color], func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.35
		_fade_near(m, SOLID_IN_FACE)
		return m)

## Işık almayan boya; `color` ile parçacığın veya mesh'in kendi rengi çarpılır.
static func _inked(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	return m

## Kendi renkleri olan mesh'in (nota) boyası; kameranın dibinde soluklaşır.
static func ink(color: Color, near: float) -> StandardMaterial3D:
	return keep([&"ink", color, near], func() -> Material:
		var m := _inked(color)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		_fade_near(m, near)
		return m)

static func _smoke_paint(color: Color, near: float) -> StandardMaterial3D:
	return keep([&"smoke", color, near], func() -> Material:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = color
		m.albedo_texture = soft_dot()
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_fade_near(m, near)
		# Duvara girince kenarı kesilmesin.
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.25
		return m)

static func _fade_near(m: StandardMaterial3D, near: float) -> void:
	var solid := m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER if solid else BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = minf(maxf(near * 0.25, CLIP), near * 0.5)
	m.distance_fade_max_distance = near

## Ortası dolu, kenarı eriyen beyaz benek.
static func soft_dot() -> GradientTexture2D:
	return keep([&"dot"], func() -> Resource:
		var dot := GradientTexture2D.new()
		dot.gradient = ramp([0.0, 0.45, 1.0], [Color.WHITE, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0)]).gradient
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
		return dot)

static func ramp(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture1D:
	return keep([&"ramp", offsets, colors], func() -> Resource:
		var texture := GradientTexture1D.new()
		texture.gradient = Gradient.new()
		texture.gradient.offsets = offsets
		texture.gradient.colors = colors
		return texture)

## Tam boyda doğup incelerek biten iz.
static func fading() -> CurveTexture:
	return _curve([Vector2(0.0, 1.0), Vector2(1.0, 0.1)])

static func _curve(points: PackedVector2Array) -> CurveTexture:
	return keep([&"curve", points], func() -> Resource:
		var texture := CurveTexture.new()
		texture.curve = Curve.new()
		for point in points:
			texture.curve.add_point(point)
		texture.width = 32
		return texture)

static func box_mesh(size: float) -> Mesh:
	return keep([&"box", size], func() -> Mesh:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * size
		return mesh)

static func puff_mesh(size: float) -> Mesh:
	return keep([&"ball", size], func() -> Mesh:
		var mesh := SphereMesh.new()
		mesh.radius = size
		mesh.height = size * 2.0
		mesh.radial_segments = 8
		mesh.rings = 4
		return mesh)

## Kırılan camın veya porselenin sivri parçası.
static func shard_mesh(size: float) -> Mesh:
	return keep([&"shard", size], func() -> Mesh:
		var mesh := PrismMesh.new()
		mesh.size = Vector3(size * 0.8, size, size * 0.18)
		mesh.left_to_right = 0.25
		return mesh)

## 1 m boyunda sekizlik nota. Her zeminde okunsun diye koyu kenarlıdır; ortası boyasının rengini alır.
static func note_mesh() -> Mesh:
	return keep([&"note"], func() -> Mesh:
		var head := PackedVector2Array()
		for i in 12:
			head.append(Vector2(-0.12, -0.31) + (Vector2.RIGHT.rotated(TAU * i / 12.0) * Vector2(0.18, 0.125)).rotated(0.35))
		var stem := PackedVector2Array([
			Vector2(-0.015, -0.3), Vector2(0.055, -0.3), Vector2(0.055, 0.25), Vector2(0.17, 0.14), Vector2(0.22, -0.04),
			Vector2(0.28, 0.12), Vector2(0.20, 0.31), Vector2(0.055, 0.475), Vector2(-0.015, 0.475),
		])
		return framed_mesh(Geometry2D.merge_polygons(head, stem)[0], 0.05))

## Koyu kenarlı düz şekil; ortası boyasının rengini alır, yüzü +Z'ye bakar.
static func framed_mesh(outline: PackedVector2Array, rim: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := Geometry2D.offset_polygon(outline, rim, Geometry2D.JOIN_ROUND)[0]
	for layer: Array in [[edge, Color("1a1428"), 0.0], [outline, Color.WHITE, rim * 0.3]]:
		var points: PackedVector2Array = layer[0]
		tool.set_color(layer[1])
		for i in Geometry2D.triangulate_polygon(points):
			tool.add_vertex(Vector3(points[i].x, points[i].y, layer[2]))
	return tool.commit()

## Dört köşeli yıldız; iki yüzünden de görünür.
static func star_mesh(size: float, points := 4, inner := 0.32) -> Mesh:
	return keep([&"star", size, points, inner], func() -> Mesh: return flat_mesh(star(size, points, inner)))

static func star(size: float, points: int, inner: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in points * 2:
		outline.append(Vector2.DOWN.rotated(i * PI / points) * size * (1.0 if i % 2 == 0 else inner))
	return outline

static func arrow_mesh(direction := 1.0, size := 0.07) -> Mesh:
	return keep([&"arrow", direction, size], func() -> Mesh: return flat_mesh(PackedVector2Array([
		Vector2(0, size * direction), Vector2(size, 0), Vector2(size * 0.35, 0), Vector2(size * 0.35, -size * direction),
		Vector2(-size * 0.35, -size * direction), Vector2(-size * 0.35, 0), Vector2(-size, 0),
	]), true))

static func heart_mesh(size: float) -> Mesh:
	return keep([&"heart", size], func() -> Mesh:
		var outline := PackedVector2Array()
		for i in 18:
			var t := TAU * i / 18.0
			outline.append(Vector2(sin(t) ** 3 * 16.0, 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) * size / 16.0)
		return flat_mesh(outline, true))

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
