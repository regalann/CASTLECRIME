class_name FlowerBeds
extends Node3D
## Avludaki yuvarlak çiçek tarhı: içine çiçeklerle şatonun hayvanı ya da işareti yazılıdır (`FlowerFigures`). Her açık avluya,
## patikaların, kamyonetin ve eşyanın uzağında yer varsa bir tane dikilir; resmin altı avlunun ortasına bakar ki gelen
## düz görsün. Çarpışması yoktur: içinden geçilir, geçenin ayağının dibinde çiçekler yatar.
##
## Yerini plandan bulur. Çimin altında kalan yerde ot bitmez (`TrailMap`), yaban çiçeği çıkmaz.

const MODEL := &"decor/flower_bed"
const RADIUS := 2.20           # m, taşların dışı
const SIZES: Array[float] = [1.0, 0.88, 0.76, 0.66]
const SPACE := 0.118           # m, iki çiçeğin arası
const PLANTED := 1.70          # m, resmin durduğu dairenin yarıçapı
const RIM: Array[float] = [1.79, 1.905]
const RIM_EACH := 4            # kenarda yan yana aynı renkten çiçek
const LOW := 0.030             # m, çiçeğin dibi
const FROM_ROAD := 0.30        # m
const FROM_WALL := 0.60        # m
const GAP := 0.35              # m, eşyayla arası
const SEEK := 0.5              # m, yer aranırken atılan adım
const SEEN := 60.0             # m

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	if not FlowerFigures.has(theme.door):
		return
	var mesh := LowPoly.model(MODEL)
	var ground := Railings.paint(theme, mesh)
	var paint := YardMeadow.paint(theme)
	paint.set_shader_parameter(&"glow", 0.05)
	_paints.append(paint)
	for spot in places(layout):
		var base := MeshInstance3D.new()
		base.mesh = mesh
		base.material_override = ground
		base.transform = spot
		base.visibility_range_end = SEEN
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(base)
		var flowers: Array[Transform3D] = []
		var colors: Array[Color] = []
		plant(theme.door, flowers, colors)
		for i in flowers.size():
			flowers[i] = spot * flowers[i]
		var bed := LowPoly.many(MeadowMesh.posy(), flowers, paint, colors)
		bed.visibility_range_end = SEEN
		add_child(bed)

var _paints: Array[ShaderMaterial] = []

func _process(_delta: float) -> void:
	for paint in _paints:
		paint.set_shader_parameter(&"feet", YardMeadow.feet(get_tree()))

## Tarhın ortasına göre çiçeklerin yerleri ve renkleri. Resmin üstü -Z'dedir.
static func plant(name: StringName, flowers: Array[Transform3D], colors: Array[Color]) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = String(name).hash()
	var figure := FlowerFigures.new(name)
	var ground := FlowerFigures.GROUNDS[name]
	var rows := ceili(PLANTED / (SPACE * 0.866))
	for j in range(-rows, rows + 1):
		for i in range(-rows - 1, rows + 2):
			var at := Vector2((i + 0.5 * absi(j % 2)) * SPACE, j * SPACE * 0.866)
			if at.length() > PLANTED:
				continue
			var color := figure.color_at(Vector2(at.x, -at.y), ground)
			at += Vector2(random.randf_range(-0.01, 0.01), random.randf_range(-0.01, 0.01))
			_sow(at, 1.0 if color == ground else 1.12, color, random, flowers, colors)
	for row in RIM.size():
		var count := roundi(TAU * RIM[row] / (SPACE * 1.08) / (RIM_EACH * 2.0)) * RIM_EACH * 2
		for k in count:
			_sow(Vector2.from_angle(TAU * (k + 0.5 * row) / count) * RIM[row], 1.05, FlowerFigures.RIMS[name][k / RIM_EACH % 2], random, flowers, colors)

static func _sow(at: Vector2, size: float, color: Color, random: RandomNumberGenerator, flowers: Array[Transform3D], colors: Array[Color]) -> void:
	var lean := Basis(Vector3(random.randf_range(-1.0, 1.0), 0.0, random.randf_range(-1.0, 1.0)).normalized(), random.randf() * 0.20)
	flowers.append(Transform3D(lean * Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size * random.randf_range(0.94, 1.06)), Vector3(at.x, LOW, at.y)))
	var shade := random.randf_range(0.86, 1.08)
	colors.append(Color(minf(color.r * shade, 1.0), minf(color.g * shade, 1.0), minf(color.b * shade, 1.0)))

## Tarhların yerleri: +Z'si (resmin altı) avlunun ortasına bakar, boyu `SIZES`tendir. Aynı planın yerleri bir kez aranır.
static func places(layout: LevelLayout) -> Array[Transform3D]:
	const KEPT := &"flower_beds"
	if not layout.has_meta(KEPT):
		layout.set_meta(KEPT, _find(layout))
	return layout.get_meta(KEPT)

static func _find(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for yard in YardMeadow.yards(layout):
		if yard.floor_model not in [LevelLayout.GRASS, LevelLayout.TILE]:
			continue
		# Taş döşeli avluda patika çizilmez.
		var roads: Array[PackedVector3Array] = []
		if yard.floor_model == LevelLayout.GRASS:
			roads = YardMeadow.paths(layout, yard)
		var full := FloorRugs.in_use(layout, yard, [])
		var loading := layout.extraction
		full.append(Rect2(loading.position.x, loading.position.z, loading.size.x, loading.size.z))
		for pool in Gargoyles.pools(layout):
			full.append(Rect2(pool.origin.x, pool.origin.z, 0.0, 0.0).grow(0.8))
		for p in layout.points:
			if p.room == yard.id and p.kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.PLAYER_SPAWN]:
				full.append(Rect2(p.pos.x, p.pos.z, 0.0, 0.0).grow(0.2))
		var middle := yard.rect.get_center()
		var spot := Transform3D()
		for size in SIZES:
			var at := _free_spot(layout, yard, roads, full, RADIUS * size)
			if at != Vector2.INF:
				var way := middle - at
				spot = Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)) * Basis.from_scale(Vector3(size, 1.0, size)), Vector3(at.x, yard.floor_y() + YardMeadow.top(yard), at.y))
				out.append(spot)
				break
	return out

## Avlunun ortasına en yakın, her şeyden uzak nokta; yoksa INF.
static func _free_spot(layout: LevelLayout, yard: LevelLayout.Room, roads: Array[PackedVector3Array], full: Array[Rect2], reach: float) -> Vector2:
	var inner := yard.rect.grow(-FROM_WALL - reach)
	var best := Vector2.INF
	var near := INF
	for x in floori(inner.size.x / SEEK) + 1:
		for z in floori(inner.size.y / SEEK) + 1:
			var at := inner.position + Vector2(x, z) * SEEK
			var far := at.distance_to(yard.rect.get_center())
			if far >= near or not FloorRugs.is_floor(layout, yard, Rect2(at, Vector2.ZERO).grow(reach)):
				continue
			if full.any(func(box: Rect2) -> bool: return at.distance_to(at.clamp(box.position, box.end)) < reach + GAP):
				continue
			if roads.any(func(road: PackedVector3Array) -> bool: return Array(road).any(func(p: Vector3) -> bool: return at.distance_to(Vector2(p.x, p.z)) < reach + p.y / 2.0 + FROM_ROAD)):
				continue
			best = at
			near = far
	return best

## Tarhlar, patika gibi: ortası ve eni. Ot ve yaban çiçeği üstlerinde bitmesin diye patikaların yanına eklenir.
static func as_roads(layout: LevelLayout, yard: LevelLayout.Room) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for spot in places(layout):
		if yard.rect.has_point(Vector2(spot.origin.x, spot.origin.z)):
			out.append(PackedVector3Array([Vector3(spot.origin.x, RADIUS * 2.0 * spot.basis.x.length(), spot.origin.z)]))
	return out
