class_name GoldFloor
extends MultiMeshInstance3D
## Altın döşemenin üstüne serpilmiş paralar. Yalnızca süstür: çarpışması yok, toplanmaz.
## Yerleri her makinede aynıdır. Gürültülü alanın sınırı görünsün diye kenara kadar serilir, ortası daha kalındır.

const PER_M2 := 26.0
const MOST := 2800
const COIN := 0.10        # m, yarıçap
const THICK := 0.022
const SIDES := 12
const MOUND := 0.10       # m, ortadaki yığının yüksekliği; ayak içinde kaybolmasın diye alçak
const GOLD := Color("ffc02e")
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
	var coins := MultiMesh.new()
	coins.transform_format = MultiMesh.TRANSFORM_3D
	coins.use_colors = true
	coins.mesh = coin
	coins.instance_count = spots.size()
	for i in spots.size():
		coins.set_instance_transform(i, spots[i])
		coins.set_instance_color(i, _metal(rng.randf()))
	var node := GoldFloor.new()
	node.multimesh = coins
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func _metal(luck: float) -> Color:
	for metal in OTHERS:
		luck -= OTHERS[metal]
		if luck < 0.0:
			return metal
	return GOLD

## Üst yüz ve yan kuşak; alt yüz hiç görünmediği için yoktur.
static func coin_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in SIDES:
		var a := Vector3(COIN, THICK / 2.0, 0).rotated(Vector3.UP, TAU * k / SIDES)
		var b := Vector3(COIN, THICK / 2.0, 0).rotated(Vector3.UP, TAU * (k + 1) / SIDES)
		var down := Vector3.DOWN * THICK
		tool.set_normal(Vector3.UP)
		tool.set_uv(Vector2.ONE)
		for corner: Vector3 in [Vector3.UP * THICK / 2.0, b, a]:
			tool.add_vertex(corner)
		for corner: Vector3 in [a, b, b + down, a, b + down, a + down]:
			tool.set_normal(Vector3(corner.x, 0, corner.z).normalized())
			tool.set_uv(Vector2(0, 1.0 if corner.y > 0.0 else 0.0))
			tool.add_vertex(corner)
	tool.index()
	return tool.commit()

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
