class_name EmoteClips
extends RefCounted
## Emote'ların duruşları; adları Emotes.ALL'daki gibidir. Sayıların anlamı: HumanPose.
## Tek elle yapılanlar sağ eldedir. Sağ elinde küçük eşya tutan "<ad>_left" ile aynısını sol eliyle yapar.
## Yüze, dizlere ve öteki ele değen ellerin yerini ThiefView verir; anları audio/ ile ortaktır.

const LEFT := "_left"

const HIPS := HumanPose.HIPS
const HIPS_TURN := HumanPose.HIPS_TURN
const SPINE := HumanPose.SPINE
const CHEST := HumanPose.CHEST
const NECK := HumanPose.NECK
const HEAD := HumanPose.HEAD
const FACE := HumanPose.FACE
const SHOULDERS := HumanPose.SHOULDERS
const HANDS := HumanPose.HANDS
const ELBOWS := HumanPose.ELBOWS
const L_HAND := HumanPose.L_HAND
const R_HAND := HumanPose.R_HAND
const L_ELBOW := HumanPose.L_ELBOW
const R_ELBOW := HumanPose.R_ELBOW
const L_SHOULDER := HumanPose.L_SHOULDER
const R_SHOULDER := HumanPose.R_SHOULDER
const L_SEEN := HumanPose.L_SEEN
const R_SEEN := HumanPose.R_SEEN

const L := 0
const R := 1

# Yönler sol ele göredir: x dışarı
const UP := Vector3.UP
const DOWN := Vector3.DOWN
const AHEAD := Vector3.BACK
const TO_SELF := Vector3.FORWARD
const INWARD := Vector3.LEFT

## Yalnızca orta parmak dik.
const RUDE: Array[Vector3] = [Vector3(0.96, -0.04, 0.96), Vector3(1.0, 0, 0), Vector3(91, 23, 0)]
## Yumruk, başparmak işaret ve orta parmağın arasından çıkar.
const FIG: Array[Vector3] = [Vector3(1.0, 1.0, 1.0), Vector3(1.0, 1.3, 0), Vector3(15, 49, 0)]
## İşaret parmağı yukarı, başparmak yana: L harfi.
const ELL: Array[Vector3] = [Vector3(-0.03, 1.0, 1.0), Vector3(1.0, 0, 0), Vector3(0, -42, -6)]

static func has(clip_name: StringName) -> bool:
	return StringName(String(clip_name).trim_suffix(LEFT)) in Emotes.ALL

static func make(clip_name: StringName) -> PoseClip:
	var clip: PoseClip = EmoteClips.new().call(String(clip_name).trim_suffix(LEFT))
	return clip.mirrored() if String(clip_name).ends_with(LEFT) else clip

## Bir elin parmakları ve yönü. way: parmakların, palm: avucun baktığı yön; dışarı doğru x artı.
func _hand(side: int, fingers: Array[Vector3], way: Vector3, palm: Vector3) -> Dictionary:
	var out := HumanPose.hand(fingers, side)
	out[HumanPose.L_LITTLE + side] += Vector3(0, 0, 1)
	out[HumanPose.L_PALM + side] = HumanPose.facing(way, palm)
	return out

func _mix(a: Array[Vector3], b: Array[Vector3], k: float) -> Array[Vector3]:
	return [a[0].lerp(b[0], k), a[1].lerp(b[1], k), a[2].lerp(b[2], k)]

# --- Tek elle, yürürken de yapılanlar ---

## Sol el görünmez bir kolu çevirir, sağ yumruktan orta parmak kurmalı oyuncak gibi yükselir ve fırlar.
func middle_finger() -> PoseClip:
	const POP := 0.80
	var clip := PoseClip.new(Emotes.SECONDS[&"middle_finger"]).with_fade(0.14)
	for i in 9:
		var at := 0.15 + 0.60 * i / 8.0
		var turn := TAU * 2.0 * i / 8.0
		clip.key(at, {
			SPINE: Vector3(3, -6, 0), CHEST: Vector3(6, -8, 0), HEAD: Vector3(12, -10, 6.0 * sin(turn)), SHOULDERS: Vector3(0, -8, 6),
			R_HAND: Vector3(-0.12, -0.12, 0.66), R_ELBOW: Vector3(0.6, -1, 0),
			L_HAND: Vector3(-0.34, -0.20 + 0.13 * sin(turn), 0.60 + 0.13 * cos(turn)), L_ELBOW: Vector3(0.9, -0.6, 0),
			R_SEEN: Vector3(0.05, -0.17, 0.42), L_SEEN: Vector3(0.10, -0.19 + 0.05 * sin(turn), 0.40 + 0.05 * cos(turn)),
			FACE: Vector3(0.35, 0.05, 0.6),
		}.merged(_hand(R, _mix(HumanPose.FIST, RUDE, 0.65 * i / 8.0), UP, TO_SELF)).merged(_hand(L, HumanPose.FIST, AHEAD, INWARD)))
	clip.key(POP, _flip(1.0, 1.25)).key(POP + 0.12, _flip(0.8, 1.0))
	for i in 3:
		clip.key(1.15 + i * 0.36, _flip(1.0, 1.12)).key(1.32 + i * 0.36, _flip(0.7, 1.0))
	return clip

## out: elin uzanması (0-1); high: yükselmesi.
func _flip(out: float, high: float) -> Dictionary:
	return {
		SPINE: Vector3(-5, 8, 0), CHEST: Vector3(-9, 12, -4), HEAD: Vector3(-9.0 * high, 4, -8), SHOULDERS: Vector3(0, -6, 6),
		R_HAND: Vector3(0.30, 0.16 * high, 0.66 + 0.16 * out), R_ELBOW: Vector3(0.7, -1, 0),
		L_HAND: Vector3(0.12, -0.62, -0.08), L_ELBOW: Vector3(1, 0, -0.5),
		R_SEEN: Vector3(0.04, -0.22 + 0.07 * high, 0.36 + 0.08 * out), L_SEEN: HumanPose.OUT_OF_SIGHT,
		FACE: Vector3(0.45, 0.55 * high, 0.5),
	}.merged(_hand(R, RUDE, Vector3(0.0, 1.0, 0.10), TO_SELF)).merged(_hand(L, HumanPose.FIST, Vector3(-0.5, -0.8, 0.2), INWARD))

## Nanik: başparmak burunda, parmaklar yelpaze gibi açılıp dalgalanır; öteki el onun ucuna eklenir.
func nose_thumb() -> PoseClip:
	var clip := PoseClip.new(Emotes.SECONDS[&"nose_thumb"]).with_fade(0.16)
	clip.key(0.0, {HIPS: Vector3.ZERO, SPINE: Vector3.ZERO, CHEST: Vector3.ZERO, HEAD: Vector3.ZERO, FACE: Vector3.ZERO})
	var steps := 24
	for i in steps + 1:
		var at := 0.35 + (Emotes.SECONDS[&"nose_thumb"] - 0.35) * i / steps
		var turn := (at - 0.35) * TAU / 0.42
		var sway := sin((at - 0.35) * TAU / 0.84)
		clip.key(at, {
			HIPS: Vector3(0.05 * sway, -0.04 + 0.02 * cos(turn), -0.05), SPINE: Vector3(8, 0, -3.0 * sway), CHEST: Vector3(6, 0, -4.0 * sway),
			HEAD: Vector3(-4, 0, 13.0 * sway), SHOULDERS: Vector3(0, -8, 12),
			R_HAND: Vector3(-0.30, 0.30, 0.55), L_HAND: Vector3(-0.30, 0.34, 0.85), ELBOWS: Vector3(1, -0.5, 0),
			R_SEEN: Vector3(0.05, -0.16, 0.30), L_SEEN: Vector3(0.02, -0.17, 0.46),
			FACE: Vector3(0.25, 0.45 + 0.25 * cos(turn), 0.4),
		}.merged(_hand(R, _wave(turn), UP + AHEAD * 0.15, INWARD)).merged(_hand(L, _wave(turn - 2.4), UP + AHEAD * 0.15, INWARD)))
	return clip

## Parmaklar serçeden işarete sırayla kapanıp açılır.
func _wave(turn: float) -> Array[Vector3]:
	var shut := func(late: float) -> float: return 0.16 + 0.30 * sin(turn - late)
	return [Vector3(shut.call(2.7), shut.call(1.8), shut.call(0.9)), Vector3(shut.call(0.0), 1.0, 0), Vector3(-6, -28, -8)]

## Nah: sol el, ileri fırlayan sağ kolun dirseğine vurur; başparmak parmakların arasındadır.
func fig() -> PoseClip:
	const HIT := 0.40
	var clip := PoseClip.new(Emotes.SECONDS[&"fig"]).with_fade(0.12) \
		.key(0.0, _fig(0.0, 0.0)).key(0.24, _fig(0.0, 0.0)).key(HIT, _fig(1.0, 0.0)).key(HIT + 0.10, _fig(0.92, 0.0))
	for i in 4:
		clip.key(0.75 + i * 0.34, _fig(0.94, 1.0 if i % 2 == 0 else -1.0)).key(0.92 + i * 0.34, _fig(1.0, 0.0))
	return clip

func _fig(out: float, shake: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.05 * out, 0.06 * out), SPINE: Vector3(-5.0 + 11.0 * out, 4.0 + 6.0 * out, 0), CHEST: Vector3(-6.0 + 12.0 * out, 14.0 * out - 8.0, 0),
		HEAD: Vector3(-6.0 + 8.0 * out, -5.0 + 5.0 * shake, 7.0 * shake), R_SHOULDER: Vector3(0, -16.0 * out, 6), L_SHOULDER: Vector3(0, -18.0 * out, 0),
		R_HAND: Vector3(0.10, -0.35, 0.30).lerp(Vector3(-0.02 + 0.06 * shake, 0.34, 0.72), out), R_ELBOW: Vector3(0.4, -1, 0.1),
		L_HAND: Vector3(0.25, 0.0, 0.55).lerp(Vector3(-0.42, -0.16, 0.48), out), L_ELBOW: Vector3(1, -0.7, 0),
		R_SEEN: Vector3(0.14, -0.26, 0.24).lerp(Vector3(0.05 + 0.02 * shake, -0.12, 0.46), out), L_SEEN: Vector3(0.16, -0.24, 0.30).lerp(Vector3(0.02, -0.24, 0.34), out),
		FACE: Vector3(0.30, 0.20 + 0.40 * out, 0.5), HumanPose.R_THUMB_ROOT: Vector3(0.024, -0.004, -0.006),
	}.merged(_hand(R, FIG, Vector3(0, 0.6, 0.8), Vector3(0, -0.8, 0.6))).merged(_hand(L, HumanPose.FLAT, Vector3(-0.95, 0.15, 0.1), Vector3(-0.1, -1.0, 0.1)))

## Alay alkışı: gözleri yarı kapalı, tek tek ve ağır.
func slow_clap() -> PoseClip:
	var clip := PoseClip.new(Emotes.SECONDS[&"slow_clap"]).with_fade(0.2).key(0.0, _clap(0.8, 0.0))
	for i in 5:
		var at := 0.45 + 0.60 * i
		clip.key(at - 0.14, _clap(1.0, 0.0)).key(at, _clap(0.0, 1.0)).key(at + 0.10, _clap(0.05, 0.8))
	return clip.key(3.45, _clap(0.9, 0.0))

## open: avuçların arası (0-1). nod: her şakta küçümseyen baş sallama.
func _clap(open: float, nod: float) -> Dictionary:
	return {
		HIPS: Vector3(0.05, -0.02, 0), HIPS_TURN: Vector3(0, 0, 4), SPINE: Vector3(-4, 0, -5), CHEST: Vector3(-5.0 + 3.0 * nod, 0, -3),
		HEAD: Vector3(-9.0 + 13.0 * nod, 0, 11), SHOULDERS: Vector3(0, -8, 0),
		L_HAND: Vector3(0.06 * open, -0.22, 0.52), R_HAND: Vector3(0.46 * open, -0.22 + 0.10 * open, 0.52), ELBOWS: Vector3(0.9, -1, -0.2),
		L_SEEN: Vector3(0.028, -0.20, 0.36), R_SEEN: Vector3(0.028 + 0.18 * open, -0.20 + 0.04 * open, 0.36),
		FACE: Vector3(0.62, 0.06, 0.4),
	}.merged(_hand(L, HumanPose.FLAT, Vector3(-0.12, 0.65, 0.75), INWARD)).merged(_hand(R, HumanPose.FLAT, Vector3(-0.05, 0.45, 0.9), INWARD))

## Ezik: alnında L, öteki eli belinde.
func loser() -> PoseClip:
	var clip := PoseClip.new(Emotes.SECONDS[&"loser"]).with_fade(0.16).key(0.0, _ell(0.0)).key(0.45, _ell(0.0))
	for i in 5:
		clip.key(0.75 + i * 0.36, _ell(1.0 if i % 2 == 0 else -1.0))
	return clip

func _ell(sway: float) -> Dictionary:
	return {
		HIPS: Vector3(0.06 * sway, -0.03, 0), HIPS_TURN: Vector3(0, 0, 3.0 * sway), SPINE: Vector3(5, 0, -3.0 * sway), CHEST: Vector3(6, 0, -4.0 * sway),
		HEAD: Vector3(5, 0, 11.0 * sway), R_SHOULDER: Vector3(0, -8, 16),
		R_HAND: Vector3(-0.15, 0.55, 0.45), R_ELBOW: Vector3(1, -0.4, 0),
		L_HAND: Vector3(0.12, -0.62, -0.02), L_ELBOW: Vector3(1, 0, -0.5),
		R_SEEN: Vector3(0.07 + 0.015 * sway, -0.05, 0.36), L_SEEN: HumanPose.OUT_OF_SIGHT,
		FACE: Vector3(0.3, 0.45, 0.3),
	}.merged(_hand(R, ELL, UP, AHEAD)).merged(_hand(L, HumanPose.FIST, Vector3(-0.5, -0.8, 0.2), INWARD))

## Gel gel: kolu önde, avucu yukarıda, dört parmağıyla çağırır.
func come_on() -> PoseClip:
	var clip := PoseClip.new(Emotes.SECONDS[&"come_on"]).with_fade(0.16).key(0.0, _beckon(0.0)).key(0.26, _beckon(0.0))
	for i in 4:
		var at := 0.40 + 0.45 * i
		clip.key(at, _beckon(1.0)).key(at + 0.10, _beckon(0.9)).key(at + 0.26, _beckon(0.0))
	return clip

func _beckon(shut: float) -> Dictionary:
	return {
		HIPS: Vector3(0, -0.06, 0.02), HIPS_TURN: Vector3(-3, 0, 0), SPINE: Vector3(-5, 10, 0), CHEST: Vector3(-8, 14, 0),
		HEAD: Vector3(-10.0 - 5.0 * shut, -4, -7), R_SHOULDER: Vector3(0, -12, 2), L_SHOULDER: Vector3(0, 8, 0),
		R_HAND: Vector3(-0.05, -0.10 + 0.05 * shut, 0.84 - 0.06 * shut), R_ELBOW: Vector3(0.4, -1, 0),
		L_HAND: Vector3(0.12, -0.62, -0.02), L_ELBOW: Vector3(1, 0, -0.5),
		R_SEEN: Vector3(0.09, -0.20 + 0.02 * shut, 0.42 - 0.03 * shut), L_SEEN: HumanPose.OUT_OF_SIGHT,
		FACE: Vector3(0.40, 0.12 + 0.2 * shut, 0.3),
	}.merged(_hand(R, _mix(HumanPose.FLAT, [Vector3(0.85, 0.85, 0.85), Vector3(0.85, 0, 0), Vector3(10, 0, 0)], shut),
			Vector3(0, 0.45, 0.9), Vector3(0, 0.9, -0.45))).merged(_hand(L, HumanPose.FIST, Vector3(-0.5, -0.8, 0.2), INWARD))

# --- Bütün gövdeyle ---

## Elleri dizlerinde, kalçası her çeyrek saniyede bir vuruş; arada omzunun üstünden arkasına bakar.
func twerk() -> PoseClip:
	const BEAT := 0.25
	const BEATS := 16
	var clip := PoseClip.new(BEAT * BEATS, true).with_fade(0.2)
	for i in BEATS:
		var bar := i / 4
		var look: float = [0.0, 52.0, 0.0, -52.0][bar]
		var side: float = [0.0, 0.10, 0.0, -0.10][bar]
		var hit := 1.3 if i % 8 in [4, 7] else 1.0  # sesteki şaklar
		clip.key(BEAT * i, _twerk(hit, side, look)).key(BEAT * (i + 0.5), _twerk(0.0, side, look))
	return clip

func _twerk(hit: float, side: float, look: float) -> Dictionary:
	var hips := lerpf(6.0, 40.0, hit)
	return {
		HIPS: Vector3(side, -0.30 + 0.06 * hit, -0.20 - 0.08 * hit), HIPS_TURN: Vector3(hips, 0, side * 40.0),
		SPINE: Vector3(46.0 - hips * 0.75, 0, 0), CHEST: Vector3(14.0 - hips * 0.2, 0, 0),
		HEAD: Vector3(-6.0 + 5.0 * hit, look, look * 0.12), SHOULDERS: Vector3(0, -6, 4.0 * hit),
		HANDS: Vector3(0.10, -0.80, 0.10), ELBOWS: Vector3(1, 0.1, -0.5),
		FACE: Vector3(0.35, 0.35 + 0.3 * hit, 1),
	}.merged(_hand(L, HumanPose.FLAT, Vector3(-0.3, -0.6, 0.7), Vector3(-0.2, -0.7, -0.6))) \
			.merged(_hand(R, HumanPose.FLAT, Vector3(-0.3, -0.6, 0.7), Vector3(-0.2, -0.7, -0.6)))

## Korkak tavuk: elleri koltuk altında, dirsekleri kanat gibi çırpar, başıyla gagalar. Yedinci çırpışta başını atıp öter.
func chicken() -> PoseClip:
	const FLAP := 0.30
	var clip := PoseClip.new(FLAP * 8, true).with_fade(0.16)
	for i in 8:
		var turn := 1.0 if i < 4 else -1.0
		var crow := 1.0 if i == 7 else 0.0
		clip.key(FLAP * i, _wings(1.0, turn, i % 2, crow)).key(FLAP * (i + 0.5), _wings(0.0, turn, i % 2, crow))
	return clip

func _wings(down: float, turn: float, peck: int, crow: float) -> Dictionary:
	var nod := down * peck * (1.0 - crow)
	return {
		HIPS: Vector3(0.05 * turn, -0.16 + 0.10 * (1.0 - down), -0.06), HIPS_TURN: Vector3(18, 10.0 * turn, 0), SPINE: Vector3(10, 6.0 * turn, 0), CHEST: Vector3(4, 6.0 * turn, 0),
		NECK: Vector3(-6.0 + 34.0 * nod - 10.0 * crow, 0, 0), HEAD: Vector3(-4.0 - 10.0 * nod - 26.0 * crow, 16.0 * turn, 0), SHOULDERS: Vector3(0, 0, 18.0 - 14.0 * down),
		HANDS: Vector3(0.14, -0.26, 0.34), ELBOWS: Vector3(1, 0.75 - 1.7 * down, -0.45),
		FACE: Vector3(0.05 + 0.6 * crow, 0.15 + 0.75 * maxf(nod, crow), 1),
	}.merged(HumanPose.hand(HumanPose.FIST))
