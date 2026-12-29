class_name ClipPlayer
extends RefCounted
## Kısa hareketleri (PoseClip) duruşun üstüne bindirir. Sonra başlayan üstte kalır.

class Playing:
	var clip: PoseClip
	var time := 0.0
	var speed := 1.0
	var weight := 0.0
	var held := false
	var ending := false

var _find: Callable
var _playing: Dictionary[StringName, Playing] = {}

## find: hareketin adından PoseClip döndürür.
func _init(find: Callable) -> void:
	_find = find

## Bir kez oynatır.
func play(clip_name: StringName, speed := 1.0) -> void:
	var item := _start(clip_name, speed)
	item.time = 0.0
	item.held = false

## release() gelene kadar sürdürür. at_once: geçişsiz başlar.
func hold(clip_name: StringName, speed := 1.0, at_once := false) -> void:
	var item := _start(clip_name, speed)
	item.held = true
	if at_once:
		item.weight = 1.0

func release(clip_name: StringName) -> void:
	if clip_name in _playing:
		_playing[clip_name].held = false
		_playing[clip_name].ending = true

## Süren hareketi, ondan sonra başlayanların üstüne alır.
func lift(clip_name: StringName) -> void:
	if clip_name in _playing:
		var item := _playing[clip_name]
		_playing.erase(clip_name)
		_playing[clip_name] = item

## Süren hareketi verilen saniyeye alır; yan yana duranlar böylece aynı anda aynı şeyi yapmaz.
func seek(clip_name: StringName, time: float) -> void:
	if clip_name in _playing:
		_playing[clip_name].time = time

func is_playing(clip_name: StringName) -> bool:
	return clip_name in _playing and not _playing[clip_name].ending

func is_idle() -> bool:
	return _playing.is_empty()

## Hareketin kaçıncı saniyesinde olduğu; oynamıyorsa sonsuz.
func time_of(clip_name: StringName) -> float:
	return _playing[clip_name].time if clip_name in _playing else INF

## Hareketin duruşa ne kadar karıştığı, 0-1.
func weight_of(clip_name: StringName) -> float:
	return smoothstep(0.0, 1.0, _playing[clip_name].weight) if clip_name in _playing else 0.0

func apply(delta: float, pose: PackedVector3Array) -> void:
	for clip_name: StringName in _playing.keys():
		var item := _playing[clip_name]
		var clip := item.clip
		item.time += delta * item.speed
		if not item.held and not clip.loop and item.time >= clip.length - clip.fade * item.speed:
			item.ending = true
		item.weight = move_toward(item.weight, 0.0 if item.ending else 1.0, delta / maxf(clip.fade, 0.001))
		if item.ending and item.weight <= 0.0:
			_playing.erase(clip_name)
			continue
		clip.apply(item.time, pose, smoothstep(0.0, 1.0, item.weight))

func _start(clip_name: StringName, speed: float) -> Playing:
	var item: Playing = _playing.get(clip_name)
	if item == null:
		item = Playing.new()
		item.clip = _find.call(clip_name)
	elif item.ending:
		_playing.erase(clip_name)  # yeniden başlayan en üste geçer
	_playing[clip_name] = item
	item.speed = speed
	item.ending = false
	return item
