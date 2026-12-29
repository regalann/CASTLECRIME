extends Node3D
## godot --headless --path . res://voice/tests/voice_tests.tscn
## Hesapları, perdeyi ve ENet üzerinden bir host ile iki istemciyi dener. Mikrofon gerekmez.

const RATE := 48000
const TALK_HZ := 160.0

var failed := 0
var count := 0
var noises: Array[Dictionary] = []

func check(text: String, ok: bool, detail: Variant = "") -> void:
	count += 1
	if not ok:
		failed += 1
		printerr("HATA: ", text, "  ", detail)

func _ready() -> void:
	_test_rules()
	_test_calibration()
	_test_packet()
	_test_codec()
	_test_resampler()
	_test_pitch()
	_test_every_centimeter()
	_test_giant_and_dwarf()
	_test_sender()
	_test_level()
	_test_leak()
	_test_mic()
	_test_changed_mic()
	_test_chat_level()
	await _test_speaker()
	await _test_walls()
	await _test_network()
	# Ses motoru çalanları bir sonraki karışımda bırakır.
	for child in get_children():
		child.queue_free()
	await get_tree().create_timer(0.3).timeout
	print("%d kontrol, %d hata" % [count, failed])
	get_tree().quit(1 if failed else 0)

## İnsan sesine benzeyen, harmonikli ses. `level`: RMS (dBFS).
func voice(hz: float, seconds: float, level: float, rate := RATE, start := 0.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * rate))
	var gain := db_to_linear(level) / 0.8416
	for i in out.size():
		var t := (start + float(i) / rate) * hz * TAU
		out[i] = gain * (sin(t) + 0.6 * sin(2.0 * t + 0.4) + 0.25 * sin(3.0 * t + 1.0))
	return out

func stereo(samples: PackedFloat32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(samples.size())
	for i in samples.size():
		out[i] = Vector2(samples[i], samples[i])
	return out

## Öz-ilinti ile temel perde (Hz).
func pitch_of(x: PackedFloat32Array, rate: float) -> float:
	var from := x.size() / 2
	var best := 0
	var scores := {}
	var top := 0.0
	for lag in range(int(rate / 500.0), int(rate / 40.0)):
		var dot := 0.0
		var energy := 1e-9
		for k in range(from, from + int(rate * 0.04)):
			dot += x[k] * x[k - lag]
			energy += x[k - lag] * x[k - lag]
		scores[lag] = dot / sqrt(energy)
		top = maxf(top, scores[lag])
	for lag: int in scores:   # katlarını değil, ilk güçlü tepeyi al
		if scores[lag] > top * 0.93:
			best = lag
			while scores.get(best + 1, -INF) > scores[best]:
				best += 1
			break
	return rate / best if best else 0.0

func _test_rules() -> void:
	check("fısıltı", is_equal_approx(VoiceRules.loudness_from_db(VoiceRules.DB_WHISPER), Tuning.VOICE_WHISPER))
	check("normal", is_equal_approx(VoiceRules.loudness_from_db(VoiceRules.DB_NORMAL), Tuning.VOICE_NORMAL))
	check("bağırma", is_equal_approx(VoiceRules.loudness_from_db(0.0), Tuning.VOICE_SHOUT))
	check("sessizlik 0", VoiceRules.loudness_from_db(-70.0) == 0.0)
	var whisper := VoiceRules.audible_range(Tuning.VOICE_WHISPER)
	var normal := VoiceRules.audible_range(Tuning.VOICE_NORMAL)
	var shout := VoiceRules.audible_range(Tuning.VOICE_SHOUT)
	check("bağıran daha uzaktan duyulur", whisper < normal and normal < shout, [whisper, normal, shout])
	var last := 1.0
	for i in 40:
		var db := VoiceRules.distance_db(i * 0.4, normal)
		check("uzaklaştıkça ses artmaz", db <= last)
		last = db
	check("yakında tam ses", VoiceRules.distance_db(1.0, normal) == 0.0)
	check("menzil dışı sessiz", VoiceRules.distance_db(normal, normal) == VoiceRules.SILENT_DB)
	check("uzak ses boğuk", VoiceRules.cutoff_hz(14.0, normal, 0) < VoiceRules.cutoff_hz(2.0, normal, 0) * 0.5)
	check("duvar kısar ve boğar", VoiceRules.volume_db(4.0, normal, 1) < VoiceRules.volume_db(4.0, normal, 0)
			and VoiceRules.cutoff_hz(4.0, normal, 1) < VoiceRules.cutoff_hz(4.0, normal, 0))

func _test_calibration() -> void:
	for level: float in [-52.0, -28.0, -14.0]:
		var s := VoiceSender.new(RATE)
		s.log_levels = true
		for word in 4:
			s.push(stereo(voice(TALK_HZ, 0.3, level)))
			s.push(stereo(voice(TALK_HZ, 0.2, level - 35.0)))
		s.log_levels = false
		s.gain_db = VoiceRules.gain_from_levels(s.level_log)
		s.push(stereo(voice(TALK_HZ, 1.0, level)))
		check("ayardan sonra %.0f dB normal sayılır" % level,
				absf(s.loudness / Tuning.VOICE_NORMAL - 1.0) < 0.15, [s.gain_db, s.loudness])
	var hum := PackedFloat32Array()
	hum.resize(100)
	hum.fill(-50.0)
	check("uğultuyla ayar yapılmaz", is_nan(VoiceRules.gain_from_levels(hum)))
	hum.fill(-80.0)
	check("sessizlikle ayar yapılmaz", is_nan(VoiceRules.gain_from_levels(hum)))

func _test_packet() -> void:
	var audio := PackedByteArray([1, 2, 3])
	for loudness: float in [Tuning.VOICE_WHISPER, Tuning.VOICE_NORMAL, Tuning.VOICE_SHOUT]:
		var info := VoicePacket.decode(VoicePacket.encode(VoicePacket.FLAG_START, 70000, loudness, Tuning.VOICE_NORMAL, audio))
		check("paket şiddeti", absf(info.loudness - loudness) < loudness * 0.05, info)
		check("paket erimi", absf(info.reach - Tuning.VOICE_NORMAL) < Tuning.VOICE_NORMAL * 0.05, info)
		check("paket sırası", info.sequence == 70000 & 0xFFFF)
	check("kısa paket atılır", VoicePacket.decode(PackedByteArray([1, 2])).is_empty())
	check("boş ses atılır", VoicePacket.decode(PackedByteArray([0, 0, 0, 0, 0])).is_empty())
	var huge := PackedByteArray()
	huge.resize(5000)
	check("dev paket atılır", VoicePacket.decode(huge).is_empty())
	check("sıra başa döner", VoicePacket.sequence_gap(65535, 1) == 2 and VoicePacket.sequence_gap(1, 65535) == -2)

func _test_codec() -> void:
	var rate := VoiceCodec.SAMPLE_RATE
	var x := voice(TALK_HZ, 0.2, -20.0, rate)
	var codec := VoiceCodec.new()
	var noise := 0.0
	var signal_power := 0.0
	for b in x.size() / VoiceCodec.BLOCK:
		var block := x.slice(b * VoiceCodec.BLOCK, (b + 1) * VoiceCodec.BLOCK)
		var bytes := codec.encode(block)
		check("blok boyu", bytes.size() == VoiceCodec.BLOCK_BYTES)
		var back := VoiceCodec.decode(bytes, 0)
		if b == 0:
			continue   # ilk blokta adım boyu yerine oturur
		for i in block.size():
			noise += pow(back[i] - block[i], 2.0)
			signal_power += block[i] * block[i]
	var snr := 10.0 * log(signal_power / noise) / log(10.0)
	check("sıkıştırma gürültüsü düşük", snr > 25.0, snr)
	check("bozuk blok boş döner", VoiceCodec.decode(PackedByteArray([0, 0, 200, 1]), 0).is_empty())

func _test_resampler() -> void:
	for from: int in [44100, 48000]:
		var r := VoiceResampler.new(from, VoiceCodec.SAMPLE_RATE)
		var x := voice(TALK_HZ, 0.5, -20.0, from)
		var out := PackedFloat32Array()
		var i := 0
		while i < x.size():   # mikrofon düzensiz boyda parça verir
			out.append_array(r.process(x.slice(i, i + 701)))
			i += 701
		check("%d Hz süre korunur" % from, absi(out.size() - VoiceCodec.SAMPLE_RATE / 2) < 20, out.size())
		check("%d Hz perde korunur" % from, absf(pitch_of(out, VoiceCodec.SAMPLE_RATE) / TALK_HZ - 1.0) < 0.02)

func _test_pitch() -> void:
	var rate := VoiceCodec.SAMPLE_RATE
	for hz: float in [95.0, 160.0, 230.0]:
		var x := voice(hz, 0.6, -20.0, rate)
		for height: float in [Tuning.HEIGHT_MIN, 1.5, Tuning.HEIGHT_BASE, 2.3, Tuning.HEIGHT_MAX]:
			var shifter := VoicePitchShifter.new()
			var out := PackedFloat32Array()
			var ratio := HeightRules.voice_pitch(height)
			var latency := 0.0
			for b in x.size() / VoiceCodec.BLOCK:
				out.append_array(shifter.process(x.slice(b * VoiceCodec.BLOCK, (b + 1) * VoiceCodec.BLOCK), ratio))
				latency = maxf(latency, shifter.latency())
			var got := pitch_of(out, rate) / hz
			check("perde %.0f Hz, boy %.2f" % [hz, height], absf(got / ratio - 1.0) < 0.04, [got, ratio])
			# Cüce ve dev sesinde parçalar bir periyot ileriye bakar; gecikme oradan gelir.
			var plain := is_equal_approx(VoiceRules.formant_ratio(ratio), ratio)
			check("perde gecikmesi %s altında" % ("25 ms" if plain else "40 ms"),
					latency < (0.025 if plain else 0.040), latency)

## Boyun her santimi, çıkan sesin perdesini değiştirmeli (en küçük fark yaklaşık binde 3,5).
## 2,70 m'den sonra eğri yatıktır: orada her beş santim.
func _test_every_centimeter() -> void:
	var rate := VoiceCodec.SAMPLE_RATE
	var x := voice(TALK_HZ, VoiceCodec.BLOCK * 60.0 / rate, -14.0, rate)
	var last := INF
	var cms := range(roundi(Tuning.HEIGHT_MIN * 100), roundi(Tuning.HEIGHT_TALL * 100))
	cms.append_array(range(roundi(Tuning.HEIGHT_TALL * 100), roundi(Tuning.HEIGHT_MAX * 100) + 1, 5))
	var worst := 0.0
	for cm: int in cms:
		var shifter := VoicePitchShifter.new()
		var ratio := HeightRules.voice_pitch(cm / 100.0)
		shifter.start_at(ratio)   # boy değişimi değil, o boydaki durgun ses ölçülür
		var out := PackedFloat32Array()
		for b in 60:
			out.append_array(shifter.process(x.slice(b * VoiceCodec.BLOCK, (b + 1) * VoiceCodec.BLOCK), ratio))
		var hz := fine_pitch(out, rate, TALK_HZ * ratio)
		check("%d cm bir öncekinden kalın" % cm, hz < last * 0.999, [hz, last])
		worst = maxf(worst, absf(hz / (TALK_HZ * ratio) - 1.0))
		last = hz
	check("her santimde perde binde 2 içinde doğru", worst < 0.002, worst)

## Öz-ilintiyle ince perde: `near_hz` çevresinde, dört periyot ötedeki tepeye bakar.
## Santimlik farkı ölçecek kadar hassastır; harmonikli seste de çalışır.
func fine_pitch(x: PackedFloat32Array, rate: float, near_hz: float) -> float:
	var periods := 4
	var guess := int(rate / near_hz * periods)
	var reach := int(guess * 0.012) + 2
	var from := x.size() / 4
	var best := 0
	var scores := {}
	for lag in range(guess - reach, guess + reach + 1):
		var dot := 0.0
		var near := 1e-12
		var far := 1e-12
		for k in range(from, from + int(rate * 0.15), 4):
			var a := x[k]
			var b := x[k + lag]
			dot += a * b
			near += a * a
			far += b * b
		scores[lag] = dot / sqrt(near * far)
		if best == 0 or scores[lag] > scores[best]:
			best = lag
	if not scores.has(best - 1) or not scores.has(best + 1):
		return 0.0   # tepe aralığın ucunda: perde beklenenden uzak
	var bend: float = scores[best - 1] - 2.0 * scores[best] + scores[best + 1]
	var vertex: float = 0.5 * (scores[best - 1] - scores[best + 1]) / bend if bend < 0.0 else 0.0
	return rate * periods / (best + vertex)

## Tek formantlı ses: `formant_hz` çevresindeki harmonikler güçlüdür (bir ünlü gibi).
func vowel(hz: float, seconds: float, formant_hz: float, rate: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * rate))
	var peak := 0.0
	for k in range(1, int(5000.0 / hz)):
		var gain := 0.05 + 1.0 / (1.0 + pow((k * hz - formant_hz) / 120.0, 2.0))
		for i in out.size():
			out[i] += gain * cos(TAU * k * hz * i / rate)
	for value in out:
		peak = maxf(peak, absf(value))
	for i in out.size():
		out[i] *= 0.3 / peak
	return out

## Sesin en güçlü olduğu frekans (Hz); formantın nereye kaydığını gösterir.
func strongest_hz(x: PackedFloat32Array, rate: float, from_hz: float, to_hz: float) -> float:
	var size := 4096
	var start := x.size() / 2
	var best := 0.0
	var top := 0.0
	var hz := from_hz
	while hz <= to_hz:
		var re := 0.0
		var im := 0.0
		var step := TAU * hz / rate
		for i in size:
			var value := x[start + i] * (0.5 - 0.5 * cos(TAU * i / size))
			re += value * cos(step * i)
			im += value * sin(step * i)
		if re * re + im * im > top:
			top = re * re + im * im
			best = hz
		hz += 10.0
	return best

func _shift(x: PackedFloat32Array, ratio: float, shifter: VoicePitchShifter = null) -> PackedFloat32Array:
	if shifter == null:
		shifter = VoicePitchShifter.new()
	var out := PackedFloat32Array()
	for b in x.size() / VoiceCodec.BLOCK:
		out.append_array(shifter.process(x.slice(b * VoiceCodec.BLOCK, (b + 1) * VoiceCodec.BLOCK), ratio))
	return out

func _level(x: PackedFloat32Array, from := 0, to := -1) -> float:
	var sum := 0.0
	if to < 0:
		to = x.size()
	for i in range(from, to):
		sum += x[i] * x[i]
	return linear_to_db(sqrt(sum / maxi(to - from, 1)) + 1e-9)

## Cüce ve dev: perde istenen kadar kayar ama formantlar anlaşılır aralıkta kalır.
func _test_giant_and_dwarf() -> void:
	var rate := VoiceCodec.SAMPLE_RATE
	check("normal boylarda formant perdeyle aynı", VoiceRules.formant_ratio(0.70) == 0.70
			and VoiceRules.formant_ratio(1.0) == 1.0 and VoiceRules.formant_ratio(1.45) == 1.45)
	var last := VoiceRules.formant_ratio(0.29)
	var steady := true
	for i in range(30, 251):
		var formant := VoiceRules.formant_ratio(i / 100.0)
		steady = steady and formant > last and formant - last < 0.011
		last = formant
	check("formant oranı kesintisiz artar", steady)
	check("dev sesinde formant anlaşılır kalır", VoiceRules.formant_ratio(0.45) > 0.65, VoiceRules.formant_ratio(0.45))
	check("cüce sesinde formant anlaşılır kalır", VoiceRules.formant_ratio(1.80) < 1.55, VoiceRules.formant_ratio(1.80))

	# Formantı 1200 Hz olan ünlü: perde 0,45 kata inerken formant 540 Hz'e değil 800 Hz'e iner.
	var a := vowel(100.0, 1.2, 1200.0, rate)
	for ratio: float in [0.45, 1.80]:
		var out := _shift(a, ratio)
		var formant := strongest_hz(out, rate, 300.0, 2600.0)
		var want := 1200.0 * VoiceRules.formant_ratio(ratio)
		check("perde %.2f: formant %.0f Hz çevresinde" % [ratio, want], absf(formant / want - 1.0) < 0.07, formant)
		var hz := fine_pitch(out, rate, 100.0 * ratio)
		check("perde %.2f: perde doğru" % ratio, absf(hz / (100.0 * ratio) - 1.0) < 0.003, hz)
		check("perde %.2f: ses düzeyi korunur" % ratio, absf(_level(out, rate / 2) - _level(a, rate / 2)) < 3.0,
				[_level(out, rate / 2), _level(a, rate / 2)])

	# Papağan gibi perdesi baştan belli ses ilk anda doğru perdededir; yoksa hedefe 0,2 saniyede kayar.
	var from_start := VoicePitchShifter.new()
	from_start.start_at(1.3)
	var opening := _shift(voice(TALK_HZ, 0.1, -20.0, rate), 1.3, from_start)
	var opening_hz := pitch_of(opening, rate)
	check("start_at ilk 0,1 saniyede doğru perde verir", absf(opening_hz / (TALK_HZ * 1.3) - 1.0) < 0.02, opening_hz)

	# Boy değişirken iki yöntem arasında geçilir: ses kesilmez, çıtırtı olmaz.
	var x := voice(TALK_HZ, 3.0, -20.0, rate)
	var steepest := 0.0
	for i in range(1, x.size()):
		steepest = maxf(steepest, absf(x[i] - x[i - 1]))
	for heights: Array in [[2.55, 2.90], [1.10, 0.85]]:
		var shifter := VoicePitchShifter.new()
		var out := PackedFloat32Array()
		var blocks := x.size() / VoiceCodec.BLOCK
		var separated := false
		var quietest := INF
		for b in blocks:
			var t := 1.0 - absf(2.0 * b / blocks - 1.0)   # git ve dön
			var height := lerpf(heights[0], heights[1], clampf(t * 1.5, 0.0, 1.0))
			var block := shifter.process(x.slice(b * VoiceCodec.BLOCK, (b + 1) * VoiceCodec.BLOCK),
					HeightRules.voice_pitch(height))
			separated = separated or shifter.separates_formants()
			if b > 3:
				quietest = minf(quietest, _level(block))
			out.append_array(block)
		var jump := 0.0
		for i in range(VoiceCodec.BLOCK * 4, out.size()):   # ilk bloklarda sesin kendi başlangıcı var
			jump = maxf(jump, absf(out[i] - out[i - 1]))
		var what := "%.2f m ile %.2f m arası" % [heights[0], heights[1]]
		check(what + ": iki yöntem de kullanıldı", separated and not shifter.separates_formants())
		check(what + ": ses kesilmez", quietest > -20.0 - 4.0, quietest)
		check(what + ": çıtırtı yok", jump < steepest * 2.5, [jump, steepest])

	# Ötümsüz ses (hışırtı) ve sessizlik bozulmadan geçer.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var hiss := PackedFloat32Array()
	hiss.resize(rate)
	for i in hiss.size():
		hiss[i] = rng.randf_range(-0.05, 0.05)
	for ratio: float in [0.45, 1.80]:
		var out := _shift(hiss, ratio)
		var finite := true
		for value in out:
			finite = finite and is_finite(value)
		check("perde %.2f: hışırtı bozulmaz" % ratio, finite and absf(_level(out, rate / 4) - _level(hiss, rate / 4)) < 3.0,
				[_level(out, rate / 4), _level(hiss, rate / 4)])
	var silence := PackedFloat32Array()
	silence.resize(rate / 2)
	check("sessizlik sessiz kalır", _level(_shift(silence, 0.45)) < -150.0)

	# İnce seste hızlı okuma: okuma kafası yazma kafasını geçmemeli (geçerse eski ses karışır).
	for hz: float in [330.0, 375.0]:
		var shifter := VoicePitchShifter.new()
		var high := voice(hz, 1.0, -20.0, rate)
		var closest := INF
		for b in high.size() / VoiceCodec.BLOCK:
			shifter.process(high.slice(b * VoiceCodec.BLOCK, (b + 1) * VoiceCodec.BLOCK), 1.45)
			closest = minf(closest, shifter.latency())
		check("%.0f Hz, perde 1,45: okuma kafası geride kalır" % hz, closest > 0.002, closest)

func _test_sender() -> void:
	var s := VoiceSender.new(RATE)
	var fan := PackedFloat32Array()
	fan.resize(RATE * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in fan.size():
		fan[i] = rng.randf_range(-0.008, 0.008)
	check("sessizlikte paket yok", s.push(stereo(PackedFloat32Array(range(RATE).map(func(_i: int) -> float: return 0.0)))).is_empty())
	var late := 0
	s.push(stereo(fan))   # yeni bir uğultuya iki saniyede alışır
	s.push(stereo(fan))
	late = s.push(stereo(fan)).size()
	check("vantilatör konuşma sayılmaz", late == 0, late)
	var packets := s.push(stereo(voice(TALK_HZ, 1.0, VoiceRules.DB_NORMAL)))
	check("konuşma paket üretir", packets.size() >= 48, packets.size())
	check("ilk paket başlangıç işaretli", VoicePacket.decode(packets[0]).flags == VoicePacket.FLAG_START)
	check("normal konuşma şiddeti", absf(s.loudness - Tuning.VOICE_NORMAL) < 0.2, s.loudness)
	var normal := s.loudness
	s.height = Tuning.HEIGHT_MAX
	s.push(stereo(voice(TALK_HZ, 1.0, VoiceRules.DB_NORMAL)))
	check("boy konuşmanın gürültüsünü değiştirmez", absf(s.loudness - normal) < 0.1, s.loudness)
	packets = s.push(stereo(fan))
	check("susunca biter", not s.talking and VoicePacket.decode(packets[-1]).flags == VoicePacket.FLAG_END)
	s.push(stereo(voice(TALK_HZ, 4.0, -12.0)))
	check("uzun bağırış kesilmez", s.talking and s.loudness > Tuning.VOICE_SHOUT * 0.9, s.loudness)
	s.push(stereo(fan))
	s.push(stereo(voice(TALK_HZ, 0.02, -6.0)))
	check("tek tıkırtı bağırma sayılmaz", s.loudness < Tuning.VOICE_SHOUT * 0.8, s.loudness)
	s.allow_auto = false
	s.push(stereo(fan))
	check("bas-konuşta tuşsuz gönderilmez", s.push(stereo(voice(TALK_HZ, 0.5, -20.0))).is_empty())
	s.force_open = true
	check("bas-konuşta tuşla gönderilir", s.push(stereo(voice(TALK_HZ, 0.5, -20.0))).size() > 20)

## Sohbet gibi beş saniye: hecelenen söz, sonra susma. Sözün düzeyi normal konuşmadır.
func _chatter() -> Array[PackedFloat32Array]:
	var rate := VoiceCodec.SAMPLE_RATE
	var words := voice(TALK_HZ, 3.0, VoiceRules.DB_NORMAL - 1.76, rate)
	for i in words.size():
		words[i] *= 1.0 - cos(TAU * 4.0 * i / rate)
	words.resize(rate * 5)
	var out: Array[PackedFloat32Array] = []
	for from in range(0, words.size(), VoiceCodec.BLOCK):
		out.append(words.slice(from, from + VoiceCodec.BLOCK))
	return out

## `level`, `db` düzeyinde konuşan birini `seconds` saniye dinler.
func _teach(level: VoiceLevel, blocks: Array[PackedFloat32Array], db: float, seconds: float, own := true) -> void:
	for i in int(seconds * VoiceCodec.SAMPLE_RATE / VoiceCodec.BLOCK):
		var block := blocks[i % blocks.size()]
		level.hear(block, maxf(_level(block) + db - VoiceRules.DB_NORMAL, -70.0), own)

func _test_level() -> void:
	var chat := _chatter()
	for db: float in [-42.0, -28.0, -12.0]:
		var level := VoiceLevel.new()
		_teach(level, chat, db, 60.0)
		var normal := db + level.gain_db
		check("%.0f dB mikrofonda normal konuşma normal sayılır" % db, absf(normal - VoiceRules.DB_NORMAL) < 3.0, normal)
		_teach(level, chat, db + 14.0, 5.0)
		check("%.0f dB mikrofonda bağırış normal olmaz" % db, absf(db + level.gain_db - normal) < 3.0, db + level.gain_db)
		_teach(level, chat, db - 12.0, 240.0)
		check("%.0f dB mikrofonda uzun süren alçak ses normal olmaz" % db,
				db - 12.0 + level.gain_db < VoiceRules.DB_NORMAL - 6.0, db - 12.0 + level.gain_db)
		level.relearn()
		_teach(level, chat, -20.0, 60.0)
		check("mikrofon değişince yeniden öğrenir", absf(-20.0 + level.gain_db - VoiceRules.DB_NORMAL) < 3.0, [db, level.gain_db])

	var excited := VoiceLevel.new()
	_teach(excited, chat, VoiceRules.DB_NORMAL, 15.0)
	var calm := excited.gain_db
	_teach(excited, chat, VoiceRules.DB_SHOUT, 5.0)
	check("ilk sözlerin arasına giren bağırış normal olmaz", absf(excited.gain_db - calm) < 4.0, [calm, excited.gain_db])

	var other := VoiceLevel.new()
	_teach(other, chat, -44.0, 60.0, false)
	check("arkadaşın hoparlörden sızan sesinden öğrenmez", other.gain_db == 0.0, other.gain_db)
	_teach(other, chat, -44.0, 120.0)
	check("kısık sesi yükseltir", other.gain_db > 10.0, other.gain_db)
	_teach(other, chat, VoiceRules.DB_NORMAL, 40.0)
	check("önce odadaki başka bir sesi öğrendiyse oyuncu konuşunca düzelir", absf(other.gain_db) < 3.0, other.gain_db)

	var hiss := VoiceLevel.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 1000:
		var block := PackedFloat32Array()
		block.resize(VoiceCodec.BLOCK)
		for k in block.size():
			block[k] = rng.randf_range(-1.0, 1.0)
		hiss.hear(block, VoiceRules.DB_WHISPER if i % 50 < 30 else -70.0)
	check("fısıltıdan öğrenmez", hiss.gain_db == 0.0, hiss.gain_db)

	# Mikrofondan pakete kadar: normali -42 dB olan kısık mikrofon
	var s := VoiceSender.new(VoiceCodec.SAMPLE_RATE)
	check("istenmedikçe öğrenmez", s.level == null)
	s.level = VoiceLevel.new()
	_teach(s.level, chat, -42.0, 60.0)
	var heard: Array[float] = []
	for db: float in [-59.0, -42.0, -26.0]:
		s.push(stereo(voice(TALK_HZ, 1.0, db, VoiceCodec.SAMPLE_RATE)))
		heard.append(s.loudness)
	check("kısık mikrofonda fısıltı, normal ve bağırma ayrılır", heard[0] > 0.0 and heard[0] < 0.4
			and heard[1] > 0.7 and heard[1] < 1.5 and heard[2] > 6.0, heard)
	s.gain_db = 6.0
	s.push(stereo(voice(TALK_HZ, 1.0, VoiceRules.DB_NORMAL - 6.0, VoiceCodec.SAMPLE_RATE)))
	check("elle yapılan ayar geçerlidir", absf(s.loudness - Tuning.VOICE_NORMAL) < 0.2, s.loudness)

## Arkadaş üç saniye konuşur, iki saniye susar; ses basamak basamak yükselip alçalır. Her blokta bir kez çağrılır.
func _friend(i: int) -> float:
	return -200.0 if i % 250 >= 150 or i % 37 == 0 else -20.0 - 3.0 * (i / 250 % 5) - 4.0 * sin(i * 0.7)

## Oyuncu kendi başına iki buçuk saniye konuşur, üç buçuk saniye susar. Blokların kaçı sızıntı sayılır?
## Döner: [kendi sözünden kesilen, kendi sözü, yakalanan sızıntı, sızıntı] (son yarısında)
func _overhear(leak: VoiceLeak, seconds: float, loss: float, own_db: float, room_db := -65.0, music_db := -200.0) -> Array[int]:
	var counts: Array[int] = [0, 0, 0, 0]
	var blocks := int(seconds * VoiceCodec.SAMPLE_RATE / VoiceCodec.BLOCK)
	for i in blocks:
		leak.play(maxf(_friend(i), music_db))
		var echo := -200.0
		for late in range(5, 9):
			echo = maxf(echo, maxf(_friend(maxi(i - late, 0)), music_db) - loss - 3.0 * (late - 5))
		var own := own_db + 5.0 * sin(i * 0.9) if i % 300 < 125 else -200.0
		var cut := leak.covers(maxf(maxf(room_db + 2.0 * sin(i * 1.3), echo), own))
		if i < blocks / 2:
			continue
		if own > echo + 12.0:
			counts[0] += int(cut)
			counts[1] += 1
		elif own < echo and echo > -50.0:
			counts[2] += int(cut)
			counts[3] += 1
	return counts

func _test_leak() -> void:
	const HEADPHONES := 200.0
	for own_db: float in [-28.0, -40.0]:
		var quiet := _overhear(VoiceLeak.new(), 60.0, HEADPHONES, own_db)
		check("kulaklıkta %.0f dB konuşan hiç kesilmez" % own_db, quiet[0] == 0 and quiet[1] > 500, quiet)
	var noisy := _overhear(VoiceLeak.new(), 60.0, HEADPHONES, -28.0, -48.0, -35.0)
	check("müzik çalarken ve vantilatör açıkken kulaklıkta kesilmez", noisy[0] == 0 and noisy[1] > 500, noisy)

	for loss: float in [10.0, 20.0]:
		var loud := _overhear(VoiceLeak.new(), 60.0, loss, -15.0)
		check("hoparlörden %.0f dB düşerek sızan ses konuşma sayılmaz" % loss, loud[2] > loud[3] * 0.98 and loud[3] > 300, loud)
		check("sızan sesin üstüne çıkan oyuncu duyulur (%.0f dB)" % loss, loud[0] < loud[1] * 0.02 and loud[1] > 500, loud)
	var music := _overhear(VoiceLeak.new(), 60.0, 10.0, -15.0, -65.0, -45.0)
	check("müzik hiç susmasa da sızıntı ayırt edilir", music[2] > music[3] * 0.98, music)

	var moved := VoiceLeak.new()
	_overhear(moved, 60.0, 10.0, -28.0)
	check("sızıntının gecikmesini bulur", moved.leaking and moved.delay in range(4, 8), moved.delay)
	var after := _overhear(moved, 60.0, HEADPHONES, -28.0)
	check("hoparlörden kulaklığa geçince kesilmez", after[0] == 0 and not moved.leaking, after)
	_overhear(moved, 60.0, 10.0, -28.0)
	moved.reset()
	check("mikrofon değişince unutur", not moved.covers(-60.0))

	# Sızan sesi öğrenmiş gönderici
	var s := VoiceSender.new(VoiceCodec.SAMPLE_RATE)
	s.leak = VoiceLeak.new()
	_overhear(s.leak, 60.0, 10.0, -200.0)
	var opened := 0
	var echo := voice(TALK_HZ, 0.02, -35.0, VoiceCodec.SAMPLE_RATE)
	for i in 100:
		s.leak.play(-20.0)
		if i < 10:
			s.leak.covers(-65.0)   # ses hoparlörden daha gelmedi
		else:
			opened += s.push(stereo(echo)).size()
	check("sızan ses mikrofonu açmaz", opened == 0, opened)
	s.force_open = true
	for i in 10:
		s.leak.play(-20.0)
		opened += s.push(stereo(echo)).size()
	check("bas-konuşta ne gelirse gider", opened >= 10, opened)

## AudioServer'ın mikrofon tarafının taklidi. Gerçeği gibi, kopan mikrofona kendiliğinden bağlanmaz.
class FakeMicDriver:
	var rate := 48000.0
	var plugged := true
	var allowed := true            # Windows'ta mikrofon izni kapalıysa liste dolu ama açılmaz
	var tries := 0
	var _active := false
	var _heard := PackedVector2Array()
	var _time := 0.0

	func set_input_device_active(on: bool) -> Error:
		tries += int(on)
		_active = on and plugged and allowed
		_heard.clear()
		return OK if _active == on else FAILED

	func lose() -> void:
		_active = false

	func get_input_mix_rate() -> float:
		return rate

	func get_input_device_list() -> PackedStringArray:
		return ["Default", "Kulaklık"] if plugged else ["Default"]

	func get_input_frames_available() -> int:
		return _heard.size()

	func get_input_frames(frames: int) -> PackedVector2Array:
		var out := _heard.slice(0, frames)
		_heard = _heard.slice(frames)
		return out

	func pass_time(seconds: float) -> void:
		for i in int(rate * seconds) if _active else 0:
			_time += 1.0 / rate
			_heard.append(Vector2.ONE * sin(_time * TALK_HZ * TAU) * 0.1)

## Mikrofonu saniyede 20 kareyle okur, gelen kare sayısını döndürür.
func _listen(mic: VoiceMic, driver: FakeMicDriver, seconds: float) -> int:
	var got := 0
	for i in roundi(seconds * 20.0):
		driver.pass_time(0.05)
		got += mic.read(0.05).size()
	return got

func _test_mic() -> void:
	var driver := FakeMicDriver.new()
	var mic := VoiceMic.new(driver)
	var gaps := [0]
	mic.interrupted.connect(func() -> void: gaps[0] += 1)
	mic.open()
	check("mikrofonun her karesi gelir", _listen(mic, driver, 2.0) == 96000)
	driver.pass_time(3.0)
	var late := mic.read(3.0)
	check("oyun takılınca eski ses atılır", late.size() == int(driver.rate * VoiceMic.FRESH_SECONDS)
			and is_equal_approx(late[-1].x, sin(driver._time * TALK_HZ * TAU) * 0.1), late.size())
	check("oyunun takılması mikrofonun kesilmesi sayılmaz", gaps[0] == 0, gaps)
	for i in 6:
		mic.read(0.05)
	_listen(mic, driver, 1.0)
	check("motor başka mikrofona geçince anlaşılır", gaps[0] == 1, gaps)

	driver.lose()
	check("kopan mikrofon yeniden açılır", _listen(mic, driver, 5.0) > 48000 and gaps[0] == 2, gaps)
	driver.lose()
	driver.plugged = false
	driver.tries = 0
	_listen(mic, driver, 120.0)
	check("mikrofon yokken gittikçe seyrek dener", driver.tries >= 4 and driver.tries <= 8 and mic.error != OK, driver.tries)
	driver.plugged = true
	check("takılınca hemen açılır", _listen(mic, driver, 5.0) > 48000 and mic.error == OK)

	driver.allowed = false
	driver.lose()
	_listen(mic, driver, 60.0)
	driver.allowed = true
	check("izin verilince açılır", _listen(mic, driver, VoiceMic.RETRY_MAX + 2.0) > 48000 and mic.error == OK)

	var closed := VoiceMic.new(FakeMicDriver.new())
	closed._driver.plugged = false
	closed.open()
	check("oyun mikrofonsuz açılırsa hata görünür", closed.error != OK)
	closed._driver.plugged = true
	check("sonradan takılan mikrofon açılır", _listen(closed, closed._driver, 5.0) > 48000 and closed.error == OK)

## Bluetooth kulaklık takılınca mikrofonun hızı 48'den 16 kHz'e iner; ses hızlanıp incelmemeli.
func _test_changed_mic() -> void:
	var driver := FakeMicDriver.new()
	var chat := PacketTap.new()
	chat.mic = VoiceMic.new(driver)
	add_child(chat)
	chat.set_process(false)
	for rate: float in [48000.0, 16000.0]:
		driver.rate = rate
		for i in 40:
			if i == 20:
				chat.packets.clear()
			driver.pass_time(0.05)
			chat._process(0.05)
		var heard := PackedFloat32Array()
		for packet in chat.packets:
			heard.append_array(VoiceCodec.decode(packet, VoicePacket.HEADER_SIZE))
		var pitch := pitch_of(heard, VoiceCodec.SAMPLE_RATE)
		check("%.0f Hz mikrofonda perde değişmez" % rate, chat.packets.size() == 50 and absf(pitch / TALK_HZ - 1.0) < 0.02,
				[chat.packets.size(), pitch])
	chat.free()

func _test_chat_level() -> void:
	var driver := FakeMicDriver.new()
	var chat := PacketTap.new()
	chat.mic = VoiceMic.new(driver)
	add_child(chat)
	chat.set_process(false)
	var level := chat.sender.level
	check("oyun mikrofon düzeyini öğrenir", level != null)
	level.gain_db = 9.0
	chat.mic_enabled = false
	chat.mic_enabled = true
	check("mikrofonu kapatıp açan düzeyini yitirmez", chat.sender.level == level and level.gain_db == 9.0, level.gain_db)

	var friend := Node3D.new()
	add_child(friend)
	chat.register_player(2, friend)
	var speaker := chat.get_speaker(2)
	var alone: Array[bool] = []
	for step: Array in [[false, 0.0], [true, 0.0], [false, 0.0], [true, VoiceRules.SILENT_DB]]:
		speaker.talking = step[0]
		speaker._db = step[1]
		driver.pass_time(0.05)
		chat._process(0.05)
		alone.append(chat.sender.alone)
		for i in 20:
			driver.pass_time(0.05)
			chat._process(0.05)
		alone.append(chat.sender.alone)
	check("arkadaşı duyulurken ve hemen sonra düzey öğrenilmez", alone == [true, true, false, false, false, true, true, true], alone)
	chat.free()
	friend.free()

## Yollanacak paketleri tutar.
class PacketTap extends VoiceChat:
	var packets: Array[PackedByteArray] = []

	func _send(new_packets: Array[PackedByteArray]) -> void:
		packets.append_array(new_packets)

## Gelen paketlerin sıra numaralarını tutar.
class Recorder extends VoiceSpeaker:
	var sequences: Array = []

	func receive(packet: PackedByteArray) -> void:
		if packet.size() >= VoicePacket.HEADER_SIZE:
			sequences.append(packet.decode_u16(1))
		super(packet)

## Hoparlör, paketlerin bir kısmı hiç gelmese de konuşmanın başını ve sonunu doğru anlar.
func _test_speaker() -> void:
	var speaker := VoiceSpeaker.new()
	add_child(speaker)
	var speech := stereo(voice(TALK_HZ, 1.0, VoiceRules.DB_NORMAL))
	var talk := func(sender: VoiceSender, skip: int) -> void:
		for packet: PackedByteArray in sender.push(speech).slice(skip):
			speaker.receive(packet)
	var sender := VoiceSender.new(RATE)
	for i in 3:
		talk.call(sender, 0)
	var spoken := speaker._expected
	check("uzun konuşma", speaker.talking and spoken > 140, spoken)
	speaker.receive(sender.stop()[0])
	check("bitti paketiyle susar", not speaker.talking)
	sender = VoiceSender.new(RATE)   # mikrofon kapatılıp açıldı; sıra numarası sıfırdan başlar
	talk.call(sender, 0)
	check("mikrofonunu kapatıp açan duyulur", speaker.talking and speaker._expected < spoken, speaker._expected)
	sender = VoiceSender.new(RATE)
	talk.call(sender, 0)
	check("bitti paketi kaybolsa da duyulur", speaker.talking and speaker._expected < spoken, speaker._expected)

	# Uzaklaşıp dönenin konuşması ortadan sürer: eski ses uydurulmaz, tampon baştan dolar.
	var lost := speaker.lost_blocks
	await get_tree().create_timer(0.7).timeout
	check("paketi kesilen susmuş sayılır", not speaker.talking and speaker._queued_frames() == 0, speaker._queued_frames())
	speaker.receive(sender.push(speech)[20])
	check("ortadan süren konuşma payıyla başlar", speaker.talking and speaker.lost_blocks == lost
			and speaker._queued_frames() > VoiceSpeaker.REFILL_BLOCKS * VoiceCodec.BLOCK, [speaker.lost_blocks, speaker._queued_frames()])
	speaker.queue_free()
	await get_tree().process_frame

func _test_walls() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var speaker := VoiceSpeaker.new()
	speaker.peer_id = 99
	add_child(speaker)
	speaker.position = Vector3(0, 0, -8)
	for z: float in [-2.0, -4.0]:
		_box(StaticBody3D.new(), z)
	_box(CharacterBody3D.new(), -6.0)
	for i in 3:
		await get_tree().physics_frame
	check("iki duvar sayılır, oyuncu sayılmaz", speaker._count_walls(Vector3.ZERO) == 2, speaker._count_walls(Vector3.ZERO))
	speaker.free()
	check("ses yolu temizlenir", AudioServer.get_bus_index(&"Voice_99") < 0)

func _box(body: PhysicsBody3D, z: float) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	body.add_child(shape)
	body.position = Vector3(0, 40, z)
	if body is StaticBody3D or body is CharacterBody3D:
		body.position.y = 0
	add_child(body)
	body.add_to_group(&"boxes")

## Tek süreçte üç ayrı ağ dalı: host, konuşan istemci, dinleyen istemci.
func _test_network() -> void:
	get_tree().call_group(&"boxes", &"queue_free")
	EventBus.noise_made.connect(func(position: Vector3, loudness: float, kind: int, peer_id: int) -> void:
		noises.append({"position": position, "loudness": loudness, "kind": kind, "peer": peer_id}))
	var port := NetTestLink.free_port()
	var chats: Array[VoiceChat] = []
	var ids: Array[int] = []
	for i in 3:
		var branch := Node.new()
		branch.name = "Peer%d" % i
		add_child(branch)
		var api := SceneMultiplayer.new()
		get_tree().set_multiplayer(api, branch.get_path())
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(port, 4) if i == 0 else peer.create_client("127.0.0.1", port)
		check("ağ açılır", error == OK)
		api.multiplayer_peer = peer
		var chat := VoiceChat.new()
		chat.name = "Voice"
		chat.mic_enabled = false
		branch.add_child(chat)
		chat.sender = VoiceSender.new(RATE)
		chats.append(chat)
	for i in 200:
		await get_tree().process_frame
		if chats.all(func(c: VoiceChat) -> bool: return c.multiplayer.get_peers().size() == 2):
			break
		await get_tree().create_timer(0.02).timeout
	for chat in chats:
		ids.append(chat.multiplayer.get_unique_id())
	check("üç kişi bağlandı", chats[2].multiplayer.get_peers().size() == 2)
	var bodies: Array[Node3D] = []
	for i in 3:
		var body := Node3D.new()
		add_child(body)
		bodies.append(body)
	bodies[1].position = Vector3(0, 0, -3)
	for chat in chats:
		for i in 3:
			chat.register_player(ids[i], bodies[i])
	var talker := chats[1]
	var announced: Array = []
	var listen := func(peer_id: int, talking: bool) -> void: announced.append([peer_id, talking])
	EventBus.talking_changed.connect(listen)
	var speaker := Recorder.new()
	speaker.peer_id = ids[1]
	speaker.body = bodies[1]
	chats[2].get_speaker(ids[1]).queue_free()
	chats[2]._speakers[ids[1]] = speaker
	chats[2].add_child(speaker)
	var capture := AudioEffectCapture.new()
	AudioServer.add_bus_effect(AudioServer.get_bus_index(speaker._bus), capture)

	# İki dinleyen var, konuşan yalnızca host'a yollar: ses kaç kişiyle oynanırsa oynansın bir kopya yükler.
	var line: ENetConnection = (talker.multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
	line.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	var first_block := talker.sender._sequence
	await _talk(talker, 0.6, VoiceRules.DB_NORMAL, null)
	var copies := line.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) \
			/ float((talker.sender._sequence - first_block) * (VoicePacket.HEADER_SIZE + VoiceCodec.BLOCK_BYTES))
	check("istemci tek kopya yollar", copies > 0.9 and copies < 1.4, copies)

	for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX]:
		EventBus.height_changed.emit(ids[1], height)
		noises.clear()
		await _talk(talker, 1.2, VoiceRules.DB_NORMAL, capture)
		var frames := capture.get_buffer(capture.get_frames_available())
		var mono := PackedFloat32Array()
		for f in frames:
			mono.append(f.x + f.y)
		var hz := pitch_of(mono, AudioServer.get_mix_rate())
		var want := TALK_HZ * HeightRules.voice_pitch(height)
		check("ağdan duyulan perde, boy %.2f" % height, absf(hz / want - 1.0) < 0.06, [hz, want])
		check("konuşuyor işareti", chats[2].is_talking(ids[1]) and chats[0].is_talking(ids[1]))
		check("gürültü yalnızca konuşandan ve bir kez", not noises.is_empty()
				and noises.all(func(n: Dictionary) -> bool: return n.peer == ids[1] and n.kind == EventBus.NoiseKind.VOICE)
				and noises.size() <= 6, noises.size())
		check("gürültü şiddeti", absf(noises[-1].loudness - Tuning.VOICE_NORMAL) < 0.25, noises[-1])
	check("kayıp ve atılan blok yok", speaker.lost_blocks == 0 and speaker.dropped_blocks == 0,
			[speaker.lost_blocks, speaker.dropped_blocks])
	await _talk(talker, 0.6, -80.0, null)
	check("susunca işaret kalkar", not chats[2].is_talking(ids[1]))
	check("konuşma EventBus'tan duyurulur", announced.has([ids[1], true]) and announced.back() == [ids[1], false], announced)
	EventBus.talking_changed.disconnect(listen)

	# "Konuşma bitti" paketi hiç gelmez: konuşan, cümlenin ortasında mikrofonunu yitirir.
	await _talk(talker, 0.3, VoiceRules.DB_NORMAL, null)
	await get_tree().create_timer(0.05).timeout
	talker.sender = VoiceSender.new(RATE)
	var last_packet: int = chats[2]._last_packet[ids[1]]
	chats[2]._end_silent(last_packet + VoicePacket.SILENCE_MSEC)
	var stays := chats[2].is_talking(ids[1])
	chats[2]._end_silent(last_packet + VoicePacket.SILENCE_MSEC + 1)
	check("paketi kesilen 0,4 saniye sonra susmuş sayılır", stays and not chats[2].is_talking(ids[1]))
	await get_tree().create_timer(0.7).timeout
	check("bitti paketi kaybolunca da herkeste işaret kalkar",
			chats.all(func(c: VoiceChat) -> bool: return not c.is_talking(ids[1])) and not speaker.talking)
	await _talk(talker, 0.3, VoiceRules.DB_NORMAL, null)
	await get_tree().create_timer(0.05).timeout
	check("mikrofonunu kapatıp açan yine duyulur", speaker.talking and speaker._expected < 100, speaker._expected)
	await _talk(talker, 0.6, -80.0, null)

	# Menzilin ucuna yakın dinleyici ilk heceyi de almalı.
	bodies[2].position = bodies[1].position + Vector3(0, 0, VoiceRules.audible_range(Tuning.VOICE_NORMAL) * 0.9)
	var next := talker.sender._sequence
	speaker.sequences.clear()
	await _talk(talker, 0.1, VoiceRules.DB_NORMAL, null)
	await get_tree().create_timer(0.05).timeout
	check("uzaktaki dinleyici ilk heceyi kaçırmaz", speaker.sequences == range(next, talker.sender._sequence),
			[next, speaker.sequences])
	check("menzil ilk hecede açılır", speaker._range > VoiceRules.audible_range(Tuning.VOICE_NORMAL) * 0.8, speaker._range)
	await _talk(talker, 0.6, -80.0, null)

	bodies[2].position = Vector3(0, 0, 60)
	await _talk(talker, 0.4, VoiceRules.DB_NORMAL, null)
	check("menzil dışına paket gitmez, host yine duyar",
			not chats[2].is_talking(ids[1]) and chats[0].is_talking(ids[1]))
	var before := speaker._expected
	speaker.receive(PackedByteArray([9, 9]))
	chats[2]._receive_from_host(PackedByteArray([9, 9]))
	check("bozuk paket hoparlörü etkilemez", speaker._expected == before)
	bodies[2].position = Vector3.ZERO
	await _test_echo(chats, ids)
	for chat in chats:
		chat.multiplayer.multiplayer_peer.close()
	noises.clear()
	await get_tree().create_timer(0.4).timeout   # bağlantı kopunca motor hatası vermemeli
	check("bağlantı kopunca sessiz kalır", noises.is_empty(), noises)

## Papağan: host duyar, herkes aynı sözü papağanın yerinden, daha ince ve bağırarak duyar.
func _test_echo(chats: Array[VoiceChat], ids: Array[int]) -> void:
	var talker := chats[1]
	var height := 1.4
	EventBus.height_changed.emit(ids[1], height)
	# Oyunda mikrofon hep aktığı için perde boyu sessizlikte de izler. Burada ses yalnızca konuşurken
	# verildiğinden, önceki testin boyundan (7,25 m) kayma sözün başına denk gelmesin diye beklenir.
	await _talk(talker, 0.5, -100.0, null)
	check("dinleyen yokken konuşma hatırlanmaz", chats[0].memory.last_time(ids[1]) == -1)
	var echoes: Array[VoiceEcho] = []
	for chat in chats:
		var echo := VoiceEcho.new()
		echo.name = "Echo"
		echo.position = Vector3(0, 0, -20)
		chat.get_parent().add_child(echo)
		echoes.append(echo)
	check("istemci papağanı konuşturamaz", not echoes[1].hear(ids[1], 1.0))
	var started: Array = []
	var finished: Array = []
	echoes[0].repeat_started.connect(func(peer_id: int, seconds: float) -> void: started.append([peer_id, seconds]))
	echoes[0].repeat_finished.connect(func() -> void: finished.append(true))
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 5.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(echoes[2].speaker._bus), capture)

	_talk(talker, 1.0, -36.0, null)
	await get_tree().create_timer(0.3).timeout
	check("papağan dinlemeye başlar", echoes[0].hear(ids[1], 2.0))
	check("meşgulken ikinci söz alınmaz", not echoes[0].hear(ids[0], 2.0))
	await get_tree().create_timer(1.6).timeout
	check("istemciler söz saklamaz", chats[2].memory.last_time(ids[1]) == -1)
	check("gecikme dolmadan konuşmaz", started.is_empty() and not echoes[2].speaker.talking)
	noises.clear()
	capture.clear_buffer()
	await get_tree().create_timer(0.8).timeout
	# Yüklü makinede tekrar geç başlayabilir: ölçmeden önce çeyrek saniyelik ses birikmesini bekle.
	var quarter := int(AudioServer.get_mix_rate() * 0.25)
	var heard := PackedFloat32Array()
	var give_up := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < give_up:
		for f in capture.get_buffer(capture.get_frames_available()):
			heard.append(f.x + f.y)
		if heard.size() >= quarter and _loud(heard.slice(-quarter)):
			break
		await get_tree().process_frame
	check("sözü tekrarlar", started.size() == 1 and started[0][0] == ids[1] and absf(started[0][1] - 1.3) < 0.35, started)
	check("papağan uzaktan duyulur", echoes[2].speaker._range > VoiceRules.MAX_RANGE * 0.9, echoes[2].speaker._range)
	var want := TALK_HZ * HeightRules.voice_pitch(height) * VoiceEcho.PITCH
	var hz := pitch_of(heard.slice(-quarter), AudioServer.get_mix_rate())
	check("papağan sesi konuşanın boyuna göre", absf(hz / want - 1.0) < 0.06, [hz, want])
	# Tekrarın başı da aynı perdededir; eskiden ilk 0,2 saniye konuşanın perdesinden yukarı kayardı.
	var first := 0
	while first < heard.size() - quarter and not _loud(heard.slice(first, first + quarter / 5)):
		first += quarter / 5
	hz = pitch_of(heard.slice(first, first + quarter * 2 / 5), AudioServer.get_mix_rate())   # ilk 0,1 saniye
	check("papağan ilk hecede de aynı perdede", absf(hz / want - 1.0) < 0.06, [hz, want])
	check("tekrar oyuncu gürültüsü sayılmaz", noises.is_empty(), noises)
	await get_tree().create_timer(1.2).timeout
	check("bitince susar", finished.size() == 1 and echoes[0].state == VoiceEcho.State.IDLE
			and not echoes[2].speaker.talking)
	check("papağanda kayıp yok", echoes[2].speaker.lost_blocks == 0, echoes[2].speaker.lost_blocks)

	echoes[0].hear(ids[2], 0.2)   # hiç konuşmamış, yalnızca mırıldanmış oyuncu
	await get_tree().create_timer(0.4).timeout
	check("sözü olmayan için süre 0", started.size() == 2 and started[1] == [ids[2], 0.0], started)
	_talk(talker, 0.4, -28.0, null)
	await get_tree().create_timer(0.2).timeout
	echoes[0].hear(ids[1], 0.6)
	await get_tree().create_timer(0.8).timeout
	check("yeniden konuşur", echoes[2].speaker.talking)
	echoes[0].cancel()
	await get_tree().create_timer(0.1).timeout
	check("örtü atılınca hemen susar", not echoes[2].speaker.talking and echoes[0].state == VoiceEcho.State.IDLE)

	# Soygun sürerken odaya giren arkadaş şatoyu daha kurmadı: onda papağan yok, günlüğe hata yazılmamalı.
	echoes.pop_back().queue_free()
	_talk(talker, 0.4, -28.0, null)
	await get_tree().create_timer(0.2).timeout
	echoes[0].hear(ids[1], 0.6)
	await get_tree().create_timer(0.8).timeout
	check("papağanı daha kurmayan beklenmez, ötekiler duyar", echoes[0].state == VoiceEcho.State.TALKING
			and echoes[1].speaker.talking)
	echoes[0].cancel()
	await get_tree().create_timer(0.1).timeout
	for echo in echoes:
		echo.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check("papağan gidince hafıza silinir", chats[0].memory.last_time(ids[1]) == -1)
	_test_memory()

## Parçanın tamamı duyulur düzeyde mi (sessizlik ya da yarım dolu değil).
func _loud(x: PackedFloat32Array) -> bool:
	var parts := 5
	for part in parts:
		var sum := 0.0
		for i in range(x.size() * part / parts, x.size() * (part + 1) / parts):
			sum += x[i] * x[i]
		if sqrt(sum * parts / maxi(x.size(), 1)) < 0.003:
			return false
	return true

func _test_memory() -> void:
	var memory := VoiceMemory.new()
	memory.listeners = 1
	var packet := VoicePacket.encode(0, 0, 1.0, 1.0, PackedByteArray([1, 2, 3, 4]))
	for t in range(0, 8000, 1000):
		memory.add(5, t, packet)
	memory.forget_old(8000)
	check("hafıza 5 saniyeden eskiyi siler", memory.since(5, 0).size() == 5, memory.since(5, 0).size())
	check("istenen andan sonrası gelir", memory.since(5, 6000).size() == 2)
	memory.forget_old(20000)
	check("susan oyuncunun sözü silinir", memory.last_time(5) == -1)

## Gerçek zamanlı konuşma: mikrofon gibi 10 ms'lik parçalar verir.
func _talk(chat: VoiceChat, seconds: float, level: float, capture: AudioEffectCapture) -> void:
	var samples := stereo(voice(TALK_HZ, seconds, level))
	var start := Time.get_ticks_usec()
	var sent := 0
	var cleared := false
	while sent < samples.size():
		await get_tree().process_frame
		var due := mini(int((Time.get_ticks_usec() - start) * RATE / 1000000.0), samples.size())
		if due - sent >= RATE / 100 or due == samples.size():
			chat.feed(samples.slice(sent, due))
			sent = due
		if capture and not cleared and sent > samples.size() / 2:
			capture.clear_buffer()
			cleared = true
