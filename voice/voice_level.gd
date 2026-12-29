class_name VoiceLevel
extends RefCounted
## Oyuncunun alışılmış konuşma düzeyini öğrenir, mikrofonu ona göre yükseltir ya da kısar.
## Böylece kısık ya da çok açık mikrofonda da normal konuşan normal, fısıldayan fısıltı, bağıran bağırma sayılır.
##
## Yalnızca ünlülerden öğrenir: titreşimli, süren ve odanın sessizliğinden epey yüksek ses.
## Fısıltı, tuş, nefes, vuruş ve uğultu düzeyi değiştirmez; hoparlörden sızan müzik az değiştirir.
##
## İlk sözlerden çabuk öğrenir, sonra tutar: kedinin yanında uzun süre alçak sesle konuşmak "normal" olmaz.

# Ortalaması VoiceRules.DB_NORMAL olan konuşmada ünlülerin düzeyi (10 gerçek konuşmacının ortalaması)
const LOUD_SHARE := 0.8       # ünlülerin bu kadarı LOUD_DB'den alçaktır
const LOUD_DB := -26.0
const LOW_SHARE := 0.35       # bu kadarı da LOW_DB'den
const LOW_DB := -30.0
const MAX_UP := 18.0          # dB
const MAX_DOWN := 20.0
const STEP := 0.2             # dB / blok; düzey sıçramaz

const LEARN := 200.0          # blok; ilk 15-20 saniyelik söz
const SLOW := 0.002           # dB / blok; öğrenilen düzeltme bundan sonra ancak bu kadar değişir
const SLOW_DOWN := 0.02       # patlayan mikrofonda kedi hep uyanırdı, o yana daha çabuk
const MEMORY := 9000.0        # blok; yaklaşık on dakikalık söz
const DOUBT_MEMORY := 1000.0  # yükseltirken daha kısa: belki odadaki başka bir ses öğrenildi

const LOWEST_DB := VoiceRules.DB_WHISPER - 6.0   # zaten yollanmayacak kadar kısık sesten öğrenilmez
const QUIET_SHARE := 0.2      # odanın sessizliği: son 20 saniyenin sessiz beşte biri
const QUIET_MEMORY := 1000.0
const ABOVE_QUIET_DB := 20.0
const VOICED := 0.6           # iki periyot bu kadar benziyorsa ses titreşimlidir
const RUN := 5                # blok; ünlüler 100 ms'den uzun sürer, tuş sesi sürmez
const FADE := 3.0             # dB / blok; vuruşun sesi bundan hızlı söner

const _THIN := 6              # 24 kHz'ten 4 kHz'e seyreltme
const _MIN_LAG := 10          # 400 Hz
const _MAX_LAG := 52          # 77 Hz

var gain_db := 0.0

var _vowels := Levels.new()
var _all := Levels.new()
var _learned := 0.0                   # dB
var _recent := PackedFloat32Array()   # son iki bloğun seyreltilmişi
var _run := 0                         # süren ünlünün boyu
var _last_level := 0.0

func _init() -> void:
	_recent.resize(VoiceCodec.BLOCK / _THIN * 2)

## Mikrofon değişmiş olabilir: eski düzeyle başlar, yeniden öğrenir.
func relearn() -> void:
	_vowels = Levels.new()
	_all = Levels.new()

## `level`: bloğun `gain_db` uygulanmadan önceki düzeyi (dBFS).
## `own`: ses oyuncunun kendisinden geliyor olabilir (arkadaşının hoparlörden sızan sesi değil).
func hear(block: PackedFloat32Array, level: float, own := true) -> void:
	_all.add(level, QUIET_MEMORY)
	_remember(block)
	var clear := own and level > _last_level - FADE \
			and level > maxf(LOWEST_DB, _all.at(QUIET_SHARE) + ABOVE_QUIET_DB)
	_last_level = level
	_run = mini(_run + 1, RUN + 2) if clear and _is_voiced() else maxi(_run - 2, 0)
	if _run >= RUN:
		_vowels.add(level, DOUBT_MEMORY if _learned > 0.0 else MEMORY)
		_learn()

func _learn() -> void:
	if _vowels.total < LEARN:
		_learned = _nearest(0.0)
		gain_db = move_toward(gain_db, _learned, STEP)
		return
	var belief := minf(_learned, 0.0)
	var wanted := _nearest(belief)
	if wanted < belief:
		_learned = move_toward(belief, wanted, SLOW_DOWN)
	else:
		_learned = move_toward(_learned, wanted, SLOW)
	# Yükseltmeden çabuk vazgeçer: önce odadaki başka bir sesi öğrendiyse ilk sözlerde düzelir.
	gain_db = move_toward(gain_db, clampf(wanted, belief, _learned), STEP)

## Duyulanla çelişmeyen düzeltmelerden `belief`e en yakın olanı. Normal konuşma, duyulanların en yüksek
## beşte biri olabilir (gerisi alçak sestir) ya da en alçak üçte biri (gerisi bağırmadır).
func _nearest(belief: float) -> float:
	var least := LOUD_DB - _vowels.at(LOUD_SHARE)
	var most := maxf(LOW_DB - _vowels.at(LOW_SHARE), least)
	return clampf(clampf(belief, least, most), -MAX_DOWN, MAX_UP)

func _remember(block: PackedFloat32Array) -> void:
	var half := _recent.size() / 2
	for i in half:
		_recent[i] = _recent[i + half]
		var sum := 0.0
		for k in _THIN:
			sum += block[i * _THIN + k]
		_recent[i + half] = sum

## Bir periyot kadar öncesine benzeyen blok titreşimlidir. Benzerlik periyotta tepe yapar;
## tok seslerde tepesi olmadan artar.
func _is_voiced() -> bool:
	var before := _similarity(_MIN_LAG, 2)
	var here := _similarity(_MIN_LAG + 2, 2)
	for lag in range(_MIN_LAG + 4, _MAX_LAG + 1, 2):
		var after := _similarity(lag, 2)
		if here >= before and here > after and here > VOICED - 0.2 \
				and maxf(_similarity(lag - 2, 1), maxf(_similarity(lag - 3, 1), _similarity(lag - 1, 1))) >= VOICED:
			return true
		before = here
		here = after
	return false

## Son bloğun, `lag` kadar öncesiyle benzerliği (-1..1).
func _similarity(lag: int, step: int) -> float:
	var recent := _recent
	var dot := 0.0
	var near := 1e-9
	var far := 1e-9
	for i in range(recent.size() / 2, recent.size(), step):
		var a := recent[i]
		var b := recent[i - lag]
		dot += a * b
		near += a * a
		far += b * b
	return dot / sqrt(near * far)

## Duyulan düzeylerin dağılımı; eskiler yavaşça unutulur.
class Levels:
	const LOWEST := -90

	var total := 0.0
	var _counts := PackedFloat32Array()   # 1 dB aralıklı

	func _init() -> void:
		_counts.resize(-LOWEST + 1)

	## `memory`: ağırlığın üçte birine indiği yaş (blok).
	func add(level: float, memory: float) -> void:
		var keep := 1.0 - 1.0 / memory
		for i in _counts.size():
			_counts[i] *= keep
		_counts[clampi(floori(level) - LOWEST, 0, _counts.size() - 1)] += 1.0
		total = total * keep + 1.0

	## Duyulanların `share` kadarı bu düzeyin altındadır.
	func at(share: float) -> float:
		var left := total * (1.0 - share)
		for i in range(_counts.size() - 1, -1, -1):
			left -= _counts[i]
			if left <= 0.0:
				return LOWEST + i + 0.5
		return LOWEST
