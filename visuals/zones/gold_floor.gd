class_name GoldFloor
extends Node3D
## Altın döşemenin üstüne serpilmiş paralar. Yalnızca süstür: çarpışması yok, toplanmaz.
## Yerleri her makinede aynıdır. Gürültülü alanın sınırı görünsün diye kenara kadar serilir, ortası daha kalındır.

const PER_M2 := 26.0
const MOST := 2800
const COIN := 0.10        # m, yarıçap
const THICK := 0.022
const SIDES := 12
const MOUND := 0.10       # m, ortadaki yığının yüksekliği; ayak içinde kaybolmasın diye alçak
const GOLD := Color("ffc02e")
## Paralar enine ve boyuna bu kadar parçaya bölünür: uzakta kalan parça sade parayla çizilir.
const PLOTS := 3
## Altının arasına karışan öteki paralar ve payları.
const OTHERS: Dictionary[Color, float] = { Color("cdd6ea"): 0.06, Color("dc9a6c"): 0.06 }

static func spread(zone: AABB, theme: CastleTheme) -> GoldFloor:
	var paint := ShaderMaterial.new()
	paint.shader = preload("coin.gdshader")
	paint.set_shader_parameter(&"radius", COIN)
	paint.set_shader_parameter(&"emblem", load("res://visuals/materials/emblems/%s.svg" % theme.emblem))
	var coin := coin_mesh()
	coin.surface_set_material(0, paint)
	var spots := places(zone, theme.id.hash())
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.id.hash()
	var plots: Array[Array] = []
	var metals: Array[Array] = []
	for i in PLOTS * PLOTS:
		plots.append([])
		metals.append([])
	for spot in spots:
		var share := (spot.origin - zone.position) / zone.size
		var plot := clampi(int(share.x * PLOTS), 0, PLOTS - 1) + PLOTS * clampi(int(share.z * PLOTS), 0, PLOTS - 1)
		plots[plot].append(spot)
		metals[plot].append(_metal(rng.randf()))
	var node := GoldFloor.new()
	for i in plots.size():
		if plots[i].is_empty():
			continue
		var coins := MultiMeshInstance3D.new()
		coins.multimesh = MultiMesh.new()
		coins.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		coins.multimesh.use_colors = true
		coins.multimesh.mesh = coin
		coins.multimesh.instance_count = plots[i].size()
		for k in plots[i].size():
			coins.multimesh.set_instance_transform(k, plots[i][k])
			coins.multimesh.set_instance_color(k, metals[i][k])
		coins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(coins)
	return node

static func _metal(luck: float) -> Color:
	for metal in OTHERS:
		luck -= OTHERS[metal]
		if luck < 0.0:
			return metal
	return GOLD

## Üst yüz ve yan kuşak; alt yüz hiç görünmediği için yoktur. Uzakta altıgene, daha uzakta yalnız üst yüze iner.
static func coin_mesh() -> ArrayMesh:
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for layer in 3:   # üst yüz, kuşağın üstü, kuşağın altı
		for k in SIDES:
			var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / SIDES)
			corners.append(way * COIN + Vector3.UP * THICK * (-0.5 if layer == 2 else 0.5))
			normals.append(Vector3.UP if layer == 0 else way)
			uvs.append([Vector2.ONE, Vector2(0, 1), Vector2.ZERO][layer])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = _faces(1, true)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], { 0.013: _faces(2, true), 0.022: _faces(2, false) })
	return mesh

## `step`: kaç köşede bir köşe alınır.
static func _faces(step: int, band: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in range(step, SIDES - step, step):
		out.append_array([0, k + step, k])
	if band:
		for k in range(0, SIDES, step):
			var next := (k + step) % SIDES
			out.append_array([SIDES + k, SIDES + next, 2 * SIDES + next, SIDES + k, 2 * SIDES + next, 2 * SIDES + k])
	return out

static func places(zone: AABB, coin_seed: int) -> Array[Transform3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = coin_seed
	var middle := Vector3(zone.get_center().x, zone.position.y, zone.get_center().z)
	var out: Array[Transform3D] = []
	for i in mini(roundi(zone.size.x * zone.size.z * PER_M2), MOST):
		var way := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if i % 3 == 0:
			way *= rng.randf()
		var heap := maxf(1.0 - way.length() * 1.6, 0.0)
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35))
		turn = turn.scaled_local(Vector3.ONE * rng.randf_range(0.88, 1.15))
		var lift := 0.02 + rng.randf() * MOUND * heap + 0.03 * rng.randf()
		out.append(Transform3D(turn, middle + Vector3(way.x * zone.size.x / 2.0, lift, way.y * zone.size.z / 2.0)))
	return out
