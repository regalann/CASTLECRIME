class_name HumanClips
extends RefCounted
## Hırsızın ve şato sahibinin kısa hareketleri. Sayıların anlamı: HumanPose.
## Yazılmayan kanal alttaki hareketten gelir: örneğin taşırken ayaklar yürümeye devam eder.

const HIPS := HumanPose.HIPS
const HIPS_TURN := HumanPose.HIPS_TURN
const SPINE := HumanPose.SPINE
const CHEST := HumanPose.CHEST
const NECK := HumanPose.NECK
const HEAD := HumanPose.HEAD
const L_HAND := HumanPose.L_HAND
const R_HAND := HumanPose.R_HAND
const L_ELBOW := HumanPose.L_ELBOW
const R_ELBOW := HumanPose.R_ELBOW
const L_WRIST := HumanPose.L_WRIST
const R_WRIST := HumanPose.R_WRIST
const L_SHOULDER := HumanPose.L_SHOULDER
const R_SHOULDER := HumanPose.R_SHOULDER
const L_FOOT := HumanPose.L_FOOT
const R_FOOT := HumanPose.R_FOOT
const L_ANKLE := HumanPose.L_ANKLE
const R_ANKLE := HumanPose.R_ANKLE
const FREE := HumanPose.FREE
const FACE := HumanPose.FACE
const GROUND := HumanPose.GROUND
const SHOULDERS := HumanPose.SHOULDERS
const HANDS := HumanPose.HANDS
const ELBOWS := HumanPose.ELBOWS
const WRISTS := HumanPose.WRISTS
const FEET := HumanPose.FEET
const ANKLES := HumanPose.ANKLES

static var _made: Dictionary[StringName, PoseClip] = {}

static func find(clip_name: StringName) -> PoseClip:
	if clip_name not in _made and EmoteClips.has(clip_name):
		_made[clip_name] = EmoteClips.make(clip_name)
	elif clip_name not in _made:
		assert(HumanClips.new().has_method(clip_name), "Böyle bir hareket yok: %s" % clip_name)
		_made[clip_name] = HumanClips.new().call(clip_name)
	return _made[clip_name]

# --- Boy aktarımı ---

func give() -> PoseClip:
	var clip := PoseClip.new(0.5, true).with_fade(0.2)
	for i in 2:
		var push := 0.03 * i
		clip.key(0.25 * i, {
			SPINE: Vector3(6.0 + push * 60.0, 0, 0), CHEST: Vector3(5, 0, 0),
			HEAD: Vector3(8, 0, 2.0 - 4.0 * i),
			HANDS: Vector3(-0.05, 0.02 - push, 0.88 + push), ELBOWS: Vector3(0.6, -1, 0),
			WRISTS: Vector3(0, 0, 50), SHOULDERS: Vector3(0, -14, 4),
			FACE: Vector3(0.55, 0.25, 0.3),
		})
	return clip.with(HumanPose.hand(HumanPose.FAN))

func receive() -> PoseClip:
	var clip := PoseClip.new(0.6, true).with_fade(0.25)
	for i in 2:
		var side := 1.0 - 2.0 * i
		clip.key(0.3 * i, {
			SPINE: Vector3(-5, 0, 2.5 * side), CHEST: Vector3(-9, 0, 2.5 * side),
			HEAD: Vector3(-12, 0, -5.0 * side),
			L_HAND: Vector3(0.55, 0.02 + 0.10 * side, 0.55), R_HAND: Vector3(0.55, 0.02 - 0.10 * side, 0.55),
			ELBOWS: Vector3(0.7, -1, 0), WRISTS: Vector3(0, 0, 35), SHOULDERS: Vector3(0, -6, 12),
			FACE: Vector3(0, 0.55, 0.3),
		})
	return clip.with(HumanPose.hand(HumanPose.FAN))

# --- Eşya ---

## Elin kendisi hedefe hand_goal ile gider; bu klip gövdeyi arkasından uzatır.
func reach() -> PoseClip:
	return PoseClip.new(0.55).with_fade(0.12) \
		.key(0.0, {CHEST: Vector3(0, 0, 0), SPINE: Vector3(0, 0, 0), R_SHOULDER: Vector3.ZERO, R_ELBOW: Vector3(0.5, -0.7, -0.6)}) \
		.key(0.22, {CHEST: Vector3(4, 14, 5), SPINE: Vector3(5, 6, 3), R_SHOULDER: Vector3(0, -12, 14), R_ELBOW: Vector3(0.6, -0.8, -0.2)}) \
		.key(0.55, {CHEST: Vector3(0, 0, 0), SPINE: Vector3(0, 0, 0), R_SHOULDER: Vector3.ZERO, R_ELBOW: Vector3(0.5, -0.7, -0.6)}) \
		.with(HumanPose.hand(HumanPose.FAN, 1))

## Küçük eşyayı göğsünün önünde tutar; elini ThiefView yerine koyar.
func hold() -> PoseClip:
	return PoseClip.new(1.0, true).with_fade(0.2) \
		.key(0.0, {R_ELBOW: Vector3(0.6, -1.0, -0.3), R_WRIST: Vector3(0, 0, 0)})

## Eşyayı önüne bırakır.
func put() -> PoseClip:
	return PoseClip.new(0.6).with_fade(0.14) \
		.key(0.0, {R_HAND: Vector3(0.1, -0.5, 0.5), R_WRIST: Vector3(0, 0, -10), SPINE: Vector3.ZERO, CHEST: Vector3.ZERO}) \
		.key(0.28, {R_HAND: Vector3(-0.1, -0.62, 0.72), R_WRIST: Vector3(0, 0, 25), SPINE: Vector3(14, 6, 0), CHEST: Vector3(12, 8, 0)}) \
		.key(0.6, {R_HAND: Vector3(0.1, -0.8, 0.2), R_WRIST: Vector3(0, 0, -5), SPINE: Vector3.ZERO, CHEST: Vector3.ZERO}) \
		.with(HumanPose.hand(HumanPose.FLAT, 1))

func throw() -> PoseClip:
	return PoseClip.new(0.6).with_fade(0.1) \
		.key(0.0, {R_HAND: Vector3(0.3, -0.3, 0.1), R_ELBOW: Vector3(1, 0, -0.5), CHEST: Vector3.ZERO, SPINE: Vector3.ZERO}) \
		.key(0.16, {R_HAND: Vector3(0.45, 0.35, -0.55), R_ELBOW: Vector3(1, 0.2, -0.4), CHEST: Vector3(-10, -24, 0), SPINE: Vector3(-6, -10, 0)}) \
		.key(0.30, {R_HAND: Vector3(0.0, 0.15, 0.95), R_ELBOW: Vector3(0.6, 0.2, -0.2), CHEST: Vector3(16, 26, 0), SPINE: Vector3(10, 10, 0)}) \
		.key(0.6, {R_HAND: Vector3(-0.1, -0.8, 0.3), R_ELBOW: Vector3(0.4, 0, -1), CHEST: Vector3.ZERO, SPINE: Vector3.ZERO}) \
		.key(0.0, HumanPose.hand(HumanPose.GRIP, 1)).key(0.24, HumanPose.hand(HumanPose.GRIP, 1)).key(0.32, HumanPose.hand(HumanPose.FAN, 1))

## Büyük eşyayı kucaklar; elleri ThiefView eşyanın yanlarına koyar.
func carry() -> PoseClip:
	return PoseClip.new(1.0, true).with_fade(0.25) \
		.key(0.0, {
			SPINE: Vector3(-5, 0, 0), CHEST: Vector3(-7, 0, 0), HEAD: Vector3(-3, 0, 0),
			HANDS: Vector3(0.05, -0.45, 0.62), ELBOWS: Vector3(0.9, -0.9, -0.3),
			WRISTS: Vector3(0, 0, -25), SHOULDERS: Vector3(0, -10, -4),
		}).with(HumanPose.hand(HumanPose.FLAT))

# --- Tepkiler ---

## Ev sahibi uyandı, kedi yakaladı: olduğu yerde sıçrar.
func startle() -> PoseClip:
	return PoseClip.new(0.75).with_fade(0.07) \
		.key(0.0, {HIPS: Vector3(0, -0.10, 0), HANDS: Vector3(0.2, -0.6, 0.3), ELBOWS: Vector3(1, -0.6, -0.3), HEAD: Vector3(8, 0, 0), SHOULDERS: Vector3.ZERO, FACE: Vector3(0, 0, 0)}) \
		.key(0.13, {HIPS: Vector3(0, 0.03, 0), HANDS: Vector3(0.55, 0.45, 0.35), HEAD: Vector3(-14, 0, 0), SHOULDERS: Vector3(0, 0, 24), FACE: Vector3(0, 1, 0)}) \
		.key(0.40, {HIPS: Vector3(0, -0.05, 0), HANDS: Vector3(0.30, 0.15, 0.45), HEAD: Vector3(-6, 0, 0), SHOULDERS: Vector3(0, 0, 18), FACE: Vector3(0, 0.6, 0)}) \
		.key(0.75, {HIPS: Vector3(0, -0.02, 0), HANDS: Vector3(0.15, -0.6, 0.25), HEAD: Vector3.ZERO, SHOULDERS: Vector3.ZERO, FACE: Vector3.ZERO}) \
		.with(HumanPose.hand(HumanPose.FAN))

func cheer() -> PoseClip:
	var clip := PoseClip.new(1.6).with_fade(0.14)
	clip.key(0.0, {HIPS: Vector3(0, -0.02, 0), HANDS: Vector3(0.3, -0.4, 0.3), ELBOWS: Vector3(0.9, -0.3, -0.3), HEAD: Vector3.ZERO, FACE: Vector3.ZERO})
	for i in 3:
		var at := 0.16 + i * 0.44
		clip.key(at, {HIPS: Vector3(0, -0.14, 0), HANDS: Vector3(0.45, 0.20, 0.25), HEAD: Vector3(4, 0, 0), FACE: Vector3(0.5, 0.6, 0)})
		clip.key(at + 0.2, {HIPS: Vector3(0, 0.03, 0), HANDS: Vector3(0.28, 0.92, 0.12), HEAD: Vector3(-14, 0, 0), FACE: Vector3(0.7, 0.9, 0)})
	return clip.key(1.6, {HIPS: Vector3.ZERO, HANDS: Vector3(0.15, -0.7, 0.2), HEAD: Vector3.ZERO, FACE: Vector3.ZERO}) \
		.with(HumanPose.hand(HumanPose.FIST))

## Gün kaybedildi: omuzlar düşer, başını sallar.
func defeat() -> PoseClip:
	return PoseClip.new(2.4, true).with_fade(0.5) \
		.key(0.0, _slump(-10.0)).key(0.6, _slump(12.0)).key(1.2, _slump(-10.0)).key(1.8, _slump(0.0))

func _slump(head_yaw: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.05, 0), SPINE: Vector3(12, 0, 0), CHEST: Vector3(18, 0, 0),
		HEAD: Vector3(34, head_yaw, 0), HANDS: Vector3(0.02, -0.95, 0.24),
		SHOULDERS: Vector3(0, -8, -14), FACE: Vector3(0.6, 0, 0.7),
	}

## Şato sahibinin elinde sallanır.
func caught() -> PoseClip:
	var clip := PoseClip.new(0.46, true).with_fade(0.12)
	for i in 2:
		var side := 1.0 - 2.0 * i
		clip.key(0.23 * i, {
			HIPS: Vector3(0, 0.30, 0), HIPS_TURN: Vector3(8, 0, 6.0 * side), SPINE: Vector3(6, 0, 5.0 * side),
			HEAD: Vector3(-10, 14.0 * side, 0), FREE: Vector3(1, 0.3, 0), SHOULDERS: Vector3(0, 0, 22),
			L_HAND: Vector3(0.70, 0.25 + 0.35 * side, 0.25), R_HAND: Vector3(0.70, 0.25 - 0.35 * side, 0.25),
			ELBOWS: Vector3(0.6, -0.8, -0.4),
			L_FOOT: Vector3(0.05, -0.80, 0.42 * side), R_FOOT: Vector3(0.05, -0.80, -0.42 * side),
			L_ANKLE: Vector3(25.0 - 25.0 * side, 0, 0), R_ANKLE: Vector3(25.0 + 25.0 * side, 0, 0),
			FACE: Vector3(0, 0.9, 0.6),
		})
	return clip.with(HumanPose.hand(HumanPose.FAN))

## Bir engel tuttu (taklit sandık gibi): geriye asılıp kurtulmaya çalışır.
func grabbed() -> PoseClip:
	return PoseClip.new(0.7, true).with_fade(0.12) \
		.key(0.0, _pull(0.0)).key(0.22, _pull(1.0)).key(0.45, _pull(0.3)).with(HumanPose.hand(HumanPose.GRIP))

func _pull(k: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.12 - 0.10 * k, -0.10 - 0.16 * k), HIPS_TURN: Vector3(-10.0 - 8.0 * k, 0, 0),
		SPINE: Vector3(-4.0 - 6.0 * k, 0, 4.0 * k), CHEST: Vector3(6.0 - 14.0 * k, 0, 0),
		HEAD: Vector3(-6.0 - 14.0 * k, 0, 6.0 - 12.0 * k), HANDS: Vector3(-0.08, -0.25, 0.90),
		ELBOWS: Vector3(0.7, -0.7, 0), SHOULDERS: Vector3(0, -20, 4), FACE: Vector3(0.65, 0.4 + 0.4 * k, 0.5),
	}

## Zindanda: başı önde, elleri parmaklıkta gibi.
func jailed() -> PoseClip:
	return PoseClip.new(3.2, true).with_fade(0.4) \
		.key(0.0, _bars(-14.0, 0.0)).key(1.0, _bars(0.0, 0.0)).key(1.9, _bars(16.0, 0.0)) \
		.key(2.5, _bars(4.0, 1.0)).key(2.65, _bars(4.0, -1.0)).key(2.8, _bars(4.0, 1.0)).key(2.95, _bars(0.0, -0.5)) \
		.with(HumanPose.hand(HumanPose.GRIP))

func _bars(head_yaw: float, rattle: float) -> Dictionary:
	return {
		SPINE: Vector3(6, 0, 0), CHEST: Vector3(8.0 + rattle * 4.0, 0, 0), HEAD: Vector3(10, head_yaw, 6),
		HANDS: Vector3(0.0, -0.05, 0.62 + rattle * 0.12), ELBOWS: Vector3(0.7, -1, 0),
		WRISTS: Vector3(0, 0, 60), SHOULDERS: Vector3(0, -6, -6), FACE: Vector3(0.4, 0.15, 0.3),
	}

# --- Arkadaşa şaka ---

## Kafasına eşya yedi: başı döner, ayakta zor durur. Döngüdür, bırakılana kadar sürer.
func stunned() -> PoseClip:
	var clip := PoseClip.new(1.5, true).with_fade(0.1)
	for i in 8:
		clip.key(1.5 * i / 8.0, _reel(TAU * i / 8.0))
	return clip

## Baş daire çizer; göğüs ve kalça onu geriden izler.
func _reel(turn: float) -> Dictionary:
	return {
		HIPS: Vector3(0.10 * sin(turn - 1.2), -0.10 + 0.02 * cos(turn * 2.0), 0.06 * cos(turn - 1.2)),
		HIPS_TURN: Vector3(4.0 * cos(turn - 1.2), 0, -6.0 * sin(turn - 1.2)),
		SPINE: Vector3(5.0 + 7.0 * cos(turn - 0.6), 0, -8.0 * sin(turn - 0.6)),
		CHEST: Vector3(7.0 + 8.0 * cos(turn - 0.3), 0, -9.0 * sin(turn - 0.3)),
		HEAD: Vector3(10.0 + 20.0 * cos(turn), 0, -22.0 * sin(turn)),
		SHOULDERS: Vector3(0, -4, -10),
		L_HAND: Vector3(0.38 + 0.16 * sin(turn), -0.70 + 0.10 * sin(turn), 0.22 + 0.16 * cos(turn)),
		R_HAND: Vector3(0.38 - 0.16 * sin(turn), -0.70 - 0.10 * sin(turn), 0.22 + 0.16 * cos(turn)),
		ELBOWS: Vector3(0.7, 0, -0.8), WRISTS: Vector3(0, 0, -25),
		FACE: Vector3(0.45 + 0.15 * sin(turn), 0.45, 1),
	}

## Sersemliği geçti: başını silkeler, gözünü kırpıştırır.
func come_round() -> PoseClip:
	var clip := PoseClip.new(0.75).with_fade(0.12) \
		.key(0.0, {HEAD: Vector3(16, 0, 0), CHEST: Vector3(8, 0, 0), FACE: Vector3(1, 0.2, 1)})
	for i in 5:
		var side := 1.0 - 2.0 * (i % 2)
		clip.key(0.10 + i * 0.09, {HEAD: Vector3(12.0 - 2.0 * i, 26.0 * side, 5.0 * side), CHEST: Vector3(6, 5.0 * side, 0), FACE: Vector3(1, 0.2, 1)})
	return clip.key(0.62, {HEAD: Vector3(-4, 0, 0), CHEST: Vector3(-3, 0, 0), FACE: Vector3(0, 0.3, 1)}) \
		.key(0.75, {HEAD: Vector3.ZERO, CHEST: Vector3.ZERO, FACE: Vector3.ZERO})

## Boş elle arkadaşını iter: kollar bir anda açılır. Ellerin yüksekliğini ThiefView arkadaşının boyuna göre verir.
func shove() -> PoseClip:
	return PoseClip.new(0.55).with_fade(0.05) \
		.key(0.0, _push(Vector3(0.05, -0.10, 0.45), 0.0)).key(0.08, _push(Vector3(-0.04, 0.02, 0.97), 1.0)) \
		.key(0.22, _push(Vector3(-0.04, 0.02, 0.95), 0.9)).key(0.55, _push(Vector3(0.08, -0.75, 0.30), 0.0)) \
		.with(HumanPose.hand(HumanPose.FAN))

func _push(hands: Vector3, k: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.07 * k, 0.16 * k), HIPS_TURN: Vector3(8.0 * k, 0, 0),
		SPINE: Vector3(-4.0 + 15.0 * k, 0, 0), CHEST: Vector3(-4.0 + 17.0 * k, 0, 0), HEAD: Vector3(-4.0 * k, 0, 0),
		HANDS: hands, ELBOWS: Vector3(0.9, -0.7, -0.2), WRISTS: Vector3(0, 0, 60.0 * k), SHOULDERS: Vector3(0, -22.0 * k, 4.0 * k),
		FACE: Vector3(0.45 * k, 0.35 * k, 0),
	}

## İtildi: kollarını yel değirmeni gibi çevirip dengesini bulur. Gövdenin yattığı yönü ThiefView verir.
func shoved() -> PoseClip:
	var clip := PoseClip.new(1.0).with_fade(0.05) \
		.key(0.0, _flail(0.0, 0.6))
	for i in 7:
		clip.key(0.07 + i * 0.10, _flail(i * 1.65, 1.0 - 0.08 * i))
	return clip.key(1.0, {
		HIPS: Vector3.ZERO, HANDS: Vector3(0.18, -0.85, 0.12), ELBOWS: Vector3(0.35, 0, -1), SHOULDERS: Vector3.ZERO, FACE: Vector3.ZERO}) \
		.with(HumanPose.hand(HumanPose.FAN))

func _flail(turn: float, k: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.09 * k, 0), SHOULDERS: Vector3(0, 0, 18.0 * k), ELBOWS: Vector3(0.6, -0.6, -0.5),
		L_HAND: Vector3(0.62, 0.62 * sin(turn), 0.55 * cos(turn)) * k + Vector3(0.18, -0.85, 0.12) * (1.0 - k),
		R_HAND: Vector3(0.62, 0.62 * sin(turn + PI), 0.55 * cos(turn + PI)) * k + Vector3(0.18, -0.85, 0.12) * (1.0 - k),
		FACE: Vector3(0, 0.95 * k, 0.4),
	}

## Arkadaşının saklandığı kapağa yaslanır, içeriden açılmasın diye bastırır. Ellerin yerini ThiefView verir.
func hold_shut() -> PoseClip:
	return PoseClip.new(1.6, true).with_fade(0.18) \
		.key(0.0, _lean_on(0.0, 0.0)).key(0.5, _lean_on(0.25, 8.0)).key(1.0, _lean_on(0.0, 0.0)).key(1.3, _lean_on(0.2, -8.0)) \
		.with(HumanPose.hand(HumanPose.FLAT))

## İçeriden zorlanınca: kapağın her sarsılışında geri itilir, yeniden yüklenir. Darbeler kapakla birlikte büyür.
func hold_shut_hard() -> PoseClip:
	return _jolts(_lean_on).with(HumanPose.hand(HumanPose.FLAT))

## İçeride kapağa omuz atan: kapak, o yüklenince sarsılır.
func hide_push() -> PoseClip:
	return _jolts(_heave).with(HumanPose.hand(HumanPose.FLAT))

## pose_at: darbenin gücü (0-1) ve başın yatması (derece) -> duruş.
func _jolts(pose_at: Callable) -> PoseClip:
	const COUNT := 14
	const FULL := 5.0   # bu kadar darbede en büyüğüne varır
	var clip := PoseClip.new(HideSpot.RATTLE * COUNT, true).with_fade(0.06)
	for i in COUNT:
		var hard := lerpf(0.25, 1.0, minf(i / FULL, 1.0))
		var way := 1.0 if i % 2 == 0 else -1.0
		var at := HideSpot.RATTLE * i
		clip.key(at, pose_at.call(0.0, 5.0 * way * hard)).key(at + HideSpot.RATTLE * 0.3, pose_at.call(hard, 0.0)) \
			.key(at + HideSpot.RATTLE * 0.7, pose_at.call(0.15 * hard, -4.0 * way * hard))
	return clip

func _lean_on(back: float, roll: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.13 + 0.05 * back, -0.16 - 0.06 * back), HIPS_TURN: Vector3(16.0 - 9.0 * back, 0, 0),
		SPINE: Vector3(8.0 - 8.0 * back, 0, 0), CHEST: Vector3(8.0 - 14.0 * back, 0, roll * 0.4), HEAD: Vector3(4.0 - 12.0 * back, roll, roll),
		HANDS: Vector3(0.06, 0.02, 0.74 - 0.10 * back), ELBOWS: Vector3(0.9, -0.8, 0), WRISTS: Vector3(0, 0, 65), SHOULDERS: Vector3(0, -16, 8),
		FACE: Vector3(0.35 + 0.4 * back, 0.35 + 0.3 * back, 0.2),
	}

## Şakayı yapan önce parmağıyla gösterir, sonra karnını tutup güler.
func laugh() -> PoseClip:
	var clip := PoseClip.new(1.6).with_fade(0.12) \
		.key(0.0, _giggle(0.0, 0.0, 0.0)).key(0.14, _giggle(1.0, 0.0, 1.0)).key(0.28, _giggle(1.0, 0.0, 0.0)).key(0.42, _giggle(1.0, 0.1, 1.0))
	for i in 9:
		clip.key(0.58 + i * 0.10, _giggle(0.0, sin(PI * (0.25 + i * 0.075)), 1.0 - (i % 2)))
	return clip.key(1.6, {
		HIPS: Vector3.ZERO, SPINE: Vector3.ZERO, CHEST: Vector3.ZERO, HEAD: Vector3.ZERO, SHOULDERS: Vector3.ZERO,
		HANDS: Vector3(0.12, -0.80, 0.18), ELBOWS: Vector3(0.5, 0, -1), WRISTS: Vector3.ZERO, FACE: Vector3(0.3, 0.2, 0)}) \
		.key(0.0, HumanPose.hand(HumanPose.POINT, 1)).key(0.45, HumanPose.hand(HumanPose.POINT, 1)).key(0.6, HumanPose.hand(HumanPose.FLAT, 1)) \
		.with(HumanPose.hand(HumanPose.FLAT, 0))

## point: sağ el arkadaşını gösterir; bend: gülmekten iki büklüm; ha: her kahkahada sarsılma.
func _giggle(point: float, bend: float, ha: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.04 - 0.06 * bend - 0.03 * ha, -0.06 * bend),
		SPINE: Vector3(-4.0 + 16.0 * bend, 0, 0), CHEST: Vector3(-7.0 + 20.0 * bend + 5.0 * ha, 0, 0),
		HEAD: Vector3(-10.0 + 18.0 * bend - 5.0 * ha, 0, 0), SHOULDERS: Vector3(0, -6, 3.0 + 10.0 * ha),
		L_HAND: Vector3(-0.30, -0.36, 0.46), L_ELBOW: Vector3(1, -0.4, -0.2), L_WRIST: Vector3(0, 0, -45),
		R_HAND: Vector3(-0.22, -0.44, 0.46).lerp(Vector3(0.02, 0.04 + 0.05 * ha, 0.95), point),
		R_ELBOW: Vector3(1, -0.4, -0.2), R_WRIST: Vector3(0, 0, -45.0 * (1.0 - point)),
		FACE: Vector3(0.35 + 0.65 * bend, 0.75 + 0.25 * ha, 0),
	}

# --- Saklanma ---

## Sandık: dizler karında, baş önde.
func hide_chest() -> PoseClip:
	return _hidden({
		HIPS: Vector3(0, -0.62, -0.10), HIPS_TURN: Vector3(4, 0, 0),
		SPINE: Vector3(22, 0, 0), CHEST: Vector3(26, 0, 0), HEAD: Vector3(30, 0, 0),
		L_HAND: Vector3(-0.30, -0.36, 0.58), R_HAND: Vector3(-0.30, -0.50, 0.46), ELBOWS: Vector3(1, -0.4, 0), WRISTS: Vector3(0, 0, -40),
	})

## Yatak altı: yüzüstü uzanır, başını kaldırıp bakar. Başı her boyda gövdenin durduğu noktadadır, bacakları geridedir.
func hide_bed() -> PoseClip:
	return PoseClip.new(2.6, true).with_fade(0.3).key(0.0, _prone(-10.0)).key(1.3, _prone(12.0)) \
		.with(HumanPose.hand(HumanPose.FLAT))

func _prone(head_yaw: float) -> Dictionary:
	return {
		GROUND: Vector3(1, 0.20, 0), HIPS: Vector3(0, 0, -0.75),
		HIPS_TURN: Vector3(88, 0, 0), SPINE: Vector3(-4, 0, 0), CHEST: Vector3(-16, 0, 0),
		HEAD: Vector3(4, head_yaw, 0), FREE: Vector3(1, 0, 0),
		HANDS: Vector3(-0.10, -0.37, 0.62), ELBOWS: Vector3(1, -0.1, 0.1), WRISTS: Vector3(0, 0, 0),
		L_FOOT: Vector3(0.18, -0.97, 0.0), R_FOOT: Vector3(0.10, -0.97, 0.0), ANKLES: Vector3(60, 0, 0),
		FACE: Vector3(0.15, 0, 0),
	}

## Dolap: bir eli ağzında, öbürü göğsünde; göğsü nefesiyle kalkıp iner. Nefesini tutunca hareket donar.
func hide_wardrobe() -> PoseClip:
	return PoseClip.new(2.0, true).with_fade(0.25) \
		.key(0.0, _squeezed(0.0, 0.0)).key(0.9, _squeezed(1.0, 0.12)).key(1.2, _squeezed(0.9, 0.0)) \
		.with(HumanPose.hand(HumanPose.FLAT))

func _squeezed(breath: float, lids: float) -> Dictionary:
	return {
		HIPS: Vector3(0, 0, -0.05), SPINE: Vector3(3, 0, 0), CHEST: Vector3(7.0 - 8.0 * breath, 0, 0), HEAD: Vector3(7.0 - 2.0 * breath, 0, 0),
		SHOULDERS: Vector3(0, -10, 6.0 + 9.0 * breath),
		L_HAND: Vector3(-0.12, 0.32, 0.42), L_ELBOW: Vector3(0.8, -0.8, 0), L_WRIST: Vector3(0, 0, -45),
		R_HAND: Vector3(-0.34, -0.24, 0.42 + 0.03 * breath), R_ELBOW: Vector3(0.7, -1, 0), R_WRIST: Vector3(0, 0, -45),
		FACE: Vector3(lids, 0.0, 0.3),
	}

func _heave(hard: float, roll: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.05, -0.05 - 0.05 * hard), HIPS_TURN: Vector3(4.0 * hard, 0, 0), SPINE: Vector3(4.0 + 4.0 * hard, 0, 0),
		CHEST: Vector3(2.0 + 8.0 * hard, 0, roll * 0.4), HEAD: Vector3(4.0 * hard, 0, roll), SHOULDERS: Vector3(0, -12, 10),
		HANDS: Vector3(0.04, 0.05, 0.38 + 0.06 * hard), ELBOWS: Vector3(0.9, -0.8, 0), WRISTS: Vector3(0, 0, 65),
		FACE: Vector3(0.3 + 0.5 * hard, 0.2 + 0.4 * hard, 0.3),
	}

## Kapağı araladı: öne eğilip aralıktan bakar, bir eli kapakta.
func hide_peek() -> PoseClip:
	return PoseClip.new(2.4, true).with_fade(0.3).key(0.0, _peeking(-14.0)).key(1.0, _peeking(-14.0)).key(1.3, _peeking(14.0)).key(2.1, _peeking(14.0)) \
		.with(HumanPose.hand(HumanPose.FLAT, 0))

func _peeking(yaw: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.03, -0.02), SPINE: Vector3(12, 0, 0), CHEST: Vector3(14, 0, 0), HEAD: Vector3(2, yaw, 0),
		L_HAND: Vector3(0.05, 0.05, 0.48), L_ELBOW: Vector3(0.6, -1, 0), L_WRIST: Vector3(0, 0, 60),
	}

## Perde: karnını içine çeker, kollar yanına yapışık.
func hide_curtain() -> PoseClip:
	return _hidden({
		SPINE: Vector3(-3, 0, 0), CHEST: Vector3(-6, 0, 0), HEAD: Vector3(-6, 0, 0),
		HANDS: Vector3(0.02, -0.97, -0.05), WRISTS: Vector3(0, 0, 40), SHOULDERS: Vector3(0, 0, 8),
	})

func _hidden(channels: Dictionary) -> PoseClip:
	channels[FACE] = Vector3(0.0, 0.0, 0.3)
	var other := channels.duplicate()
	other[FACE] = Vector3(0.12, 0.0, 0.3)
	return PoseClip.new(2.0, true).with_fade(0.25).key(0.0, channels).key(1.0, other)

# --- Su ve rüzgâr ---

## Kurbağalama; ayaklar yerden kesilir.
func swim() -> PoseClip:
	return PoseClip.new(1.3, true).with_fade(0.3) \
		.key(0.0, _stroke(Vector3(-0.12, 0.10, 0.92), Vector3(0.10, -0.92, -0.05), 0.0)) \
		.key(0.45, _stroke(Vector3(0.80, 0.02, 0.30), Vector3(0.12, -0.80, -0.10), 1.0)) \
		.key(0.85, _stroke(Vector3(0.10, -0.35, 0.35), Vector3(0.42, -0.52, 0.10), 0.4)) \
		.with(HumanPose.hand(HumanPose.FLAT))

func _stroke(hand: Vector3, foot: Vector3, rise: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.05 + 0.06 * rise, 0), HIPS_TURN: Vector3(38, 0, 0), SPINE: Vector3(6, 0, 0),
		CHEST: Vector3(-6.0 * rise, 0, 0), HEAD: Vector3(-10.0 - 8.0 * rise, 0, 0),
		FREE: Vector3(1, 0, 0), HANDS: hand, ELBOWS: Vector3(0.8, 0.2, -0.5), FEET: foot,
		ANKLES: Vector3(50, 0, 0), FACE: Vector3(0.2, 0.7 * rise, 0.4),
	}

# --- Beklerken ---

func fidget_scratch() -> PoseClip:
	var clip := PoseClip.new(2.0).with_fade(0.25)
	clip.key(0.0, {R_HAND: Vector3(0.1, -0.7, 0.3), R_ELBOW: Vector3(1, -0.2, -0.2), HEAD: Vector3.ZERO})
	for i in 5:
		var s := 0.06 * (1 if i % 2 else -1)
		clip.key(0.45 + i * 0.22, {R_HAND: Vector3(-0.05 + s, 0.78 + s, 0.05), R_ELBOW: Vector3(1, 0.1, 0.1), HEAD: Vector3(6, -6, 9)})
	return clip.key(2.0, {R_HAND: Vector3(0.1, -0.85, 0.15), R_ELBOW: Vector3(0.5, 0, -1), HEAD: Vector3.ZERO}) \
		.with(HumanPose.hand(HumanPose.GRIP, 1))

func fidget_look() -> PoseClip:
	return PoseClip.new(2.6).with_fade(0.3) \
		.key(0.0, {HEAD: Vector3.ZERO, CHEST: Vector3.ZERO}) \
		.key(0.5, {HEAD: Vector3(4, 48, 0), CHEST: Vector3(0, 14, 0)}) \
		.key(1.1, {HEAD: Vector3(2, 52, 0), CHEST: Vector3(0, 14, 0)}) \
		.key(1.6, {HEAD: Vector3(4, -46, 0), CHEST: Vector3(0, -14, 0)}) \
		.key(2.1, {HEAD: Vector3(0, -50, 0), CHEST: Vector3(0, -14, 0)}) \
		.key(2.6, {HEAD: Vector3.ZERO, CHEST: Vector3.ZERO})

## Uzun oyuncu belini tutar.
func fidget_back() -> PoseClip:
	return PoseClip.new(2.4).with_fade(0.3) \
		.key(0.0, {R_HAND: Vector3(0.1, -0.8, 0.0), R_ELBOW: Vector3(1, 0, -0.4), SPINE: Vector3(4, 0, 0), HEAD: Vector3.ZERO, FACE: Vector3.ZERO}) \
		.key(0.6, {R_HAND: Vector3(0.02, -0.74, -0.32), R_ELBOW: Vector3(1, 0, -0.3), SPINE: Vector3(-10, 0, 0), HEAD: Vector3(-16, 0, 0), FACE: Vector3(0.8, 0.3, 0)}) \
		.key(1.6, {R_HAND: Vector3(0.02, -0.74, -0.32), R_ELBOW: Vector3(1, 0, -0.3), SPINE: Vector3(-13, 0, 4), HEAD: Vector3(-18, 0, 8), FACE: Vector3(0.8, 0.4, 0)}) \
		.key(2.4, {R_HAND: Vector3(0.1, -0.9, 0.05), R_ELBOW: Vector3(0.5, 0, -1), SPINE: Vector3.ZERO, HEAD: Vector3.ZERO, FACE: Vector3.ZERO}) \
		.with(HumanPose.hand(HumanPose.FLAT, 1))

## Kısa oyuncu yerinde duramaz.
func fidget_hop() -> PoseClip:
	var clip := PoseClip.new(1.2).with_fade(0.12)
	for i in 4:
		clip.key(i * 0.3, {HIPS: Vector3(0, -0.22, 0), HANDS: Vector3(0.5, -0.5, 0.2)})
		clip.key(i * 0.3 + 0.15, {HIPS: Vector3(0, 0.05, 0), HANDS: Vector3(0.65, -0.1, 0.2)})
	return clip

# --- Şato sahibi: uyku ---

## Sırtüstü, eller göbekte; horlarken ağzı açılır.
func sleep() -> PoseClip:
	return PoseClip.new(4.0, true).with_fade(0.3) \
		.key(0.0, _asleep(0.0)).key(1.5, _asleep(1.0)).key(1.9, _asleep(0.9)).key(3.2, _asleep(0.0))

func _asleep(breath: float) -> Dictionary:
	return _lying({
		CHEST: Vector3(3.0 - 6.0 * breath, 0, 0), HANDS: Vector3(-0.24, -0.50, 0.66 + 0.04 * breath),
		FACE: Vector3(1.0, 0.10 + 0.75 * breath, 1),
	})

## Sırtüstü yatar, elleri göbeğinin üstünde kavuşur. Sahibin göbeği omuzlarından 0,32 m öndedir.
func _lying(more: Dictionary) -> Dictionary:
	var pose := {
		GROUND: Vector3(1, 0.24, 0), HIPS: Vector3.ZERO, HIPS_TURN: Vector3(-90, 0, 0), SPINE: Vector3(2, 0, 0),
		CHEST: Vector3(2, 0, 0), HEAD: Vector3(8, 0, 6), FREE: Vector3(1, 1, 1),
		FEET: Vector3(0.05, -0.98, 0.0), ANKLES: Vector3(18, 0, 0), HANDS: Vector3(-0.24, -0.50, 0.66),
		ELBOWS: Vector3(1, 0, -0.3), WRISTS: Vector3(0, 0, -58), SHOULDERS: Vector3.ZERO, FACE: Vector3(1, 0.1, 1),
	}
	pose.merge(more, true)
	return pose

## Yerde dik oturur, bacaklar önde.
func _sitting(more: Dictionary) -> Dictionary:
	return _lying({
		HIPS_TURN: Vector3(-6, 0, 0), FREE: Vector3(1, 0, 0), HEAD: Vector3(-6, 0, 0),
		FEET: Vector3(0.08, -0.14, 0.95), ANKLES: Vector3(-80, 0, 0),
		HANDS: Vector3(0.35, -0.55, 0.40), ELBOWS: Vector3(0.6, -0.5, -0.8), FACE: Vector3(0, 0.7, 1),
	}.merged(more, true))

## Ayaklar altında, çömelip kalkarken.
func _rising(more: Dictionary) -> Dictionary:
	return _lying({
		GROUND: Vector3(1, 0.50, 0), HIPS_TURN: Vector3(26, 0, 0), SPINE: Vector3(14, 0, 0), CHEST: Vector3(10, 0, 0),
		FREE: Vector3.ZERO, HEAD: Vector3(6, 0, 0), HANDS: Vector3(0.05, -0.70, 0.55),
		ELBOWS: Vector3(0.8, 0, -0.6), FACE: Vector3(0.2, 0.2, 1),
	}.merged(more, true))

func _upright(more: Dictionary) -> Dictionary:
	return _lying({
		GROUND: Vector3(0, 0.86, 0), HIPS_TURN: Vector3.ZERO, SPINE: Vector3.ZERO, CHEST: Vector3.ZERO,
		FREE: Vector3.ZERO, HEAD: Vector3.ZERO, HANDS: Vector3(0.12, -0.90, 0.10), ELBOWS: Vector3(0.35, 0, -1),
		WRISTS: Vector3(0, 0, -8), FACE: Vector3(0, 0, 0),
	}.merged(more, true))

## Gözleri fal taşı gibi açılır, doğrulur, kalkar, yumruğunu sallar.
func wake() -> PoseClip:
	return PoseClip.new(2.2).with_fade(0.12) \
		.key(0.0, _lying({})) \
		.key(0.14, _lying({FACE: Vector3(0, 0.6, 1)})) \
		.key(0.42, _sitting({HANDS: Vector3(0.55, 0.0, 0.50)})) \
		.key(0.62, _sitting({HEAD: Vector3(-4, 42, 0)})) \
		.key(0.86, _sitting({HEAD: Vector3(-4, -42, 0)})) \
		.key(1.20, _rising({})) \
		.key(1.55, _upright({CHEST: Vector3(-8, 0, 0)})) \
		.key(1.68, _upright({R_HAND: Vector3(0.35, 0.55, 0.40), R_ELBOW: Vector3(1, -0.4, 0), FACE: Vector3(0.3, 1, 0), CHEST: Vector3(8, 0, 0)})) \
		.key(1.80, _upright({R_HAND: Vector3(0.30, 0.30, 0.55), R_ELBOW: Vector3(1, -0.4, 0), FACE: Vector3(0.3, 0.5, 0)})) \
		.key(1.92, _upright({R_HAND: Vector3(0.35, 0.55, 0.40), R_ELBOW: Vector3(1, -0.4, 0), FACE: Vector3(0.3, 1, 0)})) \
		.key(2.04, _upright({R_HAND: Vector3(0.30, 0.25, 0.55), R_ELBOW: Vector3(1, -0.4, 0), FACE: Vector3(0.2, 0.4, 0)})) \
		.key(2.2, _upright({}))

func lie_down() -> PoseClip:
	return PoseClip.new(2.0).with_fade(0.2) \
		.key(0.0, _upright({FACE: Vector3(0.6, 0, 1)})) \
		.key(0.35, _upright({R_HAND: Vector3(-0.30, 0.32, 0.38), R_ELBOW: Vector3(1, -0.3, 0), HEAD: Vector3(-16, 0, 0), FACE: Vector3(0.95, 1, 1)})) \
		.key(0.70, _upright({R_HAND: Vector3(-0.20, 0.10, 0.40), R_ELBOW: Vector3(1, -0.3, 0), FACE: Vector3(0.8, 0.2, 1)})) \
		.key(1.05, _rising({FACE: Vector3(0.7, 0, 1)})) \
		.key(1.42, _sitting({FACE: Vector3(0.8, 0, 1)})) \
		.key(1.80, _lying({})) \
		.key(2.0, _lying({}))

# --- Şato sahibi: arama ---

## Sağ elinde fener, sol elini kulağına veya gözüne götürür.
func search() -> PoseClip:
	var lantern := Vector3(0.10, 0.02, 0.74)
	return PoseClip.new(5.2, true).with_fade(0.3) \
		.key(0.0, _seek(lantern, Vector3(0.12, -0.85, 0.15), 0.0)) \
		.key(0.9, _seek(lantern, Vector3(-0.38, 0.40, 0.40), 34.0)) \
		.key(1.9, _seek(lantern + Vector3(0.1, 0.05, 0), Vector3(-0.38, 0.40, 0.40), -34.0)) \
		.key(2.6, _seek(lantern, Vector3(0.12, -0.85, 0.15), 0.0)) \
		.key(3.4, _seek(lantern - Vector3(0, 0.12, 0), Vector3(0.10, 0.42, 0.02), -18.0)) \
		.key(4.4, _seek(lantern, Vector3(0.10, 0.42, 0.02), 22.0))

func _seek(right: Vector3, left: Vector3, yaw: float) -> Dictionary:
	return {
		R_HAND: right, L_HAND: left, R_ELBOW: Vector3(0.6, -1, -0.2), L_ELBOW: Vector3(1, -0.7, 0),
		HEAD: Vector3(5, yaw, 0), CHEST: Vector3(7, yaw * 0.25, 0), SPINE: Vector3(5, 0, 0),
		R_WRIST: Vector3(0, 0, -5), FACE: Vector3(0.28, 0, 0),
	}

## Kollarını uzatmış, bağırarak koşar.
func chase() -> PoseClip:
	return PoseClip.new(0.6, true).with_fade(0.18) \
		.key(0.0, _grabbing(1.0)).key(0.3, _grabbing(-1.0))

func _grabbing(side: float) -> Dictionary:
	return {
		L_HAND: Vector3(0.12, 0.16 + 0.12 * side, 0.80 + 0.10 * side), R_HAND: Vector3(0.12, 0.16 - 0.12 * side, 0.80 - 0.10 * side),
		ELBOWS: Vector3(0.8, -0.8, 0), WRISTS: Vector3(0, 0, 25), SHOULDERS: Vector3(0, -12, 8),
		HEAD: Vector3(-2, 0, 3.0 * side), FACE: Vector3(0, 0.75 + 0.2 * side, 0),
	}

## Birini gördü: şaşırıp parmağıyla gösterir.
func spot() -> PoseClip:
	return PoseClip.new(0.65).with_fade(0.08) \
		.key(0.0, {R_HAND: Vector3(0.2, -0.4, 0.3), HEAD: Vector3(4, 0, 0), CHEST: Vector3(0, 0, 0), R_ELBOW: Vector3(0.8, -0.6, 0), FACE: Vector3(0, 0.2, 0)}) \
		.key(0.16, {R_HAND: Vector3(0.05, 0.22, 0.96), HEAD: Vector3(-10, 0, 0), CHEST: Vector3(-10, 14, 0), R_ELBOW: Vector3(0.8, -0.6, 0), FACE: Vector3(0, 1, 0)}) \
		.key(0.65, {R_HAND: Vector3(0.05, 0.12, 0.92), HEAD: Vector3(0, 0, 0), CHEST: Vector3(6, 6, 0), R_ELBOW: Vector3(0.8, -0.6, 0), FACE: Vector3(0, 0.8, 0)})

## Kafasına eşya geldi: başı öne düşer, boştaki eliyle kafasını tutup sendeler.
func struck() -> PoseClip:
	var arm := Vector3(1, -0.4, 0)
	var clip := PoseClip.new(1.3).with_fade(0.06) \
		.key(0.0, {HIPS: Vector3.ZERO, CHEST: Vector3.ZERO, HEAD: Vector3.ZERO, L_HAND: Vector3(0.1, -0.8, 0.2), L_ELBOW: arm, FACE: Vector3(0, 0.6, 0)}) \
		.key(0.09, {HIPS: Vector3(0, -0.05, 0.02), CHEST: Vector3(14, 0, 0), HEAD: Vector3(36, 0, 6), L_HAND: Vector3(0.0, 0.2, 0.4), L_ELBOW: arm, FACE: Vector3(1, 0.7, 0)})
	for i in 4:
		var side := 1.0 - 2.0 * (i % 2)
		clip.key(0.32 + i * 0.22, {HIPS: Vector3(0.04 * side, -0.05, 0), CHEST: Vector3(8, 0, 6.0 * side), HEAD: Vector3(14, 0, 12.0 * side),
				L_HAND: Vector3(-0.06, 0.76, 0.08), L_ELBOW: arm, FACE: Vector3(0.75, 0.35, 0)})
	return clip.key(1.3, {HIPS: Vector3.ZERO, CHEST: Vector3.ZERO, HEAD: Vector3.ZERO, L_HAND: Vector3(0.1, -0.7, 0.2), L_ELBOW: arm, FACE: Vector3.ZERO})

## Açtığı kapak yüzüne çarptı: başı arkaya savrulur, burnunu tutup sallanır.
func slammed() -> PoseClip:
	var arm := Vector3(1, -0.5, 0)
	var clip := PoseClip.new(2.4).with_fade(0.04) \
		.key(0.0, {HIPS: Vector3.ZERO, CHEST: Vector3.ZERO, HEAD: Vector3.ZERO, L_HAND: Vector3(-0.1, 0.1, 0.7), L_ELBOW: arm, FACE: Vector3(0, 1, 0)}) \
		.key(0.10, {HIPS: Vector3(0, -0.06, -0.12), CHEST: Vector3(-22, 0, 0), HEAD: Vector3(-30, 0, 0), L_HAND: Vector3(0.5, 0.15, 0.2), L_ELBOW: arm, FACE: Vector3(1, 1, 0)})
	for i in 6:
		var side := 1.0 - 2.0 * (i % 2)
		clip.key(0.42 + i * 0.3, {HIPS: Vector3(0.05 * side, -0.06, -0.03), CHEST: Vector3(-3, 0, 7.0 * side), HEAD: Vector3(-8, 0, 13.0 * side),
				L_HAND: Vector3(-0.36, 0.34, 0.40), L_ELBOW: arm, FACE: Vector3(0.8, 0.3, 0)})
	return clip.key(2.4, {HIPS: Vector3.ZERO, CHEST: Vector3.ZERO, HEAD: Vector3.ZERO, L_HAND: Vector3(0.1, -0.7, 0.2), L_ELBOW: arm, FACE: Vector3.ZERO})

## Eşya sersemletti: sırtüstü sendeler, poposunun üstüne düşüp bir kez zıplar.
func knocked() -> PoseClip:
	return PoseClip.new(0.95).with_fade(0.06) \
		.key(0.0, _upright({HEAD: Vector3(24, 0, 0), HANDS: Vector3(0.3, -0.5, 0.3), FACE: Vector3(0, 0.7, 1)})) \
		.key(0.14, _upright({HIPS_TURN: Vector3(-10, 0, 0), CHEST: Vector3(-14, 0, 0), HEAD: Vector3(-22, 0, 8), HANDS: Vector3(0.60, 0.35, 0.40), FACE: Vector3(0, 1, 1)})) \
		.key(0.34, _sitting({GROUND: Vector3(1, 0.58, 0), HIPS_TURN: Vector3(-20, 0, 0), HEAD: Vector3(-10, 0, 0), HANDS: Vector3(0.65, 0.45, 0.45), FEET: Vector3(0.10, -0.45, 0.70), FACE: Vector3(0, 1, 1)})) \
		.key(0.48, _sitting({GROUND: Vector3(1, 0.20, 0), HIPS_TURN: Vector3(-8, 0, 0), CHEST: Vector3(14, 0, 0), HEAD: Vector3(16, 0, 0), HANDS: Vector3(0.55, 0.10, 0.45), FACE: Vector3(0.9, 0.6, 1)})) \
		.key(0.60, _sitting({GROUND: Vector3(1, 0.32, 0), HEAD: Vector3(-6, 0, 0), HANDS: Vector3(0.50, 0.0, 0.45), FEET: Vector3(0.10, 0.0, 0.93), FACE: Vector3(0.6, 0.6, 1)})) \
		.key(0.74, _woozy(0.0, 0.0)).key(0.95, _woozy(0.0, 0.0))

## Yerde oturur, başı döner. Fener sağında yerde durur; sol eli bir başında, bir dizinin üstünde. Döngüdür.
func dazed() -> PoseClip:
	var clip := PoseClip.new(4.4, true).with_fade(0.2)
	for i in 16:
		var hand := smoothstep(4.0, 6.0, float(i)) * (1.0 - smoothstep(12.0, 14.0, float(i)))
		clip.key(4.4 * i / 16.0, _woozy(TAU * i / 8.0, hand))
	return clip

## Baş daire çizer, göğüs onu geriden izler. hand: sol elin başa gitmesi.
func _woozy(turn: float, hand: float) -> Dictionary:
	return _sitting({
		HIPS_TURN: Vector3(-4, 0, 0), SPINE: Vector3(8.0 + 4.0 * cos(turn - 0.9), 0, -5.0 * sin(turn - 0.9)),
		CHEST: Vector3(10.0 + 6.0 * cos(turn - 0.6), 0, -7.0 * sin(turn - 0.6)), HEAD: Vector3(12.0 + 17.0 * cos(turn), 0, -20.0 * sin(turn)),
		L_HAND: Vector3(0.12, -0.72, 0.52).lerp(Vector3(-0.06, 0.76, 0.08), hand), L_ELBOW: Vector3(1, -0.4, -0.3 * (1.0 - hand)),
		R_HAND: Vector3(0.42, -0.72, 0.28), R_ELBOW: Vector3(0.9, 0, -0.6), WRISTS: Vector3(0, 0, -20), SHOULDERS: Vector3(0, -4, -8),
		FACE: Vector3(0.5 + 0.2 * sin(turn), 0.4 + 0.15 * cos(turn), 1),
	})

## Sersemliği geçti: başını silkeler, ayağa fırlar.
func get_up() -> PoseClip:
	return PoseClip.new(1.0).with_fade(0.12) \
		.key(0.0, _sitting({HEAD: Vector3(6, 0, 0), FACE: Vector3(1, 0.1, 1)})) \
		.key(0.09, _sitting({HEAD: Vector3(4, 30, 0), FACE: Vector3(1, 0.1, 1)})).key(0.18, _sitting({HEAD: Vector3(4, -30, 0), FACE: Vector3(1, 0.1, 1)})) \
		.key(0.27, _sitting({HEAD: Vector3(2, 22, 0), FACE: Vector3(0.8, 0.2, 1)})).key(0.36, _sitting({HEAD: Vector3(-4, 0, 0), FACE: Vector3(0, 0.6, 1)})) \
		.key(0.62, _rising({FACE: Vector3(0.3, 0.7, 1)})).key(0.88, _upright({CHEST: Vector3(-6, 0, 0), FACE: Vector3(0.3, 0.6, 0)})).key(1.0, _upright({}))

# --- Sahibin misafiri ---

## Elleri havada, ağzı açık koşar.
func panic() -> PoseClip:
	return PoseClip.new(0.5, true).with_fade(0.12) \
		.key(0.0, _panicking(1.0)).key(0.25, _panicking(-1.0)).with(HumanPose.hand(HumanPose.FAN))

func _panicking(side: float) -> Dictionary:
	return {
		L_HAND: Vector3(0.42 + 0.14 * side, 0.82, 0.12), R_HAND: Vector3(0.42 - 0.14 * side, 0.82, 0.12),
		ELBOWS: Vector3(1, -0.2, -0.3), SHOULDERS: Vector3(0, 0, 18), CHEST: Vector3(-6, 0, 5.0 * side),
		HEAD: Vector3(-12, 0, 6.0 * side), FACE: Vector3(0, 1, 0),
	}

## Çocuk sandığı cüceye eğilip el sallar.
func wave() -> PoseClip:
	return PoseClip.new(0.7, true).with_fade(0.25) \
		.key(0.0, _waving(1.0)).key(0.35, _waving(-1.0)).with(HumanPose.hand(HumanPose.FAN))

func _waving(side: float) -> Dictionary:
	return {
		L_HAND: Vector3(0.42 + 0.20 * side, 0.52, 0.42), L_ELBOW: Vector3(1, -0.6, 0), SPINE: Vector3(12, 0, 0),
		CHEST: Vector3(10, 0, -3.0 * side), HEAD: Vector3(12, 0, 7.0 * side), FACE: Vector3(0.45, 0.55, 0),
	}

## Vazgeçti: omuzları düşük, esneyerek döner.
func tired() -> PoseClip:
	var arm := Vector3(0.10, -0.95, 0.14)
	return PoseClip.new(5.0, true).with_fade(0.5) \
		.key(0.0, _weary(arm, 0.0)).key(1.6, _weary(arm, 0.0)) \
		.key(2.2, _weary(Vector3(-0.32, 0.30, 0.40), 1.0)).key(3.0, _weary(Vector3(-0.32, 0.30, 0.40), 0.9)) \
		.key(3.7, _weary(arm, 0.1))

func _weary(left: Vector3, yawn: float) -> Dictionary:
	return {
		L_HAND: left, L_ELBOW: Vector3(1, -0.4, -0.4), R_HAND: Vector3(0.12, -0.92, 0.12),
		SPINE: Vector3(8.0 - 10.0 * yawn, 0, 0), CHEST: Vector3(12.0 - 16.0 * yawn, 0, 0),
		HEAD: Vector3(14.0 - 28.0 * yawn, 0, 4), SHOULDERS: Vector3(0, -4, -10.0 + 14.0 * yawn),
		FACE: Vector3(0.62 + 0.35 * yawn, yawn, 0.6),
	}

## Yatağın altına, sandığın içine: eğilip bakar.
func peek_low() -> PoseClip:
	return PoseClip.new(2.0).with_fade(0.2) \
		.key(0.0, _bend_down(0.0, 0.0)).key(0.4, _bend_down(0.55, 0.0)).key(0.95, _bend_down(0.6, 8.0)) \
		.key(1.2, _bend_down(1.0, 18.0)).key(1.6, _bend_down(1.0, -20.0)).key(2.0, _bend_down(0.0, 0.0))

func _bend_down(k: float, yaw: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.30 * k, -0.18 * k), HIPS_TURN: Vector3(38.0 * k, 0, 0), SPINE: Vector3(24.0 * k, 0, 0),
		CHEST: Vector3(18.0 * k, 0, 0), HEAD: Vector3(28.0 * k, yaw, 0),
		R_HAND: Vector3(0.15, -0.55 - 0.05 * k, 0.45 + 0.30 * k), L_HAND: Vector3(0.05, -0.85 + 0.05 * k, 0.20 + 0.15 * k),
		R_ELBOW: Vector3(0.8, 0, -0.6), FACE: Vector3(0.35 * k, 0, 0.5),
	}

## Dolap ve perde: kulpu tutup yoklar, sonra açıp içine uzanır.
func peek_high() -> PoseClip:
	return PoseClip.new(2.0).with_fade(0.2) \
		.key(0.0, _pull_aside(0.0, 0.0, 0.0)).key(0.35, _pull_aside(1.0, -0.15, 0.0)) \
		.key(0.5, _pull_aside(1.0, -0.08, 6.0)).key(0.65, _pull_aside(1.0, -0.17, -6.0)).key(0.95, _pull_aside(1.0, -0.12, 0.0)) \
		.key(1.2, _pull_aside(1.0, 0.55, 16.0)).key(1.6, _pull_aside(1.0, 0.55, -14.0)).key(2.0, _pull_aside(0.0, 0.0, 0.0))

func _pull_aside(k: float, out: float, yaw: float) -> Dictionary:
	return {
		L_HAND: Vector3(0.10, -0.90, 0.10).lerp(Vector3(out, 0.10, 0.78 - 0.25 * absf(out)), k), L_ELBOW: Vector3(0.8, -0.8, -0.2),
		SPINE: Vector3(9.0 * k, 0, 0), CHEST: Vector3(12.0 * k, 0, 0), HEAD: Vector3(4.0 * k, yaw, 8.0 * k), FACE: Vector3(0.25 * k, 0.2 * k, 0.5),
	}

## Öne atılıp yakalar ve havaya kaldırır.
func catch() -> PoseClip:
	return PoseClip.new(1.3).with_fade(0.08) \
		.key(0.0, _lunge(Vector3(0.45, 0.25, 0.45), -4.0, 0.0)) \
		.key(0.18, _lunge(Vector3(-0.02, -0.10, 0.92), 22.0, 1.0)) \
		.key(0.42, _lunge(Vector3(0.0, 0.45, 0.80), -8.0, 0.0)) \
		.key(1.0, _lunge(Vector3(0.0, 0.52, 0.78), -10.0, 0.0)) \
		.key(1.3, _lunge(Vector3(0.10, -0.30, 0.55), 0.0, 0.0))

func _lunge(hands: Vector3, lean: float, low: float) -> Dictionary:
	return {
		HANDS: hands, ELBOWS: Vector3(0.9, -0.8, 0), WRISTS: Vector3(0, 0, -10), HIPS: Vector3(0, -0.12 * low, 0.12 * low),
		SPINE: Vector3(lean * 0.6, 0, 0), CHEST: Vector3(lean, 0, 0), HEAD: Vector3(-6, 0, 0),
		SHOULDERS: Vector3(0, -10, 8), FACE: Vector3(0.1, 0.8, 0),
	}
