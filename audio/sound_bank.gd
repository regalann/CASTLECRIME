class_name SoundBank
extends RefCounted
## Seslerin adları ve ayarları. Ad, `sfx/` altındaki dosya yoludur: "cat/meow".
## Bir sesin çeşitleri `meow_1.ogg`, `meow_2.ogg`... diye durur; aynı çeşit art arda çalmaz.
## Yeni ses eklemek: dosyayı `_build/build_sfx.py` ile üret, adını buraya yaz.

const ROOT := "res://audio/sfx/%s.ogg"

## Ad -> [duyulduğu uzaklık (m), perdenin rastgele oynadığı oran].
const CUES: Dictionary[StringName, Array] = {
	&"step/stone": [18.0, 0.06], &"step/wood": [18.0, 0.06], &"step/carpet": [14.0, 0.06], &"step/grass": [16.0, 0.06],
	&"step/stone_run": [30.0, 0.05], &"step/wood_run": [30.0, 0.05], &"step/carpet_run": [24.0, 0.05], &"step/grass_run": [26.0, 0.05], &"step/gold_run": [34.0, 0.05],
	&"step/stone_sneak": [8.0, 0.06], &"step/wood_sneak": [8.0, 0.06], &"step/carpet_sneak": [8.0, 0.06], &"step/grass_sneak": [8.0, 0.06], &"step/gold_sneak": [10.0, 0.06],
	&"step/heavy": [30.0, 0.05], &"step/quake": [45.0, 0.04], &"step/creak": [30.0, 0.08], &"step/owner": [26.0, 0.04], &"step/cat": [12.0, 0.08],
	&"cat/stir": [18.0, 0.04], &"cat/wake": [35.0, 0.03], &"cat/meow": [30.0, 0.05], &"cat/scared": [30.0, 0.04],
	&"owner/wake": [60.0, 0.0], &"owner/bonk": [40.0, 0.03], &"owner/mutter": [28.0, 0.03], &"owner/spot": [40.0, 0.02],
	&"owner/give_up": [35.0, 0.02], &"owner/bed": [30.0, 0.0], &"owner/laugh": [40.0, 0.0], &"owner/cough": [25.0, 0.03],
	&"item/hit_metal": [28.0, 0.08], &"item/hit_metal_big": [40.0, 0.05], &"item/hit_glass": [24.0, 0.08],
	&"item/hit_wood": [22.0, 0.08], &"item/hit_stone": [24.0, 0.08], &"item/hit_soft": [14.0, 0.08],
	&"item/hit_coins": [22.0, 0.05], &"item/break": [45.0, 0.05],
	&"item/pick_metal": [12.0, 0.05], &"item/pick_glass": [12.0, 0.05], &"item/pick_wood": [12.0, 0.05],
	&"item/pick_soft": [10.0, 0.05], &"item/pick_coins": [14.0, 0.05],
	&"item/secure": [30.0, 0.0], &"item/pour_milk": [14.0, 0.03],
	&"item/pour_corn": [16.0, 0.05], &"item/pour_biscuit": [14.0, 0.05], &"item/pour_fish": [16.0, 0.05],
	&"height/stop": [18.0, 0.03], &"height/limit": [18.0, 0.0],
	&"hide/wardrobe": [16.0, 0.04], &"hide/chest": [16.0, 0.04], &"hide/bed": [12.0, 0.05], &"hide/curtain": [12.0, 0.05],
	&"hide/breath": [9.0, 0.03], &"hide/hold": [9.0, 0.03], &"hide/gasp": [24.0, 0.03], &"hide/creak": [16.0, 0.05],
	&"door/open": [22.0, 0.06], &"door/close": [24.0, 0.06],
	&"jail/caught": [40.0, 0.0], &"jail/close": [40.0, 0.03], &"jail/open": [35.0, 0.03], &"jail/keys": [16.0, 0.05],
	&"obstacle/lever": [26.0, 0.04], &"obstacle/unlock": [26.0, 0.0],
	&"geese/honk": [45.0, 0.06], &"geese/hiss": [16.0, 0.05], &"geese/flap": [18.0, 0.05], &"step/goose": [12.0, 0.08],
	&"clock/whirr": [120.0, 0.0], &"clock/gong": [200.0, 0.0],
	&"cuckoo/whirr": [20.0, 0.0], &"cuckoo/call": [55.0, 0.0], &"cuckoo/shut": [22.0, 0.0],
	&"portrait/look": [14.0, 0.05], &"portrait/scream": [50.0, 0.03],
	&"ghost/boo": [35.0, 0.04], &"ghost/flee": [30.0, 0.03],
	&"glass/crack": [25.0, 0.04], &"voice_door/ask": [20.0, 0.0], &"voice_door/open": [30.0, 0.0], &"voice_door/refuse": [22.0, 0.0],
	&"tide/warn": [90.0, 0.0], &"tide/rise": [60.0, 0.0], &"tide/fall": [60.0, 0.0], &"step/swim": [22.0, 0.05],
	&"parrot/squawk": [45.0, 0.05], &"parrot/content": [18.0, 0.04],
	&"wind/warn": [60.0, 0.0], &"penguins/chatter": [30.0, 0.07], &"penguins/confused": [28.0, 0.03], &"step/penguin": [16.0, 0.08],
	&"soldiers/stop": [50.0, 0.0], &"soldiers/horn": [60.0, 0.0], &"soldiers/unwind": [22.0, 0.04], &"step/soldier": [18.0, 0.05],
	&"height_gate/measure": [16.0, 0.0], &"height_gate/right": [25.0, 0.0], &"height_gate/wrong": [22.0, 0.0],
	&"fog/cough": [26.0, 0.05], &"fog/vent": [30.0, 0.0],
	&"mimic/giggle": [9.0, 0.06], &"mimic/bite": [45.0, 0.0], &"mimic/release": [25.0, 0.0],
	&"dragon/stir": [45.0, 0.0], &"dragon/roar": [120.0, 0.0], &"dragon/soothed": [40.0, 0.0], &"step/gold": [24.0, 0.06],
	&"time/tick": [0.0, 0.0], &"time/bell": [0.0, 0.0],
	&"ambience/owl": [60.0, 0.05], &"ambience/house": [30.0, 0.08], &"ambience/drip": [16.0, 0.08],
	&"weather/thunder": [0.0, 0.05], &"night/power_off": [0.0, 0.0], &"night/power_on": [0.0, 0.0],
	&"emote/na": [24.0, 0.0], &"emote/crank": [16.0, 0.0], &"emote/ting": [24.0, 0.0], &"emote/smack": [24.0, 0.04], &"emote/clap": [28.0, 0.03],
	&"emote/cluck": [24.0, 0.04], &"emote/bagawk": [28.0, 0.03], &"emote/flap": [14.0, 0.05],
	&"emote/bounce": [20.0, 0.03], &"emote/kick": [24.0, 0.0], &"emote/bass": [24.0, 0.0],
	&"emote/whistle_down": [26.0, 0.02], &"emote/whistle_up": [26.0, 0.0],
	&"finale/drive": [0.0, 0.0], &"finale/crash": [0.0, 0.04], &"finale/crowd": [0.0, 0.0], &"finale/firework": [0.0, 0.08], &"finale/pillow": [0.0, 0.04],
	&"finale/arrive": [0.0, 0.0], &"finale/shush": [0.0, 0.03], &"finale/peek": [0.0, 0.0], &"finale/snore": [0.0, 0.03],
	&"ui/hover": [0.0, 0.03], &"ui/click": [0.0, 0.02], &"ui/confirm": [0.0, 0.0], &"ui/back": [0.0, 0.0], &"ui/toast": [0.0, 0.0],
}
## Kesintisiz dönen sesler ve duyuldukları uzaklık (m); 0 yönsüzdür.
const LOOPS: Dictionary[StringName, float] = {
	&"cat/sleep": 11.0, &"cat/drink": 12.0, &"owner/snore": 26.0,
	&"height/grow": 20.0, &"height/shrink": 20.0, &"voice/hum": 24.0, &"hide/heartbeat": 0.0,
	&"ambience/night": 0.0, &"ambience/crickets": 0.0,
	&"geese/murmur": 16.0, &"ghost/moan": 18.0, &"glass/ring": 20.0, &"fog/hiss": 12.0,
	&"tide/water": 28.0, &"wind/gust": 45.0, &"soldiers/music": 60.0, &"dragon/snore": 70.0, &"dragon/breathe": 30.0,
	&"ambience/gears": 0.0, &"ambience/cauldron": 0.0,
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
