class_name CreatureEar
extends RefCounted
## Bir canlının kulağı: duyduklarını biriktirir, sessizlikte unutur. Duvarlar sesi kesmez.

## VOICE bir saniyelik konuşmayı anlatır ve daha sık gelebilir; pencerenin yalnızca en yükseği sayılır.
## Gürültü sayacı (rules/noise_meter.gd) da böyle sayar.
const VOICE_WINDOW := 0.95

var alert := 0.0

var _voices: Dictionary[int, Vector2] = {}  # oyuncu -> (pencerenin kalan süresi, duyulan en yüksek)

func hear(heard: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if heard <= 0.0:
		return
	if kind != EventBus.NoiseKind.VOICE:
		alert += heard
		return
	var window: Vector2 = _voices.get(peer_id, Vector2(VOICE_WINDOW, 0.0))
	alert += maxf(heard - window.y, 0.0)
	window.y = maxf(window.y, heard)
	_voices[peer_id] = window

func fade(delta: float, rate: float) -> void:
	alert = maxf(alert - rate * delta, 0.0)
	for id: int in _voices.keys():
		_voices[id].x -= delta
		if _voices[id].x <= 0.0:
			_voices.erase(id)

func forget() -> void:
	alert = 0.0
	_voices.clear()
