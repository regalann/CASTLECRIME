class_name DartFlight
extends RefCounted
## Üsteki dart oku. RigidBody değildir: yolu kapalı bir formüldür, aynı from, velocity ve time her makinede
## aynı yeri verir. Çarptığı yeri host trace ile bir kez hesaplar.
## Cüce hafif atar, oku yolda düşer ama eli titremez; dev sert ve düz atar ama eli ağır ağır salınır.

const GRAVITY := Vector3(0, -9.8, 0)
const STEP := 1.0 / 60.0   # sn, yolun iki noktası arası
const MASK := BodyTuning.SOLID | BodyTuning.LAYER_PLAYER

static func speed(height: float) -> float:
	return MovementRules.by_height(height, BodyTuning.DART_SPEED)

## Elin bakıştan sapması, radyan: x sağa, y yukarı. time: oku eline alalı geçen saniye.
static func sway(height: float, time: float) -> Vector2:
	var wave := Vector2(
			0.7 * sin(time * 2.1) + 0.3 * sin(time * 5.3),
			0.7 * sin(time * 1.7 + 2.0) + 0.3 * sin(time * 4.7))
	return wave * MovementRules.by_height(height, BodyTuning.DART_SWAY)

## Bu bakışla, bu boyda ve bu anda bırakılan okun ilk hızı. Eldeki ok da bu yöne bakmalıdır.
static func velocity(look: Vector3, height: float, time: float) -> Vector3:
	var ahead := look.normalized()
	var right := ahead.cross(Vector3.UP).normalized()
	if right == Vector3.ZERO:
		right = Vector3.RIGHT
	var off := sway(height, time)
	return ahead.rotated(right.cross(ahead), -off.x).rotated(right, off.y) * speed(height)

static func position_at(from: Vector3, start_velocity: Vector3, time: float) -> Vector3:
	return from + start_velocity * time + GRAVITY * (time * time * 0.5)

## Okun o andaki hızı; burnu bu yöne bakar.
static func velocity_at(start_velocity: Vector3, time: float) -> Vector3:
	return start_velocity + GRAVITY * time

## Okun yolu: { points: PackedVector3Array, time: saniye, hit, normal, collider }. Hiçbir şeye değmezse
## collider null, normal sıfırdır. from atanın gözüdür, exclude onun gövdesi: ok kendi gövdesinin içinden çıkar.
static func trace(world: World3D, from: Vector3, start_velocity: Vector3, exclude: Array[RID] = []) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, from, MASK, exclude)
	var points: PackedVector3Array = [from]
	var time := 0.0
	while time < BodyTuning.DART_MAX_TIME:
		var next := minf(time + STEP, BodyTuning.DART_MAX_TIME)
		ray.from = points[-1]
		ray.to = position_at(from, start_velocity, next)
		var found := world.direct_space_state.intersect_ray(ray)
		if found:
			var way := ray.from.distance_to(ray.to)
			time += (next - time) * ray.from.distance_to(found.position) / way
			points.append(found.position)
			return { "points": points, "time": time, "hit": found.position, "normal": found.normal,
					"collider": found.collider }
		points.append(ray.to)
		time = next
	return { "points": points, "time": time, "hit": points[-1], "normal": Vector3.ZERO, "collider": null }
