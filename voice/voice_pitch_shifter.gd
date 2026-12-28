class_name VoicePitchShifter
extends RefCounted
## Konuşmanın perdesini hızını değiştirmeden inceltir veya kalınlaştırır.
##
## Gecikme hattı yöntemi: okuma kafası yazma kafasından `ratio` kat hızlı ilerler.
## Aradaki mesafe sınırı aşınca kafa, sesin kendine en çok benzediği noktaya (tam perde
## periyodu kadar uzağa) atlar ve iki kafa kısa bir geçişle karıştırılır.
## Perde 1,0 iken ses hiç işlenmeden, aynı gecikmeyle geçer; boy değişirken çıtırtı olmaz.

const MIN_DELAY_MS := 1.0       # okuma kafası yazmaya bundan fazla yaklaşmaz
const FADE_MS := 6.0            # iki kafa arası geçiş
const MIN_LAG_MS := 2.5         # 400 Hz
const MAX_LAG_MS := 14.0        # 71 Hz, kalın erkek sesinin altı
const MATCH_MS := 10.0          # benzerlik ölçülen parça
const COARSE_HZ := 6000.0       # kaba aramanın örnekleme hızı
const RATIO_GLIDE := 0.25       # her blokta hedefe yaklaşma oranı

var _rate: float
var _coarse_step: int
var _buffer := PackedFloat32Array()
var _mask: int
var _write := 0                 # bugüne kadar yazılan örnek sayısı
var _head: float                # okuma kafasının mutlak konumu
var _old_head := 0.0
var _fade_left := 0
var _fade_len: int
var _min_lag: int
var _max_lag: int
var _match_len: int
var _min_delay: float
var _rest_delay: float
var _ratio := 1.0

func _init(sample_rate := float(VoiceCodec.SAMPLE_RATE)) -> void:
	_rate = sample_rate
	_coarse_step = maxi(1, int(_rate / COARSE_HZ))
	_fade_len = int(FADE_MS * _rate / 1000.0)
	_min_lag = int(MIN_LAG_MS * _rate / 1000.0)
	_max_lag = int(MAX_LAG_MS * _rate / 1000.0)
	_match_len = int(MATCH_MS * _rate / 1000.0)
	_min_delay = MIN_DELAY_MS * _rate / 1000.0
	_rest_delay = _min_delay + _fade_len
	var size := nearest_po2(int(_rate * 0.2))
	_mask = size - 1
	_buffer.resize(size)
	reset()

func reset() -> void:
	_buffer.fill(0.0)
	_write = _buffer.size()
	_head = _write - _rest_delay
	_fade_left = 0

## Hedefe kayarak değil, doğrudan bu perdeyle başlar (papağan gibi perdesi baştan belli sesler).
func start_at(ratio: float) -> void:
	_ratio = ratio

## Şu anki gecikme (saniye).
func latency() -> float:
	return (_write - _head) / _rate

## Sesi yerinde değil, yeni bir dizide döndürür; uzunluk değişmez.
func process(input: PackedFloat32Array, target_ratio: float) -> PackedFloat32Array:
	var n := input.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var ratio_from := _ratio
	_ratio = lerpf(_ratio, target_ratio, RATIO_GLIDE)
	if absf(_ratio - target_ratio) < 0.002:
		_ratio = target_ratio
	var ratio_step := (_ratio - ratio_from) / maxi(n, 1)
	var ratio := ratio_from
	# Geçiş boyunca eski kafa yazmayı geçmesin diye daha erken atlanır.
	var near := _min_delay + _fade_len * maxf(maxf(ratio_from, _ratio) - 1.0, 0.0)
	var far := near + _max_lag + _fade_len
	var buffer := _buffer
	_buffer = PackedFloat32Array()  # kopyalanmadan yazılabilsin
	var mask := _mask
	var head := _head
	var old_head := _old_head
	var write := _write
	var fade_left := _fade_left
	var fade_step := 1.0 / _fade_len
	for i in n:
		buffer[write & mask] = input[i]
		write += 1
		ratio += ratio_step
		if fade_left == 0:
			var delay := write - head
			if delay < near:
				old_head = head
				head -= _best_lag(buffer, int(head), -1)
				fade_left = _fade_len
			elif delay > far:
				old_head = head
				head += _best_lag(buffer, int(head), 1)
				fade_left = _fade_len
		var at := int(head)
		var a := buffer[at & mask]
		var value := a + (buffer[(at + 1) & mask] - a) * (head - at)
		if fade_left > 0:
			at = int(old_head)
			a = buffer[at & mask]
			var old_value := a + (buffer[(at + 1) & mask] - a) * (old_head - at)
			value += (old_value - value) * fade_left * fade_step
			fade_left -= 1
			old_head += ratio
		head += ratio
		out[i] = value
	_buffer = buffer
	_head = head
	_old_head = old_head
	_write = write
	_fade_left = fade_left
	return out

## Kafanın geriye (-1) ya da ileriye (1) kaç örnek atlayacağını bulur.
## Geriye bakan parçalar karşılaştırılır; böylece henüz gelmemiş ses gerekmez.
func _best_lag(buffer: PackedFloat32Array, head: int, direction: int) -> int:
	var best := _search(buffer, head, direction, _min_lag, _max_lag, _coarse_step, _coarse_step)
	return _search(buffer, head, direction, maxi(_min_lag, best - _coarse_step + 1),
			mini(_max_lag, best + _coarse_step - 1), 1, _coarse_step)

func _search(buffer: PackedFloat32Array, head: int, direction: int,
		from: int, to: int, lag_step: int, sample_step: int) -> int:
	var mask := _mask
	var best := from
	var best_score := -INF
	for lag in range(from, to + 1, lag_step):
		var shift := lag * direction
		var dot := 0.0
		var energy := 1e-9
		for k in range(head - _match_len, head, sample_step):
			var b := buffer[(k + shift) & mask]
			dot += buffer[k & mask] * b
			energy += b * b
		var score := dot / sqrt(energy)
		if score > best_score:
			best_score = score
			best = lag
	return best
