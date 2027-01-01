class_name Gargoyles
extends Node3D
## Avluya bakan duvarların çörtenleri: uykulu kedi, boynunu uzatmış kaz, saat gözlü baykuş, yarasa, soprano maskesi, ahtapot,
## penguen, kutudan fırlamış soytarı, kurbağa, ejderha başı. Hangisi olduğu temada yazar (`CastleTheme.gargoyle`); modellerini
## assets/_build/gargoyles.py çizer. Duvar parçalarının birleştiği yerde, birinci katın kirişinden uzanırlar; kapının, sancağın,
## ağacın ve merdivenin önüne, üst katın sütununa ve köprüsüne gelmezler, altları da boştur. Yağmurlu şatoda kazın ağzından saçağın suyu dökülür, altında birikir (`Puddles`).
## Çarpışmaları yoktur, yukarıdadırlar; dibine sokulan devin gözüne girmesin diye o sıra çizilmezler.

const UP := LevelLayout.STOREY - 0.12      # m, konsolun üstü
const REACH := AABB(Vector3(-0.72, -0.90, -0.10), Vector3(1.44, 2.05, 1.25))   # m, başlangıcına göre kapladığı yer
const APART := 7.5                         # m, aynı avluda ikisinin arası
const FROM_TREE := 2.3                     # m, ağacın gövdesinden
const SEEN := 55.0                         # m
const TOO_CLOSE := 1.6                     # m, bundan yakındaki göze çizilmez
const GLOW := 1.5                          # gözlerinin, köz ve mantarların ışığı
const SPOUTING := &"gargoyle_goose"
const MOUTH := Vector3(0.0, 0.31, 0.87)    # kazın gagası, başlangıcına göre
const PUSH := 0.55                         # m/s, suyun çıkışı
const FALL := 9.8
const POOL := Vector2(1.25, 0.95)          # m, dökülen suyun biriktiği yer

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	if theme.gargoyle == &"":
		return
	var spots := places(layout)
	var mesh := LowPoly.model(StringName("decor/%s" % theme.gargoyle))
	var paint := Railings.paint(theme, mesh)
	paint.set_shader_parameter(&"light", GLOW)
	for spot in spots:
		var one := MeshInstance3D.new()
		one.mesh = mesh
		one.material_override = paint
		one.layers = CastlePaint.OUTER_LAYER
		one.visibility_range_begin = TOO_CLOSE
		one.visibility_range_end = SEEN
		one.transform = spot
		add_child(one)
	if is_spouting(theme):
		for spot in spots:
			add_child(_stream(spot))
			add_child(_splash(landing(spot)))

static func is_spouting(theme: CastleTheme) -> bool:
	return theme.gargoyle == SPOUTING and theme.weather == CastleTheme.Weather.DRIZZLE

## Çörtenlerin yerleri: duvarın yüzünde, +Z'leri avluya.
static func places(layout: LevelLayout) -> Array[Transform3D]:
	var facades: Dictionary[Array, CastleWalls.Face] = {}
	for face in CastleWalls.faces(layout):
		if face.key.x == 0 and face.front and face.front.open_sky and face.front.level == 0:
			facades[[face.key, face.at.basis.z.round()]] = face
	var taken := WallHangings.in_use(layout)
	var trees := layout.pieces.filter(func(p: LevelLayout.Piece) -> bool: return "tree" in String(p.model))
	var out: Array[Transform3D] = []
	for place in facades:
		var face := facades[place]
		var along := Vector4i(0, 0, 0, 1)
		var other: CastleWalls.Face = facades.get([face.key + along, place[1]])
		if other == null or _has_door(layout, face) or _has_door(layout, other) or _is_held_above(layout, face.key):
			continue
		var at := Transform3D(face.at.basis, (face.at.origin + other.at.origin) / 2.0).translated_local(Vector3(0.0, UP, LevelLayout.WALL))
		var box := at * REACH
		if taken.any(box.intersects) or out.any(func(o: Transform3D) -> bool: return o.origin.distance_to(at.origin) < APART):
			continue
		if trees.any(func(p: LevelLayout.Piece) -> bool: return Vector2(p.pos.x - at.origin.x, p.pos.z - at.origin.z).length() < FROM_TREE):
			continue
		if not YardMeadow.is_free(layout, face.front, Vector2(landing(at).x, landing(at).z), [], POOL.y * 0.5):
			continue
		out.append(at)
	return out

static func _has_door(layout: LevelLayout, face: CastleWalls.Face) -> bool:
	return LevelLayout.PASSAGES.has(layout.edges[face.key])

## Parçayla bir sonrakinin birleştiği yerin üstünde sütun veya köprünün korkuluğu mu duruyor: üst katın duvarı orada biter, döner veya ayrılır.
static func _is_held_above(layout: LevelLayout, key: Vector4i) -> bool:
	var seam := key.w + 1
	for side: int in [key.z - 1, key.z]:
		if layout.edges.has(Vector4i(1, 1 - key.y, seam, side)):
			return true
	return _is_wall(layout, Vector4i(1, key.y, key.z, key.w)) != _is_wall(layout, Vector4i(1, key.y, key.z, seam))

static func _is_wall(layout: LevelLayout, key: Vector4i) -> bool:
	return layout.edges.has(key) and layout.edges[key] not in [LevelLayout.Edge.OPEN, LevelLayout.Edge.RAIL]

## Suyun yere değdiği yer.
static func landing(spot: Transform3D) -> Vector3:
	var mouth := spot * MOUTH
	var ground := spot.origin.y - UP + YardMeadow.GROUND
	return Vector3(mouth.x, ground, mouth.z) + spot.basis.z * PUSH * sqrt(2.0 * (mouth.y - ground) / FALL)

## Dökülen suyun birikintileri.
static func pools(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for spot in places(layout):
		out.append(Transform3D(spot.basis.scaled_local(Vector3(POOL.x, 1.0, POOL.y)), landing(spot) + Vector3.UP * Puddles.LIFT))
	return out

const ROWS := 16
const SIDES := 7

## Ağızdan yere inen su: düştükçe incelip dağılan boru. UV'nin boyu saniyedir; gölgelendirici onu akıtır.
func _stream(spot: Transform3D) -> MeshInstance3D:
	var mouth := MOUTH
	var last := spot.affine_inverse() * landing(spot)
	var time := sqrt(2.0 * (mouth.y - last.y) / FALL)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ROWS + 1:
		var t := time * i / ROWS
		var middle := mouth + Vector3(0.0, -FALL * t * t / 2.0, PUSH * t)
		var wide := lerpf(0.046, 0.074, float(i) / ROWS)
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var way := Vector3(cos(a), 0.0, sin(a))
			tool.set_normal(way)
			tool.set_uv(Vector2(float(k) / SIDES, t))
			tool.add_vertex(middle + way * wide)
	for i in ROWS:
		for k in SIDES:
			var a := i * (SIDES + 1) + k
			var b := a + SIDES + 1
			for corner: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(corner)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = Particles.keep([&"spout"], func() -> Resource:
		var m := ShaderMaterial.new()
		m.shader = preload("../materials/spout.gdshader")
		return m)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = SEEN
	node.transform = spot
	return node

func _splash(at: Vector3) -> GPUParticles3D:
	var drops := Particles.smoke(26, 0.34, 0.085, Puddles.DROP, 0.6)
	var motion: ParticleProcessMaterial = drops.process_material
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.07
	motion.spread = 48.0
	motion.initial_velocity_min = 0.7
	motion.initial_velocity_max = 1.5
	motion.gravity = Vector3.DOWN * 7.0
	drops.position = at + Vector3.UP * 0.04
	drops.visibility_aabb = AABB(Vector3(-0.6, -0.1, -0.6), Vector3(1.2, 0.8, 1.2))
	drops.visibility_range_end = 24.0
	return drops
