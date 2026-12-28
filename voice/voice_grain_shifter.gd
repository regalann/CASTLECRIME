class_name VoiceGrainShifter
extends RefCounted
## Sesin perdesini ve ağız boşluğunun boyunu (formantları) ayrı ayrı değiştirir.
##
## Dev ve cüce sesleri içindir. Perdeyle formantlar birlikte çok kayarsa ünlüler
## birbirine karışır ve söz anlaşılmaz; burada perde istenen kadar iner ya da çıkar,
## formantlar anlaşılır aralıkta kalır.
##
## Yöntem (PSOLA): ses, perde periyotlarının başına konan işaretlerden iki periyotluk
## parçalara ayrılır. Her parça `formant` hızıyla okunur, parçalar `pitch` oranına göre
## sıklaştırılıp seyreltilerek üst üste eklenir. Ötümsüz seslerde (s, ş, f) parçalar
## boşluksuz dizilir; orada yalnızca formant değişir.

const MIN_LAG_MS := 2.5         # 400 Hz
const MAX_LAG_MS := 14.0        # 71 Hz
const MATCH_MS := 7.5           # benzerlik ölçülen parça
const MATCH_STEP := 3
const SEARCH_EVERY_MS := 10.0   # ötümsüz seste perde bu sıklıkla aranır
const UNVOICED_MS := 5.0        # ötümsüz seste işaret aralığı
const VOICED_SCORE := 0.5       # iki periyot bu kadar benziyorsa ses ötümlüdür
const SHORTER_SCORE := 0.9      # yarı ya da üçte bir periyot bu kadar iyiyse o seçilir
const SHORTER_WHILE_FOLLOWING := 0.95
const MIN_POWER := 1e-7         # -70 dB altı sessizliktir, perde aranmaz
const MARGIN := 4.0             # örnek; ara değer ve yuvarlama payı
const KEEP_MARKS := 16

var _rate: float
var _mask: int
var _in := PackedFloat32Array()
var _out := PackedFloat32Array()
var _pos := 0                       # bugüne kadar işlenen örnek sayısı
var _marks := PackedFloat64Array()  # perde işaretleri, mutlak konum
var _periods := PackedFloat32Array()  # işaretten sonrakine uzaklık; son işaretinki henüz bilinmez
var _voiced := PackedByteArray()
var _at := 0                        # son parçanın kullandığı işaret
var _period := 0.0                  # izlenen periyot; 0 ise ses ötümsüz
var _next_search := 0.0
var _next_grain := 0.0              # sıradaki parçanın çıkıştaki merkezi
var _last_half := 0.0               # önceki parçanın sağ yarı genişliği
var _delay := 0.0
var _min_lag: int
var _max_lag: int
var _match_len: int
var _unvoiced_len: float
var _score := 0.0                   # son aramanın benzerliği
var _warm := false

func _init(sample_rate := float(VoiceCodec.SAMPLE_RATE)) -> void:
	_rate = sample_rate
	_min_lag = int(MIN_LAG_MS * _rate / 1000.0)
	_max_lag = int(MAX_LAG_MS * _rate / 1000.0)
	_match_len = int(MATCH_MS * _rate / 1000.0)
	_unvoiced_len = UNVOICED_MS * _rate / 1000.0
	var size := nearest_po2(int(_rate * 0.2))
	_mask = size - 1
	_in.resize(size)
	_out.resize(size)
	reset()

func reset() -> void:
	_in.fill(0.0)
	_pos = _in.size()
	rest()

## Kullanılmadığı sürede çağrılır; bir sonraki `process` işaretleri baştan kurar.
func rest() -> void:
	_warm = false

## Şu anki gecikme (saniye).
func latency() -> float:
	return _delay / _rate

## Geçmişteki sesi yükler; öteki yöntemden buna geçilirken ses kesilmesin diye.
func load_history(samples: PackedFloat32Array) -> void:
	for value in samples:
		_in[_pos & _mask] = value
		_pos += 1
	rest()

## En son işlenen `count` örnek (ham ses).
func history(count: int) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		samples[i] = _in[(_pos - count + i) & _mask]
	return samples

## Uzunluk değişmez. `pitch` perde oranı, `formant` ağız boşluğu oranıdır (1,0 doğal).
func process(input: PackedFloat32Array, pitch: float, formant: float) -> PackedFloat32Array:
	var n := input.size()
	var mask := _mask
	var pos := _pos
	# Parça en çok bir periyot ileriye bakar ve çıkışta 1/formant kat uzar.
	_delay = _max_lag / formant + _max_lag + MARGIN
	if not _warm:
		_start()
	var buffer := _in
	_in = PackedFloat32Array()  # kopyalanmadan yazılabilsin
	for i in n:
		buffer[(pos + i) & mask] = input[i]
	_in = buffer
	var end := pos + n
	_extend_marks(end)

	var spread := pitch / formant
	var voiced_gain := 1.0 / sqrt(minf(spread, 1.0))  # seyrelen parçaların gücünü dengeler
	while _next_grain - _last_half < end:
		var source := _next_grain - _delay
		while _at + 2 < _marks.size() and _marks[_at + 1] <= source:
			_at += 1
		var half := minf(_periods[_at], _max_lag) / formant
		if _voiced[_at] == 1:
			_add_grain(_next_grain, _marks[_at], _last_half, half, formant, voiced_gain)
			_next_grain += half / spread
		else:
			_add_grain(_next_grain, _marks[_at], _last_half, half, formant, 1.0)
			_next_grain += half
		_last_half = half
	if _at > KEEP_MARKS * 4:
		var drop := _at - KEEP_MARKS
		_marks = _marks.slice(drop)
		_periods = _periods.slice(drop)
		_voiced = _voiced.slice(drop)
		_at -= drop

	var result := PackedFloat32Array()
	result.resize(n)
	var out := _out
	_out = PackedFloat32Array()
	for i in n:
		var k := (pos + i) & mask
		result[i] = out[k]
		out[k] = 0.0
	_out = out
	_pos = end
	return result

func _start() -> void:
	_warm = true
	_out.fill(0.0)
	_marks = PackedFloat64Array([_pos - _delay - 2.0 * _max_lag])
	_periods = PackedFloat32Array([0.0])
	_voiced = PackedByteArray([0])
	_at = 0
	_period = 0.0
	_next_search = 0.0
	_next_grain = _pos
	_last_half = 0.0

## Bir parçayı Hann penceresiyle çıkışa ekler. Sol yarı önceki parçanın sağ yarısı kadar
## geniştir; böylece boşluksuz dizilen parçalar sesi eksiksiz geri verir.
func _add_grain(center: float, mark: float, left: float, right: float, speed: float, gain: float) -> void:
	var buffer := _in
	var out := _out
	_out = PackedFloat32Array()
	var mask := _mask
	var left_step := PI / maxf(left, 1e-6)
	var right_step := PI / right
	for i in range(maxi(ceili(center - left), _pos), floori(center + right) + 1):
		var d := i - center
		var weight := (0.5 + 0.5 * cos(d * (left_step if d < 0.0 else right_step))) * gain
		var from := mark + d * speed
		var at := int(from)
		var a := buffer[at & mask]
		out[i & mask] += (a + (buffer[(at + 1) & mask] - a) * (from - at)) * weight
	_out = out

## Eldeki sesin yettiği yere kadar yeni perde işaretleri koyar.
func _extend_marks(end: int) -> void:
	var buffer := _in
	while true:
		var last := _marks.size() - 1
		var mark := _marks[last]
		var at := roundi(mark)
		if at + _max_lag + 2 > end:
			return
		var lag := 0.0
		if _power(buffer, at) >= MIN_POWER:
			if _period > 0.0:
				lag = _follow(buffer, at, roundi(_period))
			if lag == 0.0 and mark >= _next_search:
				_next_search = mark + SEARCH_EVERY_MS * _rate / 1000.0
				lag = _find(buffer, at)
				if lag > 0.0 and _period == 0.0:
					# Ötümlü ses başladı: işareti periyodun en güçlü yerine taşı.
					_period = lag
					_next_search = 0.0
					var peak := _peak(buffer, at, roundi(lag))
					if peak > at:
						_marks[last] = peak
						if last > 0:
							_periods[last - 1] = peak - _marks[last - 1]
						continue
		_period = lag
		var voiced := lag > 0.0
		if not voiced:
			lag = _unvoiced_len
		_periods[last] = lag
		_voiced[last] = 1 if voiced else 0
		_marks.append(mark + lag)
		_periods.append(0.0)
		_voiced.append(0)

## Bilinen periyodun yakınında en benzer gecikmeyi arar. Bulamazsa 0 döner.
## Karşılaştırılan parça tam bir periyot uzunluğundadır; böylece ölçüm iki yana eşit bakar
## ve periyot örnekten ince, kaymasız bulunur.
func _follow(buffer: PackedFloat32Array, at: int, guess: int) -> float:
	guess = clampi(guess, _min_lag + 1, _max_lag - 1)
	var length := guess
	var mid := _similarity(buffer, at, guess, MATCH_STEP, length)
	var low := _similarity(buffer, at, guess - 1, MATCH_STEP, length)
	var high := _similarity(buffer, at, guess + 1, MATCH_STEP, length)
	var limit := maxi(2, guess / 8)
	var moved := 0
	while moved < limit and guess + 1 < _max_lag and high > mid:
		guess += 1
		low = mid
		mid = high
		high = _similarity(buffer, at, guess + 1, MATCH_STEP, length)
		moved += 1
	while moved < limit and guess - 1 > _min_lag and low > mid:
		guess -= 1
		high = mid
		mid = low
		low = _similarity(buffer, at, guess - 1, MATCH_STEP, length)
		moved += 1
	if mid < VOICED_SCORE or low > mid or high > mid:
		return 0.0
	# İki ya da üç periyoda takılı kalındıysa tek periyoda dön.
	for part: int in [3, 2]:
		var shorter := guess / part
		if shorter > _min_lag + 2 and _similarity(buffer, at, shorter) >= mid * SHORTER_WHILE_FOLLOWING:
			shorter = _refine(buffer, at, shorter, 2)
			if shorter > _min_lag and shorter < _max_lag:
				return _peak_lag(buffer, at, shorter)
	_score = mid
	return guess + _vertex(low, mid, high)

## Tepe noktasının örnekten ince yeri. Tepe değilse (benzerlik hâlâ artıyorsa) ya da ses
## ötümlü değilse 0 döner.
func _peak_lag(buffer: PackedFloat32Array, at: int, lag: int) -> float:
	var mid := _similarity(buffer, at, lag, MATCH_STEP, lag)
	var low := _similarity(buffer, at, lag - 1, MATCH_STEP, lag)
	var high := _similarity(buffer, at, lag + 1, MATCH_STEP, lag)
	if mid < VOICED_SCORE or low > mid or high > mid:
		return 0.0
	_score = mid
	return lag + _vertex(low, mid, high)

## Bütün aralıkta perde arar. Ötümlü değilse 0 döner.
func _find(buffer: PackedFloat32Array, at: int) -> float:
	var best := 0
	var top := -INF
	for lag in range(_min_lag, _max_lag + 1, 6):
		var score := _similarity(buffer, at, lag, 8)
		if score > top:
			top = score
			best = lag
	if top < VOICED_SCORE * 0.5:
		return 0.0
	best = _refine(buffer, at, best, 5)
	top = _score
	if top < VOICED_SCORE:
		return 0.0
	# İki ya da üç periyot yerine tek periyot seçilsin.
	for part: int in [3, 2]:
		if best / part < _min_lag + 2:
			continue
		var shorter := _refine(buffer, at, best / part, 2)
		if _score >= top * SHORTER_SCORE:
			best = shorter
			top = _score
			break
	# Aralığın ucundaki değer gerçek bir periyot değildir (benzerlik orada hâlâ artıyordur).
	return _peak_lag(buffer, at, clampi(best, _min_lag + 1, _max_lag - 1))

## `around` çevresindeki en benzer gecikme; benzerliği `_score` içinde bırakır.
func _refine(buffer: PackedFloat32Array, at: int, around: int, reach: int) -> int:
	var best := around
	_score = -INF
	for lag in range(maxi(_min_lag, around - reach), mini(_max_lag, around + reach) + 1):
		var score := _similarity(buffer, at, lag)
		if score > _score:
			_score = score
			best = lag
	return best

## İşaretten önceki parçanın, `lag` kadar sonrasındaki parçayla benzerliği (-1..1).
## `length` verilmezse MATCH_MS kadar parça karşılaştırılır.
func _similarity(buffer: PackedFloat32Array, at: int, lag: int, step := MATCH_STEP, length := 0) -> float:
	var mask := _mask
	var dot := 0.0
	var near := 1e-12
	var far := 1e-12
	for k in range(at - (length if length > 0 else _match_len), at, step):
		var a := buffer[k & mask]
		var b := buffer[(k + lag) & mask]
		dot += a * b
		near += a * a
		far += b * b
	return dot / sqrt(near * far)

func _power(buffer: PackedFloat32Array, at: int) -> float:
	var mask := _mask
	var sum := 0.0
	for k in range(at - _match_len, at, MATCH_STEP * 2):
		var a := buffer[k & mask]
		sum += a * a
	return sum * MATCH_STEP * 2 / _match_len

## Üç noktadan geçen parabolün tepesi (-0,5..0,5); periyodu örnekten ince ölçer.
func _vertex(low: float, mid: float, high: float) -> float:
	var bend := low - 2.0 * mid + high
	if bend >= 0.0:
		return 0.0
	return clampf(0.5 * (low - high) / bend, -0.5, 0.5)

## İşaretten sonraki bir periyot içinde sesin en güçlü olduğu yer.
func _peak(buffer: PackedFloat32Array, at: int, period: int) -> int:
	var mask := _mask
	var best := at
	var top := 0.0
	for k in range(at, at + period):
		var value := absf(buffer[k & mask])
		if value > top:
			top = value
			best = k
	return best
