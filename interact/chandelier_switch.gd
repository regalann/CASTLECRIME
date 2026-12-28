class_name ChandelierSwitch
extends TimedSwitch
## Avizeyi yakan kol. Hayalet yanan avizenin odasına giremez.

const REACH := 13.0   # m, ışığın menzili

var lamp_marker: LevelMarker
var _flames: Node3D
var _lamp := OmniLight3D.new()

func _ready() -> void:
	seconds = CastleTuning.GHOST_LIGHT_TIME
	var bar := CoopLatch.make_bar()
	add_child(bar)
	setup_lever(bar, Vector3.BACK)
	if lamp_marker == null:
		return
	if lamp_marker.model:
		_flames = lamp_marker.model.find_child("flames", true, false)
	_lamp.omni_range = REACH
	_lamp.light_energy = 3.0
	_lamp.light_color = Color(1.0, 0.82, 0.55)
	add_child(_lamp)
	_light(false)

func place_lamp() -> void:
	if lamp_marker:
		_lamp.global_position = lamp_marker.global_position

func on_state_changed(sudden: bool) -> void:
	super(sudden)
	_light(state == ON)

func _light(on: bool) -> void:
	_lamp.visible = on
	if _flames:
		_flames.visible = on
