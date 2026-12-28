class_name VoiceResampler
extends RefCounted
## Mikrofonun hızını (44,1 veya 48 kHz) ses paketinin hızına indirir.

const TAPS := 16
const PHASES := 64

var _step: float
var _kernel := PackedFloat32Array()     # PHASES x TAPS
var _history := PackedFloat32Array()    # önceki bloktan kalan örnekler
var _position := 0.0

func _init(from_rate: float, to_rate: float) -> void:
	_step = from_rate / to_rate
	var cutoff := minf(1.0, to_rate / from_rate) * 0.92
	_kernel.resize(PHASES * TAPS)
	for phase in PHASES:
		var total := 0.0
		for tap in TAPS:
			var x := tap - (TAPS / 2 - 1) - float(phase) / PHASES
			var window := 0.5 + 0.5 * cos(TAU * x / (TAPS + 1))
			var value := window * (1.0 if is_zero_approx(x) else sin(PI * x * cutoff) / (PI * x * cutoff))
			_kernel[phase * TAPS + tap] = value
			total += value
		for tap in TAPS:
			_kernel[phase * TAPS + tap] /= total
	_history.resize(TAPS)

## Girişin uzunluğu serbesttir; artan kısım sonraki çağrıya kalır.
func process(input: PackedFloat32Array) -> PackedFloat32Array:
	var data := _history
	data.append_array(input)
	var out := PackedFloat32Array()
	var last := data.size() - TAPS
	if _position < last:
		out.resize(ceili((last - _position) / _step))
	var kernel := _kernel
	for i in out.size():
		var at := _position + i * _step
		var base := int(at)
		var k := int((at - base) * PHASES) * TAPS
		var sum := 0.0
		for tap in TAPS:
			sum += data[base + tap] * kernel[k + tap]
		out[i] = sum
	_position += out.size() * _step
	var used := mini(int(_position), data.size())
	_history = data.slice(used)
	_position -= used
	return out
