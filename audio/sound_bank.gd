class_name SoundBank
extends RefCounted
## Seslerin adları ve ayarları. Ad, `sfx/` altındaki dosya yoludur: "cat/meow".
## Bir sesin çeşitleri `meow_1.ogg`, `meow_2.ogg`... diye durur; aynı çeşit art arda çalmaz.
## Yeni ses eklemek: dosyayı `_build/build_sfx.py` ile üret, adını buraya yaz.

const ROOT := "res://audio/sfx/%s.ogg"

## Ad -> [duyulduğu uzaklık (m), perdenin rastgele oynadığı oran].
const CUES: Dictionary[StringName, Array] = {
	&"step/stone": [18.0, 0.06], &"step/wood": [18.0, 0.06], &"step/carpet": [14.0, 0.06], &"step/grass": [16.0, 0.06],
	&"step/heavy": [30.0, 0.05], &"step/creak": [30.0, 0.08], &"step/owner": [26.0, 0.04], &"step/cat": [12.0, 0.08],
	&"cat/stir": [18.0, 0.04], &"cat/wake": [35.0, 0.03], &"cat/meow": [30.0, 0.05], &"cat/scared": [30.0, 0.04],
	&"owner/wake": [60.0, 0.0], &"owner/mutter": [28.0, 0.03], &"owner/spot": [40.0, 0.02],
	&"owner/give_up": [35.0, 0.02], &"owner/bed": [30.0, 0.0], &"owner/laugh": [40.0, 0.0], &"owner/cough": [25.0, 0.03],
	&"item/hit_metal": [28.0, 0.08], &"item/hit_metal_big": [40.0, 0.05], &"item/hit_glass": [24.0, 0.08],
	&"item/hit_wood": [22.0, 0.08], &"item/hit_stone": [24.0, 0.08], &"item/hit_soft": [14.0, 0.08],
	&"item/hit_coins": [22.0, 0.05], &"item/break": [45.0, 0.05],
	&"item/pick_metal": [12.0, 0.05], &"item/pick_glass": [12.0, 0.05], &"item/pick_wood": [12.0, 0.05],
	&"item/pick_soft": [10.0, 0.05], &"item/pick_coins": [14.0, 0.05],
	&"item/secure": [30.0, 0.0], &"item/pour_milk": [14.0, 0.03],
	&"height/stop": [18.0, 0.03], &"height/limit": [18.0, 0.0],
	&"hide/wardrobe": [16.0, 0.04], &"hide/chest": [16.0, 0.04], &"hide/bed": [12.0, 0.05], &"hide/curtain": [12.0, 0.05],
	&"door/open": [22.0, 0.06], &"door/close": [24.0, 0.06],
	&"jail/caught": [40.0, 0.0], &"jail/close": [40.0, 0.03], &"jail/open": [35.0, 0.03], &"jail/keys": [16.0, 0.05],
	&"time/tick": [0.0, 0.0], &"time/bell": [0.0, 0.0],
	&"ambience/owl": [60.0, 0.05], &"ambience/house": [30.0, 0.08], &"ambience/drip": [16.0, 0.08],
	&"ui/hover": [0.0, 0.03], &"ui/click": [0.0, 0.02], &"ui/confirm": [0.0, 0.0], &"ui/back": [0.0, 0.0], &"ui/toast": [0.0, 0.0],
}
## Kesintisiz dönen sesler ve duyuldukları uzaklık (m); 0 yönsüzdür.
const LOOPS: Dictionary[StringName, float] = {
	&"cat/sleep": 11.0, &"cat/drink": 12.0, &"owner/snore": 26.0,
	&"height/grow": 20.0, &"height/shrink": 20.0, &"voice/hum": 24.0, &"hide/heartbeat": 0.0,
	&"ambience/night": 0.0, &"ambience/crickets": 0.0,
	&"ambience/fire": 11.0, &"ambience/clock_big": 14.0, &"ambience/clock_small": 7.0,
}

var _variants: Dictionary[StringName, Array] = {}
var _last: Dictionary[StringName, int] = {}

static func has(cue: StringName) -> bool:
	return CUES.has(cue) or LOOPS.has(cue)

static func reach(cue: StringName) -> float:
	return LOOPS[cue] if LOOPS.has(cue) else CUES[cue][0]

## Sesin dosyaları; tek çeşitliyse numarasızdır.
static func files(cue: StringName) -> Array[String]:
	if ResourceLoader.exists(ROOT % cue):
		return [ROOT % cue]
	var out: Array[String] = []
	while ResourceLoader.exists(ROOT % ("%s_%d" % [cue, out.size() + 1])):
		out.append(ROOT % ("%s_%d" % [cue, out.size() + 1]))
	return out

## Çeşitlerden biri; bir öncekinden farklıdır.
func pick(cue: StringName) -> AudioStream:
	if not _variants.has(cue):
		_variants[cue] = files(cue).map(func(path: String) -> AudioStream: return _load(path, LOOPS.has(cue)))
	var options := _variants[cue]
	if options.is_empty():
		push_error("Ses dosyası yok: %s" % cue)
		return null
	var index := 0
	if options.size() > 1:
		index = randi() % (options.size() - 1)
		if index >= _last.get(cue, options.size()):
			index += 1
	_last[cue] = index
	return options[index]

func random_pitch(cue: StringName) -> float:
	var spread: float = CUES[cue][1]
	return randf_range(1.0 - spread, 1.0 + spread)

static func _load(path: String, looped: bool) -> AudioStream:
	var stream := load(path) as AudioStreamOggVorbis
	stream.loop = looped
	return stream
