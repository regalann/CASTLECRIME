class_name VoiceEcho
extends Node3D
## Papağan: bir oyuncunun son sözünü biraz sonra kendi sesiyle, bağırarak tekrarlar.
##
## Papağan sahnesine çocuk olarak konur; her makinede aynı yolda durmalıdır.
## Host `hear(peer_id, gecikme)` çağırır, gerisini bu düğüm yapar. Söz yalnızca bellekte tutulur.
## Gürültüyü (noise_made) papağanın kendisi yayar; bu düğüm yalnızca sesi çalar.

## Tekrar başladı. Oyuncu mikrofonsuzsa (mırıldandıysa) `seconds` 0 olur, papağan kendi sesiyle öter.
signal repeat_started(peer_id: int, seconds: float)
signal repeat_finished

enum State { IDLE, LISTENING, WAITING, TALKING }

const MAX_SECONDS := 3.0
const PREROLL_MSEC := 700       # duyma haberi gecikir; sözün başı kaçmasın
const END_OF_SPEECH_MSEC := 400
const PITCH := 1.3              # papağan sesi; kalın konuşanın tekrarı yine daha kalın kalır
const TARGET_DB := -14.0        # fısıltı da bağırarak tekrarlanır
const MAX_GAIN_DB := 30.0
const HEAD_START := 3           # alıcının tamponunu dolduran ilk bloklar

## Boş bırakılırsa aynı ağdaki VoiceChat kendiliğinden bulunur.
@export var chat: VoiceChat

var state := State.IDLE
var speaker: VoiceSpeaker

var _peer_id := 0
var _heard_at := 0
var _speak_at := 0
var _packets: Array[PackedByteArray] = []
var _blocks: Array[PackedFloat32Array] = []
var _shifter: VoicePitchShifter
var _codec := VoiceCodec.new()
var _power := 0.0
var _loud_blocks := 0
var _next := 0
var _sequence := 0
var _talk_started := 0
var _memory: VoiceMemory

func _ready() -> void:
	speaker = VoiceSpeaker.new()
	speaker.body = self
	speaker.height = 0.0
	add_child(speaker)
	_find_chat()

func _exit_tree() -> void:
	if _memory:
		_memory.listeners -= 1
		_memory = null

## Host'ta çağrılır: bu oyuncuyu dinle, `delay` saniye sonra tekrarla.
## Meşgulse veya host değilse false döner.
func hear(peer_id: int, delay: float) -> bool:
	if state != State.IDLE or not _find_chat() or not chat.is_host():
		return false
	state = State.LISTENING
	_peer_id = peer_id
	_heard_at = Time.get_ticks_msec()
	_speak_at = _heard_at + int(delay * 1000.0)
	return true

## Kafese örtü atıldı, bisküvi verildi: sözü unut, konuşuyorsa sus.
func cancel() -> void:
	if state == State.TALKING:
		_send(VoicePacket.FLAG_END, PackedByteArray())
	if state != State.IDLE:
		_finish()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	match state:
		State.LISTENING:
			var last := maxi(_memory.last_time(_peer_id), _heard_at)
			if now - last > END_OF_SPEECH_MSEC or now - _heard_at > MAX_SECONDS * 1000.0 or now >= _speak_at:
				_remember()
		State.WAITING:
			_prepare_block()
			if now >= _speak_at:
				_start_talking(now)
		State.TALKING:
			_talk(now)

func _remember() -> void:
	_packets = _memory.since(_peer_id, _heard_at - PREROLL_MSEC)
	_packets = _packets.slice(0, int(MAX_SECONDS * VoiceCodec.SAMPLE_RATE / VoiceCodec.BLOCK))
	_shifter = VoicePitchShifter.new()
	_shifter.start_at(PITCH)   # yoksa tekrarın ilk 0,2 saniyesi konuşanın perdesinden yukarı kayar
	_blocks.clear()
	_power = 0.0
	_loud_blocks = 0
	state = State.WAITING

## Her karede tek blok hazırlanır; oyun takılmaz.
func _prepare_block() -> void:
	if _blocks.size() == _packets.size():
		return
	var block := _shifter.process(VoiceCodec.decode(_packets[_blocks.size()], VoicePacket.HEADER_SIZE), PITCH)
	var sum := 0.0
	for s in block:
		sum += s * s
	var power := sum / maxi(block.size(), 1)
	if power > db_to_linear(VoiceRules.DB_WHISPER - 6.0) ** 2:
		_power += power
		_loud_blocks += 1
	_blocks.append(block)

func _start_talking(now: int) -> void:
	while _blocks.size() < _packets.size():
		_prepare_block()
	state = State.TALKING
	_next = 0
	_talk_started = now
	_codec.reset()
	repeat_started.emit(_peer_id, float(_blocks.size()) * VoiceCodec.BLOCK / VoiceCodec.SAMPLE_RATE)

func _talk(now: int) -> void:
	var block_msec := 1000.0 * VoiceCodec.BLOCK / VoiceCodec.SAMPLE_RATE
	var due := mini(int((now - _talk_started) / block_msec) + HEAD_START, _blocks.size())
	var gain := 0.0
	if _loud_blocks > 0:
		gain = db_to_linear(minf(TARGET_DB - linear_to_db(sqrt(_power / _loud_blocks)), MAX_GAIN_DB))
	while _next < due:
		var block := _blocks[_next]
		for i in block.size():
			block[i] = tanh(block[i] * gain)   # tepeler kırpılmadan yumuşar
		_send(VoicePacket.FLAG_START if _next == 0 else 0, _codec.encode(block))
		_next += 1
	if (now - _talk_started) >= _blocks.size() * block_msec:
		if not _blocks.is_empty():
			_send(VoicePacket.FLAG_END, PackedByteArray())
		_finish()

func _finish() -> void:
	state = State.IDLE
	_packets.clear()
	_blocks.clear()
	repeat_finished.emit()

func _send(flags: int, audio: PackedByteArray) -> void:
	var loudness := 0.0 if flags & VoicePacket.FLAG_END else Tuning.VOICE_SHOUT
	var packet := VoicePacket.encode(flags, _sequence, loudness, loudness, audio)
	_sequence = (_sequence + 1) & 0xFFFF
	speaker.receive(packet)
	if is_instance_valid(chat) and chat.is_connected_to_peers():
		_receive.rpc(packet)

@rpc("authority", "call_remote", "unreliable_ordered", VoiceChat.CHANNEL)
func _receive(packet: PackedByteArray) -> void:
	speaker.receive(packet)

func _find_chat() -> bool:
	if _memory:
		return true
	if chat == null:
		for node in get_tree().get_nodes_in_group(VoiceChat.GROUP):
			if node.multiplayer == multiplayer:
				chat = node
	if chat == null:
		return false
	_memory = chat.memory
	_memory.listeners += 1
	return true
