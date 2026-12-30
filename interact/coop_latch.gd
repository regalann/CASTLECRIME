class_name CoopLatch
extends HighSwitch
## Kümesin sürgüsü: çekilince avluyla kümes arasındaki kapı kapanır, kazlar içeride kalır.
## O kapı elle açılıp kapanmaz.

const PULLED := 1.2   # radyan
const KNOB := 0.48    # m, topuzun mile uzaklığı

var gate: Door
var _bar := make_bar()
var _side := 1.0      # -1: mil topuzun solunda

func _ready() -> void:
	# Kapının açık kanadı milin içinden geçmesin diye kol kapıdan uzağa uzanır.
	if gate and marker.to_local(gate.global_position).x > 0.0:
		_side = -1.0
		_bar.position.x = -KNOB
		_bar.scale.x = -1.0
	add_child(_bar)

## Kırmızı topuzlu kol; duvara asılı öteki kollar da bunu kullanır.
static func make_bar() -> MeshInstance3D:
	var bar := MeshInstance3D.new()
	var scene := (load("res://assets/obstacles/goose_coop.glb") as PackedScene).instantiate()
	bar.mesh = (scene.find_child("coop_latch", true, false) as MeshInstance3D).mesh
	scene.free()
	bar.position = Vector3(KNOB, 0.0, 0.04)
	return bar

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var o := super(body, slack)
	if o and not o.blocker and state == OFF and gate and hub.is_host() and gate.is_doorway_busy(false):
		o.block(InteractOffer.DOORWAY)
	return o

func perform(peer_id: int) -> void:
	super(peer_id)
	if gate:
		hub.set_state(gate.key, Door.CLOSED if state == ON else Door.OPEN)

func on_state_changed(sudden: bool) -> void:
	if sudden:
		_bar.rotation.z = _angle()
	else:
		hub.play(&"obstacle/lever", global_position)

func _angle() -> float:
	return PULLED * _side if state == ON else 0.0

func _process(delta: float) -> void:
	_bar.rotation.z = move_toward(_bar.rotation.z, _angle(), InteractTuning.DOOR_SPEED * delta)
