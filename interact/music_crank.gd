class_name MusicCrank
extends HeldSwitch
## Müzik kutusunun kolu: tutuldukça müzik sürer, askerler kıpırdayanı aramaz.

const MODEL := "res://assets/obstacles/music_box.glb"
const BACK := 0.6                          # m, modelin ortası duvardan bu kadar önde
const KNOB := Vector3(1.3, 0.0, 0.0)       # topuz, modelin ortasına göre

var _crank: Node3D
var _dancer: Node3D

func _ready() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.position = Vector3(0.0, -CastleTuning.HIGH_REACH, BACK)
	add_child(model)
	_crank = model.find_child("crank", true, false)
	_dancer = model.find_child("dancer", true, false)

func grip() -> Vector3:
	return global_transform * (KNOB + Vector3(0.0, 0.0, BACK))

func announce(on: bool) -> void:
	super(on)
	EventBus.castle_cycle_hold_requested.emit(marker.tag, on)

func on_state_changed(sudden: bool) -> void:
	if not sudden and holder():
		hub.play(&"obstacle/lever", grip())

func _process(delta: float) -> void:
	if holder():
		_crank.rotation.x = wrapf(_crank.rotation.x + delta * 3.0, -PI, PI)
	if holder() or not hub.obstacles.is_cycle_on(marker.tag):  # müzik çalıyor
		_dancer.rotation.y += delta * 2.0
