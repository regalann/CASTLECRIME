class_name GhostPose
extends RefCounted
## Hayaletin duruşu. Eksenler, açı işaretleri ve kolların ölçüsü HumanPose ile aynıdır.

enum {
	BODY,        ## Yer değişimi (m)
	BODY_TURN,
	CHEST,
	HEAD,
	JAW,         ## x: ağzın açıklığı (derece)
	L_HAND, R_HAND,    ## Elin omuza göre yeri, kol boyu cinsinden
	L_ELBOW, R_ELBOW,
	L_WRIST, R_WRIST,
	FACE,        ## HumanPose.FACE ile aynı
	COUNT,
}

static func standing() -> PackedVector3Array:
	var pose := PackedVector3Array()
	pose.resize(COUNT)
	for side in 2:
		pose[L_HAND + side] = Vector3(0.45, -0.72, 0.30)
		pose[L_ELBOW + side] = Vector3(0.6, 0.0, -1.0)
	return pose

static func hands(at: Vector3, elbow: Vector3, wrist := Vector3.ZERO) -> Dictionary:
	return {L_HAND: at, R_HAND: at, L_ELBOW: elbow, R_ELBOW: elbow, L_WRIST: wrist, R_WRIST: wrist}
