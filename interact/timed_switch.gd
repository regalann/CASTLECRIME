class_name TimedSwitch
extends HighSwitch
## Çekilince bir süre çalışıp kendiliğinden kapanan kol: avize ve sis havalandırması.

const PULLED := 1.2

var seconds := 1.0
var _left := 0.0   # yalnızca host
var _lever: Node3D
var _axis := Vector3.RIGHT

func setup_lever(lever: Node3D, axis: Vector3) -> void:
	_lever = lever
	_axis = axis

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	return super(body, slack) if state == OFF else null

func perform(_peer_id: int) -> void:
	_left = seconds
	hub.set_state(key, ON)
	announce(true)

func on_state_changed(sudden: bool) -> void:
	if not sudden and state == ON:
		hub.play(&"obstacle/lever", global_position)

func _physics_process(delta: float) -> void:
	if state != ON or not hub.is_host():
		return
	_left -= delta
	if _left <= 0.0:
		hub.set_state(key, OFF)
		announce(false)

func _process(delta: float) -> void:
	if _lever:
		_lever.rotation = _lever.rotation.move_toward(_axis * (PULLED if state == ON else 0.0), delta * InteractTuning.DOOR_SPEED)
