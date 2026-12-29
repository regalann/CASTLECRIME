class_name VoiceChat
extends Node
## Oyun içi sesli sohbetin tek giriş noktası. Her makinede sahnede aynı yolda durmalıdır.
##
## Oyuncu doğunca `register_player`, ayrılınca `unregister_player` çağrılır.
## Boyu EventBus.height_changed'den öğrenir; host, konuşmayı noise_made (VOICE) olarak yayar.
## Konuşan yalnızca host'a yollar; kimin duyacağına host karar verir ve onlara dağıtır.

enum Mode { OPEN, PUSH_TO_TALK }

const GROUP := &"voice_chat"
const CHANNEL := 3                  # ses, oyun paketlerini bekletmesin
const NOISE_INTERVAL := 0.25        # sn
const RANGE_MARGIN := 2.0           # m; menzilin bu kadar dışına da yollanır, koşan arkadaş host'ta biraz geriden görünür
const MAX_PACKETS_PER_SECOND := 80  # 50 normal; fazlasını gönderen bozuktur
const LABEL_SIZE := 4               # host'un dağıttığı paketin başındaki kimlik
const ECHO_SECONDS := 0.5           # arkadaşın sesi hoparlörden mikrofona bu kadar sonra da sızabilir

@export var mode := Mode.OPEN
@export var mic_enabled := true: set = set_mic_enabled
## Kendi sesini duyma; yalnızca deneme sahnesi içindir.
@export var hear_self := false

var sender: VoiceSender
var mic := VoiceMic.new()
var mic_error: String:
	get:
		return "" if mic.error == OK else error_string(mic.error)
var memory := VoiceMemory.new()     # yalnızca host'ta dolar

var _bodies: Dictionary[int, Node3D] = {}
var _heights: Dictionary[int, float] = {}
var _speakers: Dictionary[int, VoiceSpeaker] = {}
var _talking: Dictionary[int, bool] = {}
var _last_packet: Dictionary[int, int] = {}   # ms
var _heard: Dictionary[int, float] = {}     # host: son aralıktaki en yüksek şiddet
var _budget: Dictionary[int, float] = {}
var _echoes: Dictionary[int, VoiceEcho] = {}   # her makinede aynı kimlikle
var _noise_timer := 0.0
var _level := VoiceLevel.new()
var _leak := VoiceLeak.new()
var _echo := 0.0                    # sn

func _enter_tree() -> void:
	add_to_group(GROUP)

func _ready() -> void:
	EventBus.height_changed.connect(_on_height_changed)
	mic.interrupted.connect(_on_mic_interrupted)
	set_mic_enabled(mic_enabled)

func _exit_tree() -> void:
	mic.close()

func register_player(peer_id: int, body: Node3D) -> void:
	unregister_player(peer_id)
	_bodies[peer_id] = body
	if peer_id != _my_id() or hear_self:
		var speaker := VoiceSpeaker.new()
		speaker.peer_id = peer_id
		speaker.body = body
		speaker.height = _heights.get(peer_id, Tuning.HEIGHT_BASE)
		_speakers[peer_id] = speaker
		add_child(speaker)

func unregister_player(peer_id: int) -> void:
	_bodies.erase(peer_id)
	_heard.erase(peer_id)
	_budget.erase(peer_id)
	_last_packet.erase(peer_id)
	memory.forget(peer_id)
	_set_talking(peer_id, false)
	_talking.erase(peer_id)
	if _speakers.has(peer_id):
		_speakers[peer_id].queue_free()
		_speakers.erase(peer_id)

func get_speaker(peer_id: int) -> VoiceSpeaker:
	return _speakers.get(peer_id)

func is_talking(peer_id: int) -> bool:
	return _talking.get(peer_id, false)

## Bas-konuş tuşu; yalnızca Mode.PUSH_TO_TALK iken etkilidir.
func push_to_talk(pressed: bool) -> void:
	if sender:
		sender.force_open = pressed and mode == Mode.PUSH_TO_TALK

## Oyuncu birkaç saniye normal konuşur, mikrofon seviyesi ona göre ayarlanır.
## Konuşma duyulmazsa false döner ve eski seviye kalır. Sonuç `sender.gain_db` içindedir.
func calibrate_mic(seconds := 4.0) -> bool:
	var target := sender
	if target == null or target.log_levels:
		return false
	target.level_log.clear()
	target.log_levels = true
	await get_tree().create_timer(seconds).timeout
	target.log_levels = false
	var gain := VoiceRules.gain_from_levels(target.level_log)
	if is_nan(gain):
		return false
	target.gain_db = gain
	return true

func set_mic_enabled(value: bool) -> void:
	mic_enabled = value
	if not is_inside_tree():
		return
	if value:
		mic.open()
		var gain := sender.gain_db if sender else 0.0
		sender = VoiceSender.new(mic.rate)
		sender.gain_db = gain
		sender.level = _level
		_level.relearn()
		# Kendini dinleyenin çaldığı ses kendi sesidir; onu sızıntı saymak sözünü keserdi.
		sender.leak = null if hear_self else _leak
		_leak.reset()
		sender.height = _heights.get(_my_id(), Tuning.HEIGHT_BASE)
	else:
		if sender:
			_send(sender.stop())
			_set_talking(_my_id(), false)
		mic.close()

func _process(delta: float) -> void:
	for peer_id in _budget:
		_budget[peer_id] = minf(_budget[peer_id] + MAX_PACKETS_PER_SECOND * delta, MAX_PACKETS_PER_SECOND)
	_echo -= delta
	for peer_id in _speakers:
		if peer_id != _my_id() and _speakers[peer_id].is_heard():
			_echo = ECHO_SECONDS
	if mic_enabled and sender:
		_leak.play(maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0)))
		var frames := mic.read(delta)
		if frames:
			feed(frames)
	_end_silent(Time.get_ticks_msec())
	_noise_timer += delta
	if _noise_timer >= NOISE_INTERVAL:
		_noise_timer = 0.0
		memory.forget_old(Time.get_ticks_msec())
		_publish_noise()

## Mikrofon karelerini işler ve gönderir. Testler mikrofon yerine bunu çağırır.
func feed(frames: PackedVector2Array) -> void:
	sender.alone = _echo <= 0.0
	sender.allow_auto = mode == Mode.OPEN
	if mode == Mode.OPEN:
		sender.force_open = false
	_send(sender.push(frames))
	_set_talking(_my_id(), sender.talking)

func _send(packets: Array[PackedByteArray]) -> void:
	var me := _my_id()
	for packet in packets:
		_hear(me, packet)
		if not _connected():
			continue
		if is_host():
			_pass_on(me, packet)
		else:
			_receive.rpc_id(1, packet)

## Host'ta: paketi, başına konuşanın kimliğini ekleyip menzildekilere yollar.
func _pass_on(from: int, packet: PackedByteArray) -> void:
	var reach := VoiceRules.audible_range(VoicePacket.decode(packet).reach) + RANGE_MARGIN
	var labelled := PackedByteArray()
	labelled.resize(LABEL_SIZE)
	labelled.encode_s32(0, from)
	labelled.append_array(packet)
	for peer_id in multiplayer.get_peers():
		if peer_id != from and _distance(from, peer_id) <= reach:
			_receive_from_host.rpc_id(peer_id, labelled)

## Gövdesi henüz doğmayan herkesi duyar, herkesçe duyulur.
func _distance(from: int, to: int) -> float:
	if not (is_instance_valid(_bodies.get(from)) and is_instance_valid(_bodies.get(to))):
		return 0.0
	return _bodies[from].global_position.distance_to(_bodies[to].global_position)

## Yalnızca host'a gelir.
@rpc("any_peer", "call_remote", "unreliable_ordered", CHANNEL)
func _receive(packet: PackedByteArray) -> void:
	var from := multiplayer.get_remote_sender_id()
	var budget: float = _budget.get(from, MAX_PACKETS_PER_SECOND)
	if budget < 1.0 or not is_host():
		return
	_budget[from] = budget - 1.0
	if _hear(from, packet):
		_pass_on(from, packet)

@rpc("authority", "call_remote", "unreliable_ordered", CHANNEL)
func _receive_from_host(labelled: PackedByteArray) -> void:
	if labelled.size() > LABEL_SIZE:
		_hear(labelled.decode_s32(0), labelled.slice(LABEL_SIZE))

func add_echo(echo: VoiceEcho) -> void:
	_echoes[String(get_path_to(echo)).hash()] = echo

func remove_echo(echo: VoiceEcho) -> void:
	var id: Variant = _echoes.find_key(echo)
	if id != null:
		_echoes.erase(id)

## Host'ta: papağanın sesini öteki makinelerdeki eşine yollar. Papağan kendisi yollasaydı,
## şatoyu henüz kurmamış olanın makinesinde o düğüm bulunmaz ve her paket hata yazardı.
func send_echo(echo: VoiceEcho, packet: PackedByteArray) -> void:
	var id: Variant = _echoes.find_key(echo)
	if id != null and is_connected_to_peers():
		_receive_echo.rpc(id, packet)

@rpc("authority", "call_remote", "unreliable_ordered", CHANNEL)
func _receive_echo(id: int, packet: PackedByteArray) -> void:
	if _echoes.has(id):
		_echoes[id].speaker.receive(packet)

## Paket bozuksa false döner.
func _hear(from: int, packet: PackedByteArray) -> bool:
	var info := VoicePacket.decode(packet)
	if info.is_empty():
		return false
	if is_host():
		memory.add(from, Time.get_ticks_msec(), packet)
	_last_packet[from] = Time.get_ticks_msec()
	_heard[from] = maxf(_heard.get(from, 0.0), info.loudness)
	if from != _my_id():
		_set_talking(from, info.flags & VoicePacket.FLAG_END == 0)
	if _speakers.has(from):
		_speakers[from].receive(packet)
	return true

## Paketi kesilen kişi susmuş sayılır; yoksa "konuşuyor" işareti sonraki cümlesi bitene kadar kalırdı.
func _end_silent(now: int) -> void:
	for peer_id: int in _talking.keys():
		if _talking[peer_id] and now - _last_packet.get(peer_id, 0) > VoicePacket.SILENCE_MSEC:
			_set_talking(peer_id, false)

## Gürültüye host karar verir. Şiddet bir saniyelik konuşma değeridir, süreye bölünmez.
func _publish_noise() -> void:
	if is_host():
		for peer_id in _heard:
			if _heard[peer_id] > 0.0 and is_instance_valid(_bodies.get(peer_id)):
				EventBus.noise_made.emit(_bodies[peer_id].global_position, _heard[peer_id],
						EventBus.NoiseKind.VOICE, peer_id)
	_heard.clear()

func _on_mic_interrupted() -> void:
	sender.set_input_rate(mic.rate)
	_level.relearn()
	_leak.reset()

func _on_height_changed(peer_id: int, height: float) -> void:
	_heights[peer_id] = height
	if peer_id == _my_id() and sender:
		sender.height = height
	if _speakers.has(peer_id):
		_speakers[peer_id].height = height

func _set_talking(peer_id: int, value: bool) -> void:
	if _talking.get(peer_id, false) != value:
		_talking[peer_id] = value
		EventBus.talking_changed.emit(peer_id, value)

func is_connected_to_peers() -> bool:
	return _connected() and not multiplayer.get_peers().is_empty()

func _connected() -> bool:
	return multiplayer.has_multiplayer_peer() \
			and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

## Tek başına oynayan da host'tur. Kapanmış bağlantıya kimlik sormak motor hatası verir.
func is_host() -> bool:
	if not multiplayer.has_multiplayer_peer():
		return true
	match multiplayer.multiplayer_peer.get_connection_status():
		MultiplayerPeer.CONNECTION_CONNECTED:
			return multiplayer.is_server()
		MultiplayerPeer.CONNECTION_CONNECTING:
			return false
	return true

func _my_id() -> int:
	return multiplayer.get_unique_id() if _connected() else 1
