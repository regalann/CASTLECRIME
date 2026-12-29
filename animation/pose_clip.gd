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
var _slopes: Dictionary[int, PackedVector3Array] = {}   # ilk oynatışta hesaplanır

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

## Hareket boyunca değişmeyen kanallar; key() ile yazılmış olanlara dokunmaz.
func with(channels_too: Dictionary) -> PoseClip:
	var all := HumanPose.expand(channels_too)
	for channel: int in all:
		if channel not in _times:
			_times[channel] = PackedFloat32Array([0.0])
			_values[channel] = PackedVector3Array([all[channel]])
	return self

## Sağı solu yer değişmiş hâli.
func mirrored() -> PoseClip:
	var out := PoseClip.new(length, loop).with_fade(fade)
	for channel in _times:
		var other := HumanPose.other_side(channel)
		out._times[other] = _times[channel].duplicate()
		out._values[other] = PackedVector3Array()
		for value in _values[channel]:
			out._values[other].append(value * HumanPose.MIRROR.get(channel, Vector3.ONE))
	return out

func channels() -> Array[int]:
	return _times.keys()

func apply(time: float, pose: PackedVector3Array, weight: float) -> void:
	if weight <= 0.0:
		return
	var at := fposmod(time, length) if loop else clampf(time, 0.0, length)
	for channel in _times:
		pose[channel] = pose[channel].lerp(_sample(channel, at), weight)

## Anahtarlar arasında kübik geçiş; hareket anahtarda durmaz, hafifçe taşar.
func _sample(channel: int, at: float) -> Vector3:
	var times := _times[channel]
	var values := _values[channel]
	var last := times.size() - 1
	if last == 0:
		return values[0]
	var next := times.bsearch(at)
	if not loop and next == 0:
		return values[0]
	if not loop and next > last:
		return values[last]
	var a := posmod(next - 1, last + 1)
	var b := next % (last + 1)
	var span := _span(times, a, b)
	if channel not in _slopes:
		_slopes[channel] = _make_slopes(times, values)
	var slopes := _slopes[channel]
	var t := clampf(fposmod(at - times[a], length) / span, 0.0, 1.0) if loop else (at - times[a]) / span
	var t2 := t * t
	var t3 := t2 * t
	return values[a] * (2.0 * t3 - 3.0 * t2 + 1.0) + values[b] * (3.0 * t2 - 2.0 * t3) \
			+ (slopes[a] * (t3 - 2.0 * t2 + t) + slopes[b] * (t3 - t2)) * span

func _span(times: PackedFloat32Array, a: int, b: int) -> float:
	return maxf(fposmod(times[b] - times[a], length) if loop else times[b] - times[a], 0.0001)

## Her anahtardaki hız. Hızlı bir geçişten sonra bekleyen hareket, hızını beklemeye taşıyıp savrulmasın diye
## iki yandaki geçişin yavaş olanına göre sınırlanır.
func _make_slopes(times: PackedFloat32Array, values: PackedVector3Array) -> PackedVector3Array:
	var n := times.size()
	var out := PackedVector3Array()
	out.resize(n)
	for i in n:
		if not loop and (i == 0 or i == n - 1):
			continue
		var before := posmod(i - 1, n)
		var after := (i + 1) % n
		var back := _span(times, before, i)
		var ahead := _span(times, i, after)
		var came := (values[i] - values[before]) / back
		var goes := (values[after] - values[i]) / ahead
		var slope := (came * ahead + goes * back) / (back + ahead)
		var most := came.abs().min(goes.abs()) * 3.0 + came.abs().max(goes.abs()) * 0.12
		out[i] = slope.clamp(-most, most)
	return out
