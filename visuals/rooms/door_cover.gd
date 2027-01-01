class_name DoorCover
extends OccluderInstance3D
## Kapalı kapının arkası çizilmez: duvarların örtüsünde (`CastleOccluders`) kapıya bırakılan deliği, kapı kapalıyken bu
## kapatır. Zindanınki parmaklıktır, arkası görünür; ona konmaz.
##
## Örtünün kalkması çizime bir kare geç yansır, o karede aralanan kanadın arkası boş görünürdü. O yüzden oyuncunun elinin
## yettiği kapı hiç örtülmez: arkasındaki oda, kapı açılmadan önce hazırdır.

const SEAM := 0.05    # m, duvarın örtüsüyle bu kadar üst üste biner
const SLACK := 0.5    # m, gözün gövdeden ve ağdaki gecikmeden payı

var _door: Door
var _hinges: Array[Node3D] = []

static func over(door: Door) -> void:
	if door is CellDoor or door.get_children().any(func(n: Node) -> bool: return n is DoorCover):
		return
	var cover := DoorCover.new()
	cover._door = door
	for part in door.get_children():
		if part.has_meta(&"side"):
			cover._hinges.append(part)
	var double := cover._hinges.size() == 2
	var hole := CastleOccluders.HOLES[&"wall_open_scaffold" if double else &"wall_doorway"].grow(SEAM)
	var quad := QuadOccluder3D.new()
	quad.size = hole.size
	cover.occluder = quad
	var middle := hole.get_center()
	cover.position = Vector3(middle.x, middle.y, -DoorLeaf.CLEAR if double else 0.0)
	cover.visible = false
	door.add_child(cover)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var wanted := is_shut() and (camera == null or not in_reach(camera.global_position))
	if visible != wanted:
		visible = wanted

func is_shut() -> bool:
	return not _door.is_passable() and _hinges.all(func(hinge: Node3D) -> bool: return is_zero_approx(hinge.rotation.y))

## Etkileşim masasının kapıya uzanma payıyla aynı hesap (`Door.offer`).
func in_reach(eye: Vector3) -> bool:
	var at := _door.to_local(eye)
	return Vector2(maxf(absf(at.x) - _door.opening.x * 0.25, 0.0), at.z).length() < InteractTuning.DOOR_ARM + SLACK
