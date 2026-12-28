class_name FrameWatch
extends RefCounted
## Kare hızını izler. Birkaç saniye boyunca yavaş kalan makinede `is_slow` bir kez true döner.

const SLOW_FPS := 40.0
const WINDOW := 4.0       # sn, ortalamanın alındığı süre
const SETTLE := 5.0       # sn, şato kurulduktan ya da ayar değiştikten sonra sayılmayan süre
const HITCH := 0.25       # sn, bundan uzun kare takılmadır (yükleme), ortalamaya girmez

var _rest := SETTLE
var _time := 0.0
var _frames := 0

func restart() -> void:
	_rest = SETTLE
	_time = 0.0
	_frames = 0

func is_slow(delta: float) -> bool:
	if delta > HITCH:
		return false
	if _rest > 0.0:
		_rest -= delta
		return false
	_time += delta
	_frames += 1
	if _time < WINDOW:
		return false
	var fps := _frames / _time
	restart()
	return fps < SLOW_FPS
