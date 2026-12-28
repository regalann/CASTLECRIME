class_name HumanPose
extends RefCounted
## İnsansı bir duruş: her kanal bir Vector3, hepsi tek PackedVector3Array içinde.
## Eksenler modelindir: +Z ön, +X sol, +Y yukarı. Açılar derecedir (x: öne eğil, y: sola dön, z: sola yat).
## Sol ve sağ aynı sayılarla yazılır, x dışarı doğrudur; sağ taraf çözülürken aynalanır.

enum {
	HIPS,        ## Kalçanın yer değişimi, bacak boyu cinsinden
	HIPS_TURN,
	SPINE,
	CHEST,
	NECK,
	HEAD,        ## Baş dik tutulurken gövdeye değil, modele göre açı
	L_SHOULDER, R_SHOULDER,  ## z: omuzu kaldır, y: eksi değer öne iter
	L_HAND, R_HAND,          ## Elin omuza göre yeri, kol boyu cinsinden
	L_ELBOW, R_ELBOW,        ## Dirseğin baktığı yön
	L_WRIST, R_WRIST,        ## x: bilek burma, y: yana, z: eksi değer avuca doğru bükme
	L_FOOT, R_FOOT,          ## Serbest ayağın kalça eklemine göre yeri, bacak boyu cinsinden
	L_ANKLE, R_ANKLE,        ## Serbest ayağın açısı
	FREE,        ## x: ayaklar yerden bağımsız, y: baş gövdeyle döner, z: eller göğüsle döner (0-1)
	FACE,        ## x: göz kapağı kapalı, y: ağız açık, z: bakış hedefini yok say (0-1)
	GROUND,      ## x: 1 ise kalça yerden y metre yukarıdadır (yatmak, oturmak); 0 ise ayakta
	COUNT,
	## Aşağıdakiler yalnızca yazarken: iki tarafa birden aynı değeri verir.
	## Öteki canlıların kanal sayılarıyla çakışmasın diye uzaktan başlar.
	SHOULDERS = 100, HANDS, ELBOWS, WRISTS, FEET, ANKLES,
}

const PAIRS := {
	SHOULDERS: L_SHOULDER, HANDS: L_HAND, ELBOWS: L_ELBOW,
	WRISTS: L_WRIST, FEET: L_FOOT, ANKLES: L_ANKLE,
}

## Kollar yanda, ayakta duruş.
static func standing() -> PackedVector3Array:
	var pose := PackedVector3Array()
	pose.resize(COUNT)
	pose[L_HAND] = Vector3(0.10, -0.93, 0.06)
	pose[R_HAND] = pose[L_HAND]
	pose[L_ELBOW] = Vector3(0.35, 0.0, -1.0)
	pose[R_ELBOW] = pose[L_ELBOW]
	pose[L_FOOT] = Vector3(0.0, -0.98, 0.0)
	pose[R_FOOT] = pose[L_FOOT]
	return pose

## {kanal: değer} sözlüğündeki çift kanalları sola ve sağa açar.
static func expand(channels: Dictionary) -> Dictionary:
	var out := {}
	for channel: int in channels:
		if channel in PAIRS:
			out[PAIRS[channel]] = channels[channel]
			out[PAIRS[channel] + 1] = channels[channel]
	for channel: int in channels:
		if channel not in PAIRS:
			out[channel] = channels[channel]
	return out

static func blend(pose: PackedVector3Array, channel: int, value: Vector3, weight: float) -> void:
	pose[channel] = pose[channel].lerp(value, weight)
