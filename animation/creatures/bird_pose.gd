class_name BirdPose
extends RefCounted
## Bir kuşun duruşu. Eksenler ve açı işaretleri HumanPose ile aynıdır.

enum {
	BODY,        ## Kalçanın yer değişimi (m)
	BODY_TURN,
	CHEST,
	NECK_1, NECK_2, NECK_3,  ## Boynu tek kemikli kuşlarda yalnızca ilki kullanılır
	HEAD,        ## Başın modele göre açısı; FREE.y 1 ise boyuna göre
	BEAK,        ## x: alt gaganın açıklığı (derece)
	TAIL,
	L_WING, R_WING,  ## x: 0 kapalı, 1 yana açık; y: yukarı çırpış (derece); z: kanat ucunun yukarı bükülmesi
	L_FOOT, R_FOOT,  ## Serbest ayağın bacak köküne göre yeri (m), x dışarı
	FREE,        ## x: ayaklar yerden bağımsız, y: baş boyunla döner
	FACE,        ## HumanPose.FACE ile aynı
	GROUND,      ## x: 1 ise kalça yerden y metre yukarıda
	COUNT,
}

static func standing(leg: float) -> PackedVector3Array:
	var pose := PackedVector3Array()
	pose.resize(COUNT)
	pose[L_FOOT] = Vector3(0.0, -leg, 0.0)
	pose[R_FOOT] = pose[L_FOOT]
	return pose

## İki kanada birden aynı değer.
static func wings(spread: float, up := 0.0, tip := 0.0) -> Dictionary:
	var value := Vector3(spread, up, tip)
	return {L_WING: value, R_WING: value}
