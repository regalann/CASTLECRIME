class_name BodyStretch
extends RefCounted
## Hırsızın iskeletini istenen boya uzatır ya da kısaltır.
## Yalnızca kemiklerin arasını açar: baş, el ve ayak büyümez, kollar ve bacaklar incelmez.
## Kemik dönüşlerine dokunmaz; konum izi içermeyen animasyonlarla birlikte çalışır.

## Uzamayan bölümler: baş ve ayak bileğinin altı (m).
const HEAD := 0.40
const ANKLE := 0.10
## Kollar bacak ve gövdeden az uzar; en uzun boyda yere değmez.
const ARM_SHARE := 0.7

const UPRIGHT: Array[StringName] = [
	&"Spine", &"Chest", &"Neck", &"Head", &"LeftShoulder", &"RightShoulder",
	&"LeftLowerLeg", &"RightLowerLeg", &"LeftFoot", &"RightFoot",
]
const ARMS: Array[StringName] = [
	&"LeftLowerArm", &"RightLowerArm", &"LeftHand", &"RightHand",
]

## Başın ve ayağın dışında kalan gövdenin uzama katı.
static func body_scale(height: float) -> float:
	return (height - HEAD - ANKLE) / (Tuning.HEIGHT_BASE - HEAD - ANKLE)

static func apply(skeleton: Skeleton3D, height: float) -> void:
	var k := body_scale(height)
	var hips := skeleton.find_bone(&"Hips")
	var at := skeleton.get_bone_rest(hips).origin
	at.y = ANKLE + (at.y - ANKLE) * k
	skeleton.set_bone_pose_position(hips, at)
	for bone in UPRIGHT:
		# Kemiklerin boyu kendi Y eksenindedir; omuz genişliği (X) değişmez.
		_move(skeleton, bone, Vector3(1.0, k, 1.0))
	for bone in ARMS:
		_move(skeleton, bone, Vector3(1.0, lerpf(1.0, k, ARM_SHARE), 1.0))

static func _move(skeleton: Skeleton3D, bone: StringName, share: Vector3) -> void:
	var index := skeleton.find_bone(bone)
	skeleton.set_bone_pose_position(index, skeleton.get_bone_rest(index).origin * share)
