class_name VoiceSender
extends RefCounted
## Mikrofon sesini ağ paketine çevirir:
## hız düşürme, şiddet ölçümü, konuşma algılama, boya göre perde, sıkıştırma.

const GATE_ABOVE_FLOOR_DB := 9.0    # ortam gürültüsünün bu kadar üstü konuşmadır
const FLOOR_BLOCKS := 25            # ortam gürültüsü, son dört yarım saniyenin en sessiz anıdır
const FLOOR_PARTS := 4
const FLOOR_MAX_DB := -42.0         # uzatılan bir bağırış ortam gürültüsü sayılmasın
const HANG_BLOCKS := 15             # susunca 300 ms daha açık kalır, kelime sonu kesilmez
const LEAD_BLOCKS := 3              # konuşmanın ilk hecesi; alıcının tamponunu da doldurur
const REACH_FALL := 0.97            # her blokta; saniyede yaklaşık beşte birine iner
const LOUDNESS_SMOOTH := 0.08       # tek bir tıkırtı bağırma sayılmasın

var height := Tuning.HEIGHT_BASE
var gain_db := 0.0                  # ayarlardaki mikrofon seviyesi; 0 ise `level` öğrenir
var level: VoiceLevel               # yoksa ses olduğu gibi alınır
var alone := true                   # hiçbir arkadaşın sesi duyulmuyor
var leak: VoiceLeak                 # yoksa oyunun hoparlörden sızan sesi ayırt edilmez
var force_open := false             # bas-konuş basılı
var allow_auto := true              # ses algılanınca kendiliğinden açılır

var talking := false
var loudness := 0.0                 # Tuning.VOICE_* ölçeğinde, perde değişmeden önce
var level_db := -80.0
var reach := 0.0                    # menzil için şiddet: ilk hecede hemen yükselir, yavaş iner

## Ayar sırasında kazançsız blok düzeyleri buraya yazılır.
var level_log := PackedFloat32Array()
var log_levels := false

var _resampler: VoiceResampler
var _shifter := VoicePitchShifter.new()
var _codec := VoiceCodec.new()
var _pending := PackedFloat32Array()
var _lead: Array[PackedFloat32Array] = []
var _floor_parts: Array[float] = [-60.0]
var _floor_count := 0
var _power := 0.0
var _quiet_blocks := 0
var _sequence := 0

func _init(input_rate: float) -> void:
	set_input_rate(input_rate)

func set_input_rate(input_rate: float) -> void:
	_resampler = VoiceResampler.new(input_rate, VoiceCodec.SAMPLE_RATE)

## Mikrofondan gelen kareleri alır, gönderilecek paketleri döndürür.
func push(frames: PackedVector2Array) -> Array[PackedByteArray]:
	var mono := PackedFloat32Array()
	mono.resize(frames.size())
	for i in frames.size():
		mono[i] = (frames[i].x + frames[i].y) * 0.5
	_pending.append_array(_resampler.process(mono))
	var packets: Array[PackedByteArray] = []
	while _pending.size() >= VoiceCodec.BLOCK:
		_process_block(_pending.slice(0, VoiceCodec.BLOCK), packets)
		_pending = _pending.slice(VoiceCodec.BLOCK)
	return packets

## Konuşmayı hemen bitirir (mikrofon kapatıldı).
func stop() -> Array[PackedByteArray]:
	var packets: Array[PackedByteArray] = []
	if talking:
		_end(packets)
	_pending.clear()
	_lead.clear()
	return packets

func _process_block(block: PackedFloat32Array, packets: Array[PackedByteArray]) -> void:
	var is_voice := _measure(block)
	var gain := db_to_linear(_gain())
	for i in block.size():
		block[i] *= gain
	# Perde sürekli işler; konuşma başlarken geçiş sesi olmaz.
	var shifted := _shifter.process(block, HeightRules.voice_pitch(height))
	if is_voice:
		_quiet_blocks = 0
	else:
		_quiet_blocks += 1
	if not talking:
		_lead.append(shifted)
		if _lead.size() > LEAD_BLOCKS:
			_lead.pop_front()
		if not is_voice:
			return
		talking = true
		_codec.reset()
		var flags := VoicePacket.FLAG_START
		for waiting in _lead:
			_emit(flags, waiting, packets)
			flags = 0
		_lead.clear()
	elif _quiet_blocks > HANG_BLOCKS:
		_end(packets)
	else:
		_emit(0, shifted, packets)

func _gain() -> float:
	return level.gain_db if level and gain_db == 0.0 else gain_db

func _measure(block: PackedFloat32Array) -> bool:
	var sum := 0.0
	for s in block:
		sum += s * s
	var power := sum / block.size()
	var raw_db := maxf(linear_to_db(sqrt(power)), -80.0)
	if log_levels:
		level_log.append(raw_db)
	if level and gain_db == 0.0:
		level.hear(block, raw_db, alone and (allow_auto or force_open))
	level_db = raw_db + _gain()
	power *= db_to_linear(_gain()) ** 2
	var threshold := maxf(_noise_floor() + GATE_ABOVE_FLOOR_DB, VoiceRules.DB_WHISPER - 6.0)
	var own := leak == null or not leak.covers(raw_db)
	var open := force_open or (allow_auto and own and level_db > threshold)
	_power = lerpf(_power, power, LOUDNESS_SMOOTH)
	loudness = VoiceRules.loudness_from_db(linear_to_db(sqrt(_power))) if open or talking else 0.0
	# Yumuşatılan şiddet konuşmanın başında düşük kalır; menzili ona bağlamak ilk heceyi keserdi.
	reach = maxf(reach * REACH_FALL, maxf(loudness, VoiceRules.loudness_from_db(level_db) if open else 0.0))
	return open

func _noise_floor() -> float:
	_floor_parts[-1] = minf(_floor_parts[-1], level_db)
	var lowest: float = _floor_parts.min()
	_floor_count += 1
	if _floor_count == FLOOR_BLOCKS:
		_floor_count = 0
		_floor_parts.append(level_db)
		if _floor_parts.size() > FLOOR_PARTS:
			_floor_parts.pop_front()
	return minf(lowest, FLOOR_MAX_DB)

func _emit(flags: int, block: PackedFloat32Array, packets: Array[PackedByteArray]) -> void:
	packets.append(VoicePacket.encode(flags, _sequence, loudness, reach, _codec.encode(block)))
	_sequence = (_sequence + 1) & 0xFFFF

func _end(packets: Array[PackedByteArray]) -> void:
	talking = false
	loudness = 0.0
	packets.append(VoicePacket.encode(VoicePacket.FLAG_END, _sequence, 0.0, reach, PackedByteArray()))
	_sequence = (_sequence + 1) & 0xFFFF
