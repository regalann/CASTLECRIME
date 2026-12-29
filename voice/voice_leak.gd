class_name VoiceLeak
extends RefCounted
## Hoparlörle oynayanın mikrofonu oyunun sesini de duyar: arkadaşının sözü geri gider, kediyi iki kez uyandırır.
##
## Oyun ne çaldığını bilir. Mikrofondaki hızlı iniş çıkışlar çalınan sesinkileri izliyorsa ses sızıyordur.
## O zaman, çalınan ses o düzeydeyken mikrofona en az ne geldiğine bakılır: pek üstüne çıkmayan blok konuşma değildir.
## Kulaklıkta mikrofon çalınan sesi izlemez, hiçbir şey kesilmez.

const NEAR := 2               # blok; ses hoparlörden çıkıp mikrofondan 40-400 ms sonra döner
const FAR := 20               # Bluetooth hoparlör ve televizyon geç çalar
const ROOM := 6               # blok; odada yankılanan ses bu kadar daha sürer

const FOLLOWS := 0.35         # benzerlik; kulaklıkta iki kişi birden konuşurken en çok bu kadar olur
const FOLLOWS_NOT := 0.2
const FOLLOW_ENOUGH := 250.0  # blok; çalınan 5 sn ses
const FOLLOW_MEMORY := 1000.0
const LOUD_DB := -50.0        # oyundan çıkan bundan kısık seste iz aranmaz
const SLOWNESS := 0.08        # hızlı iniş çıkış, son çeyrek saniyenin ortalamasından ayrılıştır

const QUIET_SHARE := 0.2      # mikrofona en az gelen: blokların en alçak beşte biri; kimse sürekli konuşmaz
const MARGIN_DB := 9.0        # sızan sesin en alçak beşte biriyle yüksek anları arası
const RISE_DB := 8.0          # sızıntı, mikrofonun sessizliğini en az bu kadar yükseltir
const MEMORY := 500.0         # blok
const ENOUGH := 50.0          # blok; bundan az duyulan düzeye bakılmaz
const LEARN_EVERY := 25       # blok

const LOWEST_DB := -60.0      # oyundan çıkan bundan kısık ses sessizliktir
const STEP_DB := 6.0
const STEPS := 11

var leaking := false
var delay := 0                # blok; çalınan ses mikrofona bu kadar sonra gelir

var _played := PackedFloat32Array()   # son blokların çalınan ses düzeyi, eskiden yeniye
var _now := -200.0
var _used := true
var _count := 0

var _swing := PackedFloat32Array()    # _played'in hızlı iniş çıkışı
var _mic_mean := -60.0
var _played_mean := -60.0
var _cross := PackedFloat32Array()    # gecikme başına
var _mic_power := PackedFloat32Array()
var _played_power := PackedFloat32Array()
var _weight := PackedFloat32Array()

var _heard: Array[VoiceLevel.Levels] = []   # çalınan sesin her basamağında mikrofonun düzeyleri
var _limit := PackedFloat32Array()          # basamak başına: sızan ses en çok bu kadardır

func _init() -> void:
	reset()

func reset() -> void:
	leaking = false
	_played.resize(FAR + ROOM + 1)
	_played.fill(-200.0)
	_swing.resize(FAR + ROOM + 1)
	_swing.fill(0.0)
	for values: PackedFloat32Array in [_cross, _mic_power, _played_power, _weight]:
		values.resize(FAR + 1)
		values.fill(0.0)
	_forget_levels()

func _forget_levels() -> void:
	_heard.clear()
	for i in STEPS:
		_heard.append(VoiceLevel.Levels.new())
	_limit.resize(STEPS)
	_limit.fill(-INF)

## Oyunun o an çaldığı sesin tepesi (dBFS); her karede çağrılır.
func play(peak_db: float) -> void:
	_now = peak_db if _used else maxf(_now, peak_db)
	_used = false

## Mikrofonun bu bloğu yalnızca oyunun hoparlörden sızan sesi mi?
func covers(level: float) -> bool:
	_used = true
	_remember(level)
	_count += 1
	if _count % LEARN_EVERY == 0:
		_learn()
	if not leaking:
		return false
	var last := FAR + ROOM
	var lowest := INF             # mikrofonda şu an duyulan ses çalınırken
	for i in range(last - delay - 3, last - delay + 3):
		lowest = minf(lowest, _played[i])
	var highest := -INF
	for i in range(last - delay - ROOM, last - delay + 3):
		highest = maxf(highest, _played[i])
	var step := _step(lowest)
	var top := _step(highest)
	if step > 0 or top == 0:
		_heard[step].add(level, MEMORY)
	return level < _limit[top]

func _step(db: float) -> int:
	return 0 if db < LOWEST_DB else mini(1 + int((db - LOWEST_DB) / STEP_DB), STEPS - 1)

func _remember(level: float) -> void:
	var last := FAR + ROOM
	for i in last:
		_played[i] = _played[i + 1]
		_swing[i] = _swing[i + 1]
	_played[last] = _now
	var mic := maxf(level, -70.0)
	var played := maxf(_now, LOWEST_DB)
	_mic_mean = lerpf(_mic_mean, mic, SLOWNESS)
	_played_mean = lerpf(_played_mean, played, SLOWNESS)
	_swing[last] = played - _played_mean
	var swing := mic - _mic_mean
	const KEEP := 1.0 - 1.0 / FOLLOW_MEMORY
	for late in range(NEAR, FAR + 1):
		if _played[last - late] < LOUD_DB:
			continue
		var then := _swing[last - late]
		_cross[late] = _cross[late] * KEEP + swing * then
		_mic_power[late] = _mic_power[late] * KEEP + swing * swing
		_played_power[late] = _played_power[late] * KEEP + then * then
		_weight[late] = _weight[late] * KEEP + 1.0

func _learn() -> void:
	var likeness := 0.0
	var best := 0
	for late in range(NEAR, FAR + 1):
		var here := _cross[late] / sqrt(_mic_power[late] * _played_power[late] + 1.0)
		if _weight[late] >= FOLLOW_ENOUGH and here > likeness:
			likeness = here
			best = late
	leaking = likeness > (FOLLOWS_NOT if leaking else FOLLOWS)
	if not leaking:
		return
	if absi(best - delay) > 1:
		delay = best
		_forget_levels()

	var levels := PackedFloat32Array()
	for heard in _heard:
		levels.append(heard.at(QUIET_SHARE) if heard.total >= ENOUGH else INF)
	var quietest := levels[0]
	for step in range(1, STEPS):
		# Çalınan ses 6 dB yükselince sızan da en çok 6 dB yükselir.
		var leak := INF
		for other in range(1, STEPS):
			leak = minf(leak, levels[other] + maxf(step - other, 0.0) * STEP_DB)
		var rises := leak < INF and quietest < INF and leak > quietest + RISE_DB
		_limit[step] = leak + MARGIN_DB if rises else -INF
		quietest = minf(quietest, levels[step])
