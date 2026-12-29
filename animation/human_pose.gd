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
	L_KNEE, R_KNEE,          ## Dizin baktığı yöne eklenen (x dışarı, y yukarı, z öne); sıfırsa diz öne bakar
	FREE,        ## x: ayaklar yerden bağımsız, y: baş gövdeyle döner, z: eller göğüsle döner (0-1)
	FACE,        ## x: göz kapağı kapalı, y: ağız açık, z: bakış hedefini yok say (0-1)
	GROUND,      ## x: 1 ise kalça yerden y metre yukarıdadır (yatmak, oturmak); 0 ise ayakta
	L_FINGERS, R_FINGERS,    ## İşaret, orta ve yüzük parmağının kapanması (0 düz, 1 yumruk, eksi geriye)
	L_LITTLE, R_LITTLE,      ## x: serçenin kapanması, y: parmakların yana açılması, z: 1 ise el bileğe değil PALM'a uyar
	L_THUMB, R_THUMB,        ## Başparmak, derece. x: avucun önüne geçme, y: işaret parmağına yaklaşma, z: ucunun bükülmesi
	L_THUMB_ROOT, R_THUMB_ROOT,  ## Başparmağın kökünün avucun içinde kayması, normal boyda metre
	L_PALM, R_PALM,          ## Elin göğüsten bağımsız açısı; facing() ile yazılır
	L_SEEN, R_SEEN,          ## Kendi gözünden: elin göze göre yeri (x dışarı, y yukarı, z ileri, normal boyda metre)
	COUNT,
	## Aşağıdakiler yalnızca yazarken: iki tarafa birden aynı değeri verir.
	## Öteki canlıların kanal sayılarıyla çakışmasın diye uzaktan başlar.
	SHOULDERS = 100, HANDS, ELBOWS, WRISTS, FEET, ANKLES, KNEES, FINGERS, LITTLE, THUMB, THUMB_ROOT, PALM, SEEN,
}

const PAIRS := {
	SHOULDERS: L_SHOULDER, HANDS: L_HAND, ELBOWS: L_ELBOW,
	WRISTS: L_WRIST, FEET: L_FOOT, ANKLES: L_ANKLE, KNEES: L_KNEE,
	FINGERS: L_FINGERS, LITTLE: L_LITTLE, THUMB: L_THUMB,
	THUMB_ROOT: L_THUMB_ROOT, PALM: L_PALM, SEEN: L_SEEN,
}

## Ortadaki kanalların, sağ ile sol yer değişince aldığı işaret.
const MIRROR := {
	HIPS: Vector3(-1, 1, 1), HIPS_TURN: Vector3(1, -1, -1), SPINE: Vector3(1, -1, -1),
	CHEST: Vector3(1, -1, -1), NECK: Vector3(1, -1, -1), HEAD: Vector3(1, -1, -1),
}

static func other_side(channel: int) -> int:
	for left: int in PAIRS.values():
		if channel == left or channel == left + 1:
			return 2 * left + 1 - channel
	return channel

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
	for side in 2:
		put_fingers(pose, side, LOOSE)
		pose[L_SEEN + side] = OUT_OF_SIGHT
	return pose

## Elin parmakları: [FINGERS, LITTLE, THUMB]. LITTLE'ın z'si her zaman 0'dır; avucun yönünü ayrıca facing() verir.
const LOOSE: Array[Vector3] = [Vector3(0.24, 0.32, 0.40), Vector3(0.46, 0.15, 0), Vector3(24, 10, 14)]
const FLAT: Array[Vector3] = [Vector3(0.04, 0.04, 0.05), Vector3(0.07, 0.15, 0), Vector3(8, 14, 4)]
const FAN: Array[Vector3] = [Vector3(-0.06, -0.08, -0.06), Vector3(-0.04, 1.0, 0), Vector3(0, -16, -4)]
const FIST: Array[Vector3] = [Vector3(1, 1, 1), Vector3(1, 0, 0), Vector3(91, 23, 0)]
const GRIP: Array[Vector3] = [Vector3(0.52, 0.54, 0.56), Vector3(0.60, 0.1, 0), Vector3(70, 6, 24)]
const POINT: Array[Vector3] = [Vector3(0, 1, 1), Vector3(1, 0, 0), Vector3(91, 23, 0)]
const OUT_OF_SIGHT := Vector3(0.30, -0.60, 0.20)

static func put_fingers(pose: PackedVector3Array, side: int, hand: Array[Vector3], weight := 1.0) -> void:
	for i in 3:
		blend(pose, L_FINGERS + i * 2 + side, hand[i], weight)

## Klip anahtarı: iki elin (side -1) ya da bir elin (0 sol, 1 sağ) parmakları.
static func hand(fingers: Array[Vector3], side := -1) -> Dictionary:
	if side < 0:
		return {FINGERS: fingers[0], LITTLE: fingers[1], THUMB: fingers[2]}
	return {L_FINGERS + side: fingers[0], L_LITTLE + side: fingers[1], L_THUMB + side: fingers[2]}

## PALM açısı: parmaklar way yönüne, avuç palm yönüne bakar. Sol ele göre yazılır, sağda aynalanır.
static func facing(way: Vector3, palm: Vector3) -> Vector3:
	way = way.normalized()
	palm = (palm - way * palm.dot(way)).normalized()
	return Basis(way, -palm, palm.cross(way)).get_euler() * (180.0 / PI)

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
