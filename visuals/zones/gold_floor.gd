class_name GoldFloor
extends MultiMeshInstance3D
## Altın döşemenin üstüne serpilmiş paralar. Yalnızca süstür: çarpışması yok, toplanmaz.
## Yerleri her makinede aynıdır. Gürültülü alanın sınırı görünsün diye kenara kadar serilir, ortası daha kalındır.

const PER_M2 := 24.0
const MOST := 2800
const COIN := 0.10        # m, yarıçap
const THICK := 0.018
const MOUND := 0.10       # m, ortadaki yığının yüksekliği; ayak içinde kaybolmasın diye alçak

static func spread(zone: AABB, theme: CastleTheme) -> GoldFloor:
	var coin := CylinderMesh.new()
	coin.top_radius = COIN
	coin.bottom_radius = COIN
	coin.height = THICK
	coin.radial_segments = 8
	coin.rings = 1
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ffc53a")
	paint.metallic = 0.55
	paint.roughness = 0.32
	paint.emission_enabled = true
	paint.emission = Color("d8801c")
	paint.emission_energy_multiplier = 0.35
	coin.material = paint
	var spots := places(zone, theme.id.hash())
	var coins := MultiMesh.new()
	coins.transform_format = MultiMesh.TRANSFORM_3D
	coins.mesh = coin
	coins.instance_count = spots.size()
	for i in spots.size():
		coins.set_instance_transform(i, spots[i])
	var node := GoldFloor.new()
	node.multimesh = coins
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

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
		var lift := 0.02 + rng.randf() * MOUND * heap + 0.03 * rng.randf()
		out.append(Transform3D(turn, middle + Vector3(way.x * zone.size.x / 2.0, lift, way.y * zone.size.z / 2.0)))
	return out
