class_name CastleShot
extends RefCounted
## Oyuncunun içine gireceği şatodan kısa bir görüntü: oranın nöbetçisi ya da yatağında uyuyan sahibi. Kamera yerini
## kendisi arar: konusunun önünde, aynı odada, arada duvar ve eşya olmayan bir yer.

const TURNS: Array[float] = [30.0, -30.0, 12.0, -12.0, 50.0, -50.0, 75.0, -75.0, 110.0, -110.0, 150.0, -150.0]   # derece, önünden sapma
const PUSH := 1.18         # görüntü bu kadar uzaktan başlar, yaklaşır
const CLEAR := 0.45        # m, kameranın duvarlardan uzaklığı
const FLOCK := 5.0         # m, sürünün birlikte görünen üyeleri
## Her şatonun nöbetçisi: etiketi, kameranın uzaklığı, konusundan yüksekliği, konusunun yerden yüksekliği (m) ve
## varsa önünden sapma (derece).
const GUARDS: Dictionary[StringName, Array] = {
	&"cat_castle": [&"cat", 1.5, 0.55, 0.2],
	&"goose_manor": [&"geese", 3.0, 0.25, 0.55],
	&"clock_tower": [&"cuckoo", 3.0, -0.7, 0.1],
	&"portrait_house": [&"portrait", 2.4, -0.2, 1.9],
	&"opera_castle": [&"glass", 2.4, 0.45, 1.1],
	&"pirate_fort": [&"parrot", 1.7, 0.1, CreatureTuning.PARROT_PERCH + 0.2],
	&"ice_castle": [&"penguins", 3.0, 0.2, 0.5],
	&"toy_castle": [&"soldiers", 3.2, 0.1, 0.8],
	&"alchemist_castle": [&"fog", 5.0, 1.6, 0.6],
	&"dragon_castle": [&"dragon", 6.0, 0.9, 1.0, 45.0],
}

## Bakılan yer (dünya); her karede yeniden sorulur, konusu kıpırdayabilir.
var _subject: Callable
var _near := Vector3.ZERO
var _far := Vector3.ZERO

## Yatağında uyuyan sahip; şatoda henüz yoksa null.
static func of_owner(castle: Level) -> CastleShot:
	var sleeper: Node3D = castle.get_tree().get_first_node_in_group(&"castle_owner")
	if sleeper == null:
		return null
	var view: OwnerView = sleeper.find_children("*", "OwnerView", true, false)[0]
	var head := func() -> Vector3: return view.global_transform * view.rig.head_top(0.18)
	var toward: Vector3 = sleeper.global_position - head.call()
	return _look(castle, head, toward, 1.7, 0.95)

## Şatonun nöbetçisi; bulunamazsa null.
static func of_guard(castle: Level, id: StringName) -> CastleShot:
	var guard: Array = GUARDS[id]
	var tag: StringName = guard[0]
	var up := Vector3.UP * float(guard[3])
	var aside := Basis(Vector3.UP, deg_to_rad(guard[4] if guard.size() > 4 else 0.0))
	var members: Array[Node3D] = []
	for node: Node3D in castle.get_tree().get_nodes_in_group(&"cats" if tag == &"cat" else &"obstacles"):
		if (tag == &"cat" or node.get(&"tag") == tag) and (members.is_empty() or node.global_position.distance_to(members[0].global_position) < FLOCK):
			members.append(node)
	if members:
		var middle := func() -> Vector3:
			var sum := Vector3.ZERO
			for member in members:
				sum += member.global_position
			return sum / members.size() + up
		return _look(castle, middle, aside * -members[0].global_basis.z, guard[1], guard[2])
	for marker in castle.tagged(LevelMarker.Kind.HAZARD, tag):
		var at := marker.global_position + up
		return _look(castle, func() -> Vector3: return at, aside * marker.global_basis.z, guard[1], guard[2])
	return null

## Kameranın yeri; `t` 0'dan 1'e giderken yaklaşır.
func place(camera: Camera3D, t: float) -> void:
	camera.look_at_from_position(_far.lerp(_near, smoothstep(-0.4, 1.4, t)), subject())

func subject() -> Vector3:
	return _subject.call()

static func _look(castle: Level, subject_at: Callable, front: Vector3, distance: float, rise: float) -> CastleShot:
	var shot := CastleShot.new()
	shot._subject = subject_at
	var target: Vector3 = subject_at.call()
	var way := Vector3(front.x, 0.0, front.z).normalized()
	var best := -1.0
	for turn in TURNS:
		var reach := way.rotated(Vector3.UP, deg_to_rad(turn)) * distance + Vector3.UP * rise
		var free := _free(castle, target, reach * PUSH)
		if free > best + 0.02:
			best = free
			shot._far = target + reach * PUSH * free
			shot._near = target + reach * free
		if free >= 1.0:
			break
	return shot

## Konudan kameraya giden yolun açık kalan payı, 0-1.
static func _free(castle: Level, from: Vector3, reach: Vector3) -> float:
	var far := reach.length()
	var ray := PhysicsRayQueryParameters3D.create(from, from + reach.normalized() * (far + CLEAR), BodyTuning.SOLID)
	ray.hit_from_inside = false
	var hit := castle.get_world_3d().direct_space_state.intersect_ray(ray)
	return clampf((from.distance_to(hit.position) - CLEAR) / far, 0.0, 1.0) if hit else 1.0
