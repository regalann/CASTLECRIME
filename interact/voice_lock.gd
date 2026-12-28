class_name VoiceLock
extends RefCounted
## Yakınında kalın veya ince sesle konuşulmasını bekler. Ses tanıma yoktur: konuşanın boyuna bakar.
## Mırıldanma da konuşma sayılır. Yalnızca host kullanır.

enum Heard { NOTHING, RIGHT, WRONG }

const MEMORY := 0.6   # sn, konuşma haberleri arasındaki boşluk

var wants: StringName   # deep veya thin
var progress := 0.0     # sn
var _right_ago := INF
var _wrong_ago := INF

func _init(p_wants: StringName) -> void:
	wants = p_wants

static func fits(height: float, p_wants: StringName) -> bool:
	return height >= CastleTuning.DEEP_VOICE - 0.001 if p_wants == &"deep" else height <= CastleTuning.THIN_VOICE + 0.001

func needed_height() -> float:
	return CastleTuning.DEEP_VOICE if wants == &"deep" else CastleTuning.THIN_VOICE

func hear(distance: float, loudness: float, height: float) -> void:
	if distance > CastleTuning.VOICE_LOCK_RANGE or loudness < CastleTuning.VOICE_LOCK_LOUDNESS:
		return
	if fits(height, wants):
		_right_ago = 0.0
	else:
		_wrong_ago = 0.0

func heard() -> Heard:
	if _right_ago < MEMORY:
		return Heard.RIGHT
	return Heard.WRONG if _wrong_ago < MEMORY else Heard.NOTHING

## Süre dolunca true.
func tick(delta: float) -> bool:
	_right_ago += delta
	_wrong_ago += delta
	progress = progress + delta if heard() == Heard.RIGHT else maxf(progress - delta, 0.0)
	return progress >= CastleTuning.VOICE_LOCK_TIME
