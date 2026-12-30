class_name NoiseMeter
extends RefCounted
## Şato sahibini uyandıran sayaç. Dolunca kilitlenir, doze() veya reset() çağrılana kadar dolu kalır.

## VOICE şiddeti bir saniyelik konuşmayı anlatır (Tuning). Daha sık gelen ölçümler toplanmaz,
## pencerenin en yükseği sayılır. Saniyede bir gelen ölçüm biraz erken gelse de kaçmasın diye 1'den az.
const VOICE_WINDOW := 0.95

var value := 0.0
## Sahip bu gece kaç kez uyandırıldı. Uykusu hafifledikçe aynı gürültü sayacı daha hızlı doldurur.
var wakings := 0
## Oyundaki kişi sayısı; sayaç küçük ekipte daha yavaş iner.
var players := Tuning.MAX_PLAYERS

var _pending := 0.0
var _voice: Dictionary[int, Dictionary] = {}


func is_full() -> bool:
	return value >= Tuning.METER_MAX


func add(loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if is_full() or loudness <= 0.0:
		return
	loudness *= NoiseRules.light_sleep(wakings)
	if kind != EventBus.NoiseKind.VOICE:
		_pending += loudness
		return
	if not _voice.has(peer_id):
		_voice[peer_id] = { "left": VOICE_WINDOW, "peak": 0.0 }
	var window := _voice[peer_id]
	var peak: float = window.peak
	_pending += maxf(loudness - peak, 0.0)
	window.peak = maxf(loudness, peak)


## Biriken gürültüyü işler. Sayaç bu adımda dolduysa true döner.
func tick(delta: float) -> bool:
	for peer_id: int in _voice.keys():
		_voice[peer_id].left -= delta
		if _voice[peer_id].left <= 0.0:
			_voice.erase(peer_id)
	if is_full():
		return false
	value = NoiseRules.meter_after(value, _pending, delta, players)
	_pending = 0.0
	return is_full()


## Sahip gürültüden başka bir şeyle uyandı.
func fill() -> void:
	value = Tuning.METER_MAX


## Uyandırılan sahip yatağına döndü: sayaç boşalır ama uykusu artık daha hafiftir.
func doze() -> void:
	_empty()
	wakings += 1


## Yeni gece. Şatosu daha önce soyulan sahip derin uyumaz, `first_wakings` 0'dan büyük olur.
func reset(first_wakings := 0) -> void:
	_empty()
	wakings = first_wakings


func _empty() -> void:
	value = 0.0
	_pending = 0.0
	_voice.clear()
