class_name TransferRules
extends RefCounted
## Boy aktarımının geometrisi. Oyuncular ayağından tepesine dik bir çizgi sayılır.

const CHEST := 0.7  # araya duvar girdi mi diye bakılan yükseklik, boyun oranı

## Verenin saniyede verdiği boy (m). Normal ve kısa boyda sabittir; uzadıkça artar ki dev, sahip gelirken
## boyunu çabuk geri verebilsin: 5,80 m'lik dev 1,5 sn'de kapıdan geçecek boya, 8,5 sn'de normal boya iner.
static func rate(giver_height: float) -> float:
	return Tuning.TRANSFER_RATE * maxf(1.0, giver_height / Tuning.HEIGHT_BASE)

## İki oyuncunun gövdeleri arasındaki en kısa mesafe; boy farkı mesafe sayılmaz.
static func body_distance(feet_a: Vector3, height_a: float, feet_b: Vector3, height_b: float) -> float:
	var gap := maxf(0.0, maxf(feet_a.y - (feet_b.y + height_b), feet_b.y - (feet_a.y + height_a)))
	var flat := Vector2(feet_a.x - feet_b.x, feet_a.z - feet_b.z).length()
	return Vector2(flat, gap).length()

## İki oyuncu birbirine boy verecek kadar yakın mı ve araları açık mı? Host kararı ve ekrandaki ipucu aynı
## hesabı kullanır.
static func connected(from: Node3D, to: Node3D, max_distance: float) -> bool:
	var a := from.global_position
	var b := to.global_position
	if body_distance(a, from.body_height, b, to.body_height) > max_distance:
		return false
	var space := from.get_world_3d().direct_space_state
	if not wall_between(space, a + Vector3.UP * from.body_height * CHEST, b + Vector3.UP * to.body_height * CHEST):
		return true
	# Devin göğsü ile cücenin göğsü arasına raf girebilir; yan yana duruyorlarsa cücenin hizasından da bakılır.
	var low := maxf(a.y, b.y)
	var high := minf(a.y + from.body_height, b.y + to.body_height)
	if high <= low:
		return false
	var level := lerpf(low, high, CHEST)
	return not wall_between(space, Vector3(a.x, level, a.z), Vector3(b.x, level, b.z))

## Bakış çizgisinin gövdeye en yakın geçtiği mesafe. Arkadaki gövde için INF.
static func aim_miss(eye: Vector3, look: Vector3, feet: Vector3, height: float) -> float:
	var flat := Vector3(feet.x - eye.x, 0.0, feet.z - eye.z)
	if flat.dot(look) <= 0.0:
		return INF
	var far := eye + look.normalized() * (Tuning.TRANSFER_KEEP_RANGE + Tuning.HEIGHT_MAX)
	var p := Geometry3D.get_closest_points_between_segments(eye, far, feet, feet + Vector3.UP * height)
	return p[0].distance_to(p[1])

## Arada duvar, kapı, mobilya var mı? Oyuncular ve savrulan eşyalar engel sayılmaz.
static func wall_between(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var skip: Array[RID] = []
	for i in 12:
		query.exclude = skip
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return false
		if hit.collider is StaticBody3D:  # AnimatableBody3D dahil
			return true
		skip.append(hit.rid)
	return true
