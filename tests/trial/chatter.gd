class_name Chatter
extends Node
## Mikrofon yerine konuşur: cümle kurar, ara verir, bazen fısıldar, bazen bağırır. Susarken de gerçek mikrofon gibi
## sessizlik gönderir.

const LOOP := 2.0                  # sn, dönen ses parçası
const SYLLABLES := 4.0             # /sn
const WHISPER := -14.0             # dB, normal konuşmaya göre
const SHOUT := 14.0

var _chat: VoiceChat
var _clip: PackedVector2Array
var _silence: PackedVector2Array
var _rate := AudioServer.get_input_mix_rate()
var _at := 0                       # döngüde sıradaki örnek
var _last := Time.get_ticks_usec()
var _on := false
var _speaking := false
var _left := 0.0                   # sn, cümlenin ya da aranın kalanı

static func open(chat: VoiceChat, hz: float) -> Chatter:
	var chatter := Chatter.new()
	chatter._chat = chat
	chatter._clip = chatter._speech(hz)
	chatter._silence.resize(chatter._clip.size())
	chat.add_child(chatter)
	return chatter

func start() -> void:
	_on = true

func stop() -> void:
	_on = false
	_speaking = false

func shout(seconds: float) -> void:
	_speaking = true
	_left = seconds
	_chat.sender.gain_db = SHOUT

## Ayarlardan mikrofonunu kapatır, bir saniye sonra açar.
func switch_mic() -> void:
	for choice: UiSettings.Mic in [UiSettings.Mic.OFF, UiSettings.Mic.OPEN]:
		UiSettings.mic = choice
		UiSettings.apply_voice(_chat, true)
		if choice == UiSettings.Mic.OFF:
			await get_tree().create_timer(1.0).timeout

## Hece hece kabaran, harmonikli ses; düzeyi normal konuşma.
func _speech(hz: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(int(LOOP * _rate))
	var loud := db_to_linear(VoiceRules.DB_NORMAL)
	for i in out.size():
		var t := i / _rate
		var turn := TAU * roundf(hz * LOOP) / LOOP * t
		var s := (sin(turn) + 0.6 * sin(2.0 * turn + 0.4) + 0.25 * sin(3.0 * turn + 1.0)) * loud * (1.0 - cos(TAU * SYLLABLES * t))
		out[i] = Vector2(s, s)
	return out

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var due := mini(int((now - _last) * _rate / 1000000.0), _clip.size())
	_last = now
	if not _chat.mic_enabled:
		return
	_left -= delta
	if _left <= 0.0 and (_on or _speaking):
		_speaking = not _speaking
		_left = randf_range(0.6, 3.5) if _speaking else randf_range(0.4, 3.0)
		_chat.sender.gain_db = [WHISPER, 0.0, 0.0, 0.0, 0.0, SHOUT].pick_random()
	var source := _clip if _speaking else _silence
	var frames := source.slice(_at, _at + due)
	if frames.size() < due:
		frames.append_array(source.slice(0, due - frames.size()))
	_at = (_at + due) % source.size()
	_chat.feed(frames)
