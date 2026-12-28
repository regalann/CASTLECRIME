class_name VentLever
extends TimedSwitch
## Sisi bir süre dağıtan havalandırma kolu.

const MODEL := "res://assets/obstacles/vent_lever.glb"

var _fan: Node3D

func _ready() -> void:
	seconds = CastleTuning.FOG_CLEAR_TIME
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.position.y = -CastleTuning.HIGH_REACH
	add_child(model)
	_fan = model.find_child("fan", true, false)
	setup_lever(model.find_child("lever", true, false), Vector3.RIGHT)

## Kolun topuzu; pervane kutusunun önünde.
func grip() -> Vector3:
	return global_transform * Vector3(0.0, 0.0, 0.4)

func announce(on: bool) -> void:
	super(on)
	EventBus.obstacle_state_changed.emit(hazard_id, marker.tag, int(on))

func on_state_changed(sudden: bool) -> void:
	super(sudden)
	if not sudden and state == ON:
		hub.play(&"fog/vent", global_position)

func _process(delta: float) -> void:
	super(delta)
	if state == ON:
		_fan.rotation.z += delta * 14.0
