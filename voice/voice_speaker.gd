class_name VoiceSpeaker
extends Node3D
## Bir arkadaşın sesi: paketleri açar, oyuncunun başından 3B olarak çalar.
## Uzaklık ve duvarlar sesi hem kısar hem boğar.

const BUFFER_SECONDS := 0.5
const REFILL_BLOCKS := 2            # ses kesilirse yeniden başlamadan önce biriken pay
const MAX_QUEUE_BLOCKS := 9         # bundan çok biriktiyse gecikme büyümesin diye blok atılır
const MAX_CONCEAL := 4              # kayıp paketlerin yerine en çok bu kadar blok uydurulur
const WALL_CHECK_SECONDS := 0.1
const RANGE_FALL := 1.0             # /sn; menzil hemen açılır, hece aralarında kapanmaz
const SETTLE := 12.0                # /sn; ses düzeyi ve boğukluk yumuşak değişir

var peer_id := 0
var height := Tuning.HEIGHT_BASE
var body: Node3D                    # sesi taşıyan oyuncu gövdesi
var user_volume_db := 0.0           # ayarlardaki kişi sesi
var muted := false
@export_flags_3d_physics var wall_mask := 1

var talking := false
var loudness := 0.0
var walls := 0
var lost_blocks := 0
var dropped_blocks := 0

var _player: AudioStreamPlayer3D
var _playback: AudioStreamGeneratorPlayback
var _capacity := 0
var _filter: AudioEffectLowPassFilter
var _bus: StringName
var _expected := 0
var _last_packet := 0               # ms
var _last_block := PackedFloat32Array()
var _range := VoiceRules.audible_range(Tuning.VOICE_NORMAL)
var _db := VoiceRules.SILENT_DB
var _cutoff := VoiceRules.CLEAR_CUTOFF
var _wall_timer := 0.0

func _ready() -> void:
	_bus = StringName("Voice_%d" % peer_id)
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, _bus)
	_bus = AudioServer.get_bus_name(index)
	# "Voice" yolunu ses masası tanımlar; yoksa doğrudan ana yola gider.
	AudioServer.set_bus_send(index, &"Voice" if AudioServer.get_bus_index(&"Voice") >= 0 else &"Master")
	_filter = AudioEffectLowPassFilter.new()
	_filter.resonance = 0.5
	AudioServer.add_bus_effect(index, _filter)
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = VoiceCodec.SAMPLE_RATE
	stream.buffer_length = BUFFER_SECONDS
	_player = AudioStreamPlayer3D.new()
	_player.stream = stream
	_player.bus = _bus
	# Uzaklık hesabı VoiceRules'ta; motor yalnızca yönü verir.
	_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_player.max_distance = 0.0
	_player.volume_db = VoiceRules.SILENT_DB
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()
	_capacity = _playback.get_frames_available()

func _exit_tree() -> void:
	var index := AudioServer.get_bus_index(_bus)
	if index >= 0:
		AudioServer.remove_bus(index)

## Paketi kuyruğa koyar. Bozuk ve geç kalan paketler sessizce atılır.
func receive(packet: PackedByteArray) -> void:
	var info := VoicePacket.decode(packet)
	if info.is_empty():
		return
	# Yeni konuşma her sıra numarasından başlayabilir: mikrofonunu kapatıp açanın sayacı sıfırlanır.
	var first: bool = info.flags & VoicePacket.FLAG_START != 0
	var starting := first or not talking
	var gap := 0 if starting else VoicePacket.sequence_gap(_expected, info.sequence)
	if gap < 0:
		return
	_expected = (info.sequence + 1) & 0xFFFF
	loudness = info.loudness
	if info.flags & VoicePacket.FLAG_END:
		talking = false
		return
	talking = true
	_last_packet = Time.get_ticks_msec()
	var block := VoiceCodec.decode(packet, VoicePacket.HEADER_SIZE)
	if block.size() != VoiceCodec.BLOCK:
		return
	if starting:
		_range = VoiceRules.MIN_RANGE
	else:
		lost_blocks += gap
		for i in mini(gap, MAX_CONCEAL):
			for s in _last_block.size():
				_last_block[s] *= 0.5
			_queue(_last_block)
	# Baştan başlayan konuşmanın ilk blokları art arda gelir ve tamponu doldurur; ortadan sürende pay gerekir.
	if not first and _queued_frames() == 0:
		var silence := PackedFloat32Array()
		silence.resize(VoiceCodec.BLOCK)
		for i in REFILL_BLOCKS:
			_queue(silence)
	_last_block = block
	_range = maxf(_range, VoiceRules.audible_range(maxf(loudness, _block_loudness(block))))
	_queue(block)

func _block_loudness(block: PackedFloat32Array) -> float:
	var sum := 0.0
	for s in block:
		sum += s * s
	return VoiceRules.loudness_from_db(linear_to_db(sqrt(sum / block.size() + 1e-12)))

func _queued_frames() -> int:
	return _capacity - _playback.get_frames_available()

func _queue(block: PackedFloat32Array) -> void:
	if _queued_frames() > MAX_QUEUE_BLOCKS * VoiceCodec.BLOCK:
		dropped_blocks += 1
		return
	var frames := PackedVector2Array()
	frames.resize(block.size())
	for i in block.size():
		frames[i] = Vector2(block[i], block[i])
	_playback.push_buffer(frames)

func _process(delta: float) -> void:
	if talking and Time.get_ticks_msec() - _last_packet > VoicePacket.SILENCE_MSEC:
		talking = false
	if is_instance_valid(body) and body.is_inside_tree():
		global_position = body.global_position + Vector3.UP * height * 0.93
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var distance := camera.global_position.distance_to(global_position)
	if talking:
		_range = lerpf(_range, VoiceRules.audible_range(loudness), 1.0 - exp(-RANGE_FALL * delta))
	var target_db := VoiceRules.volume_db(distance, _range, walls) + user_volume_db
	if muted:
		target_db = VoiceRules.SILENT_DB
	var settle := 1.0 - exp(-SETTLE * delta)
	_db = linear_to_db(maxf(lerpf(db_to_linear(_db), db_to_linear(target_db), settle), 0.0001))
	_cutoff = lerpf(_cutoff, VoiceRules.cutoff_hz(distance, _range, walls), settle)
	_player.volume_db = _db
	_filter.cutoff_hz = _cutoff

func _physics_process(delta: float) -> void:
	_wall_timer -= delta
	if _wall_timer > 0.0:
		return
	_wall_timer = WALL_CHECK_SECONDS
	var camera := get_viewport().get_camera_3d()
	walls = _count_walls(camera.global_position) if camera else 0

## Kulak ile ağız arasındaki duvarlar. Oyuncular ve eşyalar duvar sayılmaz.
func _count_walls(ear: Vector3) -> int:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ear, global_position, wall_mask)
	var skipped: Array[RID] = []
	var count := 0
	for i in 8:
		query.exclude = skipped
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		skipped.append(hit.rid)
		if hit.collider is StaticBody3D:
			count += 1
			if count == VoiceRules.MAX_WALLS:
				break
	return count
