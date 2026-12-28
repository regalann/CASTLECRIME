class_name Springs
extends RefCounted
## Bir dizi değeri hedefine lastik gibi götürür. "Sakin hareket" ayarında sekmeden yaklaşır.

const _STEP := 1.0 / 120.0

var value := PackedFloat32Array()
var goal := PackedFloat32Array()
var stiffness := 230.0
var damping := 14.0

var _speed := PackedFloat32Array()


func _init(count := 0, at := 0.0) -> void:
	reset(count, at)


func reset(count: int, at := 0.0) -> void:
	value.resize(count)
	goal.resize(count)
	_speed.resize(count)
	value.fill(at)
	goal.fill(at)
	_speed.fill(0.0)


## Hareket sürüyorsa true.
func step(delta: float) -> bool:
	var moving := false
	var steps := ceili(minf(delta, 0.1) / _STEP)
	for i in value.size():
		if value[i] == goal[i] and _speed[i] == 0.0:
			continue
		moving = true
		if UiSettings.reduce_motion:
			value[i] = lerpf(value[i], goal[i], 1.0 - exp(-14.0 * delta))
			_speed[i] = 0.0
		else:
			# Sıradaki harf biraz daha ağırdır; kelime dalga gibi uzar.
			var pull := stiffness / (1.0 + 0.12 * (i % 8))
			for s in steps:
				_speed[i] += ((goal[i] - value[i]) * pull - _speed[i] * damping) * _STEP
				value[i] += _speed[i] * _STEP
		if absf(goal[i] - value[i]) < 0.05 and absf(_speed[i]) < 0.5:
			value[i] = goal[i]
			_speed[i] = 0.0
	return moving
