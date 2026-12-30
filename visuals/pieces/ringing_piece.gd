class_name RingingPiece
extends Node
## Saat vurunca sallanan büyük çan ve titreyen gong. Sesi audio/ çalar, halkaları HazardZones çizer; ikisi de aynı
## sinyalle başlar, vuruşlar bu yüzden üst üste gelir. Susunca sönerek durur.

const TAG := &"clock_gong"
const STRIKE := 1.65          # sn, iki vuruş arası; audio/ ile aynı
const BELL_SWING := 0.30      # rad; çanın ağzı altındakine değmesin diye az
const CLAPPER_SWING := 0.42   # rad, çana göre
const GONG_SWING := 0.13
const GONG_TIME := 0.62       # sn, gongun ileri geri bir gidişi
const WAKE := 0.35            # sn, çanın hızlanması
const REST := 5.0             # sn, sustuktan sonra durması

## 0 duruyor, 1 çalıyor.
var power := 0.0

var _part: Node3D
var _clapper: Node3D
var _ringing := false
var _time := 0.0
var _struck := 0.0      # son vuruştan beri (sn)

## `part`: sallanan parça. `clapper` yalnızca çanda vardır.
func setup(part: Node3D, clapper: Node3D) -> void:
	_part = part
	_clapper = clapper
	# Görüntü oyunu etkilemez: çan sallanırken çarpışması yerinde kalır.
	for body: CollisionObject3D in part.find_children("*", "CollisionObject3D", true, false):
		var place := body.global_transform
		body.top_level = true
		body.global_transform = place
	set_process(false)

func _ready() -> void:
	EventBus.castle_cycle_changed.connect(_on_cycle)

func _on_cycle(tag: StringName, on: bool) -> void:
	if tag != TAG:
		return
	if on and not _ringing:
		_time = 0.0
		_struck = 0.0
		if not _clapper:
			power = 1.0
	_ringing = on
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	_struck += delta
	if _ringing and _struck >= STRIKE:
		_struck -= STRIKE
	power = move_toward(power, 1.0 if _ringing else 0.0, delta / (WAKE if _ringing else REST))
	if _clapper:
		var way := cos(_time * PI / STRIKE) * power
		_part.rotation.x = way * BELL_SWING
		_clapper.rotation.x = way * CLAPPER_SWING
	else:
		_part.rotation.x = -sin(_struck * TAU / GONG_TIME) * exp(-_struck * 1.6) * GONG_SWING * power
	if power == 0.0:
		_part.rotation.x = 0.0
		set_process(false)
