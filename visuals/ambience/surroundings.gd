class_name CastleSurroundings
extends Node3D
## Şatonun dışı: duvarların üstünden ve pencerelerden görünen orman ya da deniz. Çarpışması yoktur.

const REACH := 70.0        # m, zeminin şatodan taştığı uzaklık
const FOLDER := "res://assets/structure/"
const TREE := preload("res://assets/structure/tree_far.glb")
const TREES := 130
## Orman bu kadar dilime bölünür: arkada kalan dilim çizilmez, uzaktaki sade hâliyle çizilir.
const WEDGES := 12
const NEAR := 5.0          # m, duvara en yakın ağaç
const FAR := 34.0
const GROUND_Y := -0.15
const SEA_Y := -0.7
const GRID := 2.0          # m, zemin parçalarının ve dalganın ortak ızgarası (kat planındaki karonun yarısı)

## `pits`: zeminin altında odası olan yerler (dünya konumunda x, z). Zemin oralarda deliktir.
func setup(theme: CastleTheme, bounds: AABB, pits: Array[Rect2] = [], forest := true) -> void:
	var sea_around := theme.outside == CastleTheme.Outside.SEA
	var whole := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z).grow(REACH)
	var from := (whole.position / GRID).floor() * GRID
	var pieces: Array[Rect2] = [Rect2(from, ((whole.end - from) / GRID).ceil() * GRID)]
	for pit in pits:
		var rest: Array[Rect2] = []
		for piece in pieces:
			rest.append_array(without(piece, pit))
		pieces = rest
	var paint: Material = sea(theme) if sea_around else soil(theme)
	for piece in pieces:
		var plane := PlaneMesh.new()
		plane.size = piece.size
		if sea_around:
			plane.subdivide_width = roundi(piece.size.x / GRID) - 1
			plane.subdivide_depth = roundi(piece.size.y / GRID) - 1
		var ground := MeshInstance3D.new()
		ground.mesh = plane
		ground.material_override = paint
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground.position = Vector3(piece.get_center().x, SEA_Y if sea_around else GROUND_Y, piece.get_center().y)
		add_child(ground)
	if forest and not sea_around:
		_plant(theme, bounds)

## `piece` dikdörtgeninden `pit` çıkınca kalan parçalar.
static func without(piece: Rect2, pit: Rect2) -> Array[Rect2]:
	var hole := piece.intersection(pit)
	if not hole.has_area():
		return [piece]
	var rest: Array[Rect2] = [
		Rect2(piece.position, Vector2(piece.size.x, hole.position.y - piece.position.y)),
		Rect2(piece.position.x, hole.end.y, piece.size.x, piece.end.y - hole.end.y),
		Rect2(piece.position.x, hole.position.y, hole.position.x - piece.position.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, piece.end.x - hole.end.x, hole.size.y),
	]
	return rest.filter(func(r: Rect2) -> bool: return r.has_area())

## Açık denizin boyası; `GRID` aralıklı bir ağ ister.
static func sea(theme: CastleTheme) -> ShaderMaterial:
	var water := TideWater.paint(theme)
	water.set_shader_parameter(&"wave_height", 0.22)
	water.set_shader_parameter(&"wave_scale", 0.45)
	return water

static func soil(theme: CastleTheme) -> ShaderMaterial:
	var earth := ShaderMaterial.new()
	earth.shader = preload("../materials/country.gdshader")
	earth.set_shader_parameter(&"grass", theme.grass.darkened(0.35))
	earth.set_shader_parameter(&"snowy", theme.cold)
	return earth

## Temanın orman ağacı: yaprağı ve gövdesi şatonun renginde, boyalı parçası (kar, şeker, mantar) kendi malzemesinde.
static func tree(theme: CastleTheme) -> Mesh:
	var mesh: Mesh = DistantCastle.mesh_in((load(FOLDER + theme.forest + ".glb") as PackedScene).instantiate() as Node3D).duplicate()
	for surface in mesh.get_surface_count():
		var own := mesh.surface_get_material(surface) as BaseMaterial3D
		if own and own.resource_name not in CastlePaint.KEEP:
			var paint := CastlePaint.material(theme, own.albedo_texture)
			paint.set_shader_parameter(&"grass", CastlePaint.leaf(theme))
			mesh.surface_set_material(surface, paint)
	return mesh

## Ağaçlar her makinede aynı yerdedir, tohumu temanın adıdır.
func _plant(theme: CastleTheme, bounds: AABB) -> void:
	var wedges: Array[Array] = []
	for i in WEDGES:
		wedges.append([])
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.id.hash()
	var center := bounds.get_center()
	for i in TREES:
		# Dikdörtgenin çevresinde rastgele bir yön, duvardan rastgele bir uzaklık.
		var angle := rng.randf() * TAU
		var way := Vector2(cos(angle), sin(angle))
		var edge := minf(bounds.size.x / 2.0 / maxf(absf(way.x), 0.001), bounds.size.z / 2.0 / maxf(absf(way.y), 0.001))
		var at := way * (edge + rng.randf_range(NEAR, FAR) / maxf(absf(way.x), absf(way.y)))
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 2.1))
		wedges[int(angle / TAU * WEDGES) % WEDGES].append(Transform3D(turn, Vector3(center.x + at.x, GROUND_Y, center.z + at.y)))
	var mesh := tree(theme)
	for wedge in wedges:
		var places: Array[Transform3D] = []
		places.assign(wedge)
		add_child(LowPoly.many(mesh, places, null, [], true))
