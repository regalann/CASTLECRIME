class_name QuadPose
extends RefCounted
## Dört ayaklının duruşu. Eksenler ve açı işaretleri HumanPose ile aynıdır.

enum {
	BODY,        ## Kalçanın yer değişimi (m)
	BODY_TURN,
	SPINE,
	CHEST,
	NECK,
	HEAD,        ## Başın modele göre açısı; FREE.y 1 ise boyuna göre
	TAIL_1, TAIL_2, TAIL_3, TAIL_4,
	L_FRONT, R_FRONT, L_BACK, R_BACK,  ## Serbest patinin bacak köküne göre yeri (m), x dışarı
	FREE,        ## x: ön patiler, z: arka patiler yerden bağımsız; y: baş boyunla döner
	FACE,        ## HumanPose.FACE ile aynı
	GROUND,      ## x: 1 ise kalça yerden y metre yukarıda
	COUNT,
}

## Kuyruğu düz arkaya uzatan açılar; hareketler buna eklenir.
const TAIL_FLAT: Array[float] = [-32.0, -34.0, -30.0, -29.0]

static func standing() -> PackedVector3Array:
	var pose := PackedVector3Array()
	pose.resize(COUNT)
	for leg: int in [L_FRONT, R_FRONT, L_BACK, R_BACK]:
		pose[leg] = Vector3(0.0, -0.19, 0.0)
	return pose
