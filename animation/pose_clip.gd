class_name PoseClip
extends RefCounted
## Duruş anahtarlarından oluşan kısa hareket. Yalnızca yazdığı kanalları değiştirir;
## geri kalanı (örneğin yürüyen ayaklar) altındaki hareketten gelir.

var length: float
var loop: bool
## Girişte ve çıkışta alttaki harekete karışma süresi (sn).
var fade := 0.15

var _times: Dictionary[int, PackedFloat32Array] = {}
var _values: Dictionary[int, PackedVector3Array] = {}

func _init(seconds: float, loops := false) -> void:
	length = seconds
	loop = loops

## Anahtarlar zaman sırasıyla eklenir. channels: {HumanPose kanalı: Vector3}
func key(time: float, channels: Dictionary) -> PoseClip:
	var all := HumanPose.expand(channels)
	for channel: int in all:
		if channel not in _times:
			_times[channel] = PackedFloat32Array()
			_values[channel] = PackedVector3Array()
		_times[channel].append(time)
		_values[channel].append(all[channel])
	return self

func with_fade(seconds: float) -> PoseClip:
	fade = seconds
	return self

func channels() -> Array[int]:
	return _times.keys()

func apply(time: float, pose: PackedVector3Array, weight: float) -> void:
	if weight <= 0.0:
		return
	var at := fposmod(time, length) if loop else clampf(time, 0.0, length)
	for channel in _times:
		pose[channel] = pose[channel].lerp(_sample(_times[channel], _values[channel], at), weight)

## Anahtarlar arasında kübik geçiş; hareket anahtarda durmaz, hafifçe taşar.
func _sample(times: PackedFloat32Array, values: PackedVector3Array, at: float) -> Vector3:
	var last := times.size() - 1
	var next := times.bsearch(at)
	if last == 0:
		return values[0]
	if loop:
		return _sample_loop(times, values, at, next)
	if next == 0:
		return values[0]
	if next > last:
		return values[last]
	var a := next - 1
	var before := maxi(a - 1, 0)
	var after := mini(next + 1, last)
	var span := times[next] - times[a]
	return values[a].cubic_interpolate_in_time(values[next], values[before], values[after],
			(at - times[a]) / span, span,
			minf(times[before] - times[a], -0.001), maxf(times[after] - times[a], span + 0.001))

func _sample_loop(times: PackedFloat32Array, values: PackedVector3Array, at: float, next: int) -> Vector3:
	var n := times.size()
	var a := posmod(next - 1, n)
	var b := next % n
	var span := fposmod(times[b] - times[a], length)
	if span < 0.0001:
		return values[a]
	var before := posmod(a - 1, n)
	var after := (b + 1) % n
	var back := fposmod(times[a] - times[before], length)
	var ahead := fposmod(times[after] - times[b], length)
	return values[a].cubic_interpolate_in_time(values[b], values[before], values[after],
			fposmod(at - times[a], length) / span, span,
			-maxf(back, 0.001), span + maxf(ahead, 0.001))
