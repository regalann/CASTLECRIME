class_name FinaleStage
extends Node3D
## Son sahnelerin ortak yanı: kendi göğü, kamerası ve süresi. Baştaki kısa filmden sonra sahne, sonuç ekranının
## arkasında sakince sürer. Her makine kendi sahnesini oynatır, ağdan bir şey geçmez.

## Sesi olan bir an; sesleri `Finale.SOUNDS` içindedir.
signal cue(what: StringName)

## Sahneye çıkan bir hırsız.
class Actor:
	var slot := 0              # renk ve şapka
	var tall := Tuning.HEIGHT_BASE
	## Soygun biterken kamyonetten uzakta kalan; arkasından koşar.
	var late := false

	static func make(p_slot: int, p_tall: float, p_late := false) -> Actor:
		var actor := Actor.new()
		actor.slot = p_slot
		actor.tall = p_tall
		actor.late = p_late
		return actor

var air := CastleAir.new()
var camera := Camera3D.new()
## Ekranda görünen an (sn).
var time := 0.0

var _clock := 0.0          # sn, son fizik adımı; ekran onun en çok bir adım gerisindedir

func _init() -> void:
	add_child(air)
	add_child(camera)

func setup(_layout: LevelLayout, _theme: CastleTheme, _crew: Array[Actor]) -> void:
	pass

## Baştaki filmin süresi (sn).
func length() -> float:
	return 0.0

## Filmin sonuna atlar: kalan adımlar görüntüsüz oynatılır.
func skip() -> void:
	if time >= length():
		return
	var tick := 1.0 / Engine.physics_ticks_per_second
	while _clock < length() + tick:
		_physics_process(tick)
	time = length()
	# Arada kalan olaylar sessizce yerini bulsun.
	set_block_signals(true)
	for i in 3:
		_play(tick)
	set_block_signals(false)

func _physics_process(delta: float) -> void:
	_clock += delta
	_step(delta)

func _process(delta: float) -> void:
	time = maxf(_clock - (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second, time)
	_play(delta)

## Bir fizik adımı: gövdeler yer değiştirir.
func _step(_delta: float) -> void:
	pass

## Bir çizim karesi: hareketler, efektler ve kamera.
func _play(_delta: float) -> void:
	pass
