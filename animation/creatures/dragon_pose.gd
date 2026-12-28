class_name DragonPose
extends RefCounted
## Ejderhanın duruşu. Eksenler ve açı işaretleri HumanPose ile aynıdır.
## Boyun, baş ve kuyruk açıları modele göredir (birbirine eklenmez); böylece kıvrılınca yana devrilmezler.

enum {
	BODY,        ## Kalçanın yer değişimi (m)
	BODY_TURN,
	SPINE, CHEST,
	NECK_1, NECK_2, NECK_3, NECK_4,
	HEAD,
	JAW,         ## x: ağzın açıklığı (derece)
	TAIL_1, TAIL_2, TAIL_3, TAIL_4, TAIL_5, TAIL_6,
	WINGS,       ## x: 0 açık, 1 kapalı; y: yukarı çırpış (derece)
	L_FRONT, R_FRONT, L_BACK, R_BACK,  ## Serbest patinin bacak köküne göre yeri (m), x dışarı
	FREE,        ## x: ön patiler, z: arka patiler yerden bağımsız
	FACE,        ## x: göz kapakları, y: yalnızca sağ göz (hangisi büyükse)
	COUNT,
}

static func standing() -> PackedVector3Array:
	var pose := PackedVector3Array()
	pose.resize(COUNT)
	return pose
