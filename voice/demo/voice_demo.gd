extends Node3D
## Tek başına deneme: kulaklık tak, konuş, boyu ve uzaklığı değiştirip kendini dinle.

const ME := 1

@onready var _chat: VoiceChat = $Voice
@onready var _body: Node3D = $Body
@onready var _wall: StaticBody3D = $Wall
@onready var _height: HSlider = %Height
@onready var _distance: HSlider = %Distance
@onready var _wall_toggle: CheckButton = %WallToggle
@onready var _ptt_toggle: CheckButton = %PushToTalk
@onready var _meter: ProgressBar = %Meter
@onready var _info: Label = %Info

func _ready() -> void:
	_height.min_value = Tuning.HEIGHT_MIN
	_height.max_value = Tuning.HEIGHT_MAX
	_height.value = Tuning.HEIGHT_BASE
	_distance.max_value = VoiceRules.MAX_RANGE
	_meter.max_value = Tuning.VOICE_SHOUT
	_chat.register_player(ME, _body)
	_height.value_changed.connect(func(value: float) -> void: EventBus.height_changed.emit(ME, value))
	_ptt_toggle.toggled.connect(func(on: bool) -> void:
		_chat.mode = VoiceChat.Mode.PUSH_TO_TALK if on else VoiceChat.Mode.OPEN)

func _process(_delta: float) -> void:
	_chat.push_to_talk(Input.is_physical_key_pressed(KEY_V))
	_body.position.z = -_distance.value
	_wall.position.z = -_distance.value * 0.5
	_wall.process_mode = Node.PROCESS_MODE_INHERIT if _wall_toggle.button_pressed else Node.PROCESS_MODE_DISABLED
	_wall.visible = _wall_toggle.button_pressed
	var loudness := _chat.sender.loudness
	_meter.value = loudness
	var lines: Array[String] = [
		_voice_line(_height.value),
		"Uzaklık %.1f m" % _distance.value,
		"Mikrofon %.0f dB, şiddet %.1f" % [_chat.sender.level_db, loudness],
		"Bu sesle en çok %.0f m öteden duyulursun" % VoiceRules.audible_range(loudness) if loudness > 0.0 else "Şu an konuşmuyorsun",
	]
	if _chat.mic_error:
		lines.append("Mikrofon açılamadı: " + _chat.mic_error)
	_info.text = "\n".join(lines)

## Cüce ve dev boylarında perde ile formant ayrılır; ikisi de gösterilir.
func _voice_line(height: float) -> String:
	var pitch := HeightRules.voice_pitch(height)
	var formant := VoiceRules.formant_ratio(pitch)
	if is_equal_approx(formant, pitch):
		return "Boy %.2f m, perde %.2f kat" % [height, pitch]
	return "Boy %.2f m, perde %.2f kat, formant %.2f kat (%s sesi)" % [
			height, pitch, formant, "dev" if pitch < 1.0 else "cüce"]
