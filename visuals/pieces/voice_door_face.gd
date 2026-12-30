class_name VoiceDoorFace
extends WatchingEyes
## Konuşan kapının yüzü: dinlerken gözleri irileşir, sesi beğenmeyince gözlerini devirir, açılınca memnun kısılır.

const LIDS: Dictionary[int, float] = { LockedDoor.LISTENING: -0.24, LockedDoor.REFUSING: 0.42, LockedDoor.UNLOCKED: 0.36 }
const ROLL := 1.3                    # sn, gözlerini bir kez devirmesi

var _rolled := 0.0                   # sn

static func fit(leaf: MeshInstance3D) -> VoiceDoorFace:
	for child in leaf.get_children():
		if child is VoiceDoorFace:
			return child
	var face := VoiceDoorFace.new()
	face._watch(leaf)
	leaf.add_child(face)
	return face

func _aim(delta: float, state: int) -> Vector2:
	_rolled = _rolled + delta if state == LockedDoor.REFUSING else 0.0
	if _rolled > 0.0 and _rolled < ROLL:
		var turn := _rolled / ROLL * TAU
		return Vector2(-sin(turn) * TURN.x, (1.0 - cos(turn)) * 0.5 * TURN.y)
	return super(delta, state)

func _lid(state: int) -> float:
	return LIDS.get(state, 0.0)
