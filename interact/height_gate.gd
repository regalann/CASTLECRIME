class_name HeightGate
extends LockedDoor
## Önünde duran herkesin boyu istenen ölçüdeyse açılır, geçince kapanır. Anahtarla veya içeriden
## bir kez açılırsa açık kalır.

enum { MEASURING = LISTENING, WRONG = REFUSING }

const MODEL := "res://assets/obstacles/height_gate.glb"
const HINGE := 0.79   # m, modelde menteşenin kapının ortasına uzaklığı
const MEASURE_TIME := 0.7
const KEY_ITEM := &"key"

var wanted := 1.6
var _measured := 0.0

func setup_lock(hazard: LevelMarker) -> void:
	super(hazard)
	wanted = hazard.settings.get("height", 1.6)

func setup(size: Vector2) -> void:
	super(size)
	var scene := (load(MODEL) as PackedScene).instantiate()
	var bar: Node3D = scene.find_child("height_bar", true, false)
	bar.get_parent().remove_child(bar)
	bar.owner = null
	scene.free()
	bar.position.y = wanted
	add_child(bar)
	var text := Label3D.new()
	text.text = ("%.2f m" % wanted).replace(".", ",")
	text.font_size = 96
	text.pixel_size = 0.0025
	text.position = Vector3(0.0, 3.34, 0.62)
	text.modulate = Color(1.0, 0.93, 0.72)
	text.outline_modulate = Color(0.2, 0.1, 0.05)
	text.outline_size = 24
	add_child(text)

## İki kanat, modelin kendi menteşeleriyle.
func _leaf_count() -> int:
	return 2

func _make_leaf(_width: float, _height: float, side: float) -> Node3D:
	var part := "gate_left" if side > 0.0 else "gate_right"
	var scene := (load(MODEL) as PackedScene).instantiate()
	var leaf: Node3D = scene.find_child(part, true, false)
	leaf.get_parent().remove_child(leaf)
	leaf.owner = null
	scene.free()
	for solid in leaf.find_children("*", "CollisionObject3D", true, false):
		solid.free()
	leaf.position = Vector3(side * (opening.x * 0.5 - HINGE), 0.0, 0.0)
	return leaf

## Ölçü çubuğu önde olduğu için kanatlar içeri açılır.
func _target_angle(hinge: Node3D) -> float:
	return -super(hinge)

func fits(body: PlayerBody) -> bool:
	return absf(body.height - wanted) <= CastleTuning.GATE_TOLERANCE + 0.001

func _front_offer(body: PlayerBody, o: InteractOffer) -> InteractOffer:
	if hub.items.carried(body.peer_id, KEY_ITEM):
		o.action = InteractOffer.UNLOCK
		return o
	o.action = InteractOffer.MEASURE
	o.passive = true
	return o if fits(body) else o.block(InteractOffer.WRONG_HEIGHT, wanted)

func perform(peer_id: int) -> void:
	super(peer_id)
	EventBus.obstacle_state_changed.emit(lock.id, lock.tag, 1)

func tick(delta: float) -> void:
	var here := waiting()
	if here.is_empty():
		_measured = 0.0
		hub.set_state(key, CLOSED)
		return
	_measured += delta
	if _measured < MEASURE_TIME:
		hub.set_state(key, MEASURING)
	elif here.all(fits):
		hub.set_state(key, OPEN)
	else:
		hub.set_state(key, WRONG)

func _keep_open() -> bool:
	_measured = 0.0
	var here := waiting()
	return not here.is_empty() and here.all(fits)

func on_state_changed(sudden: bool) -> void:
	_shape.set_deferred(&"disabled", is_passable())
	if sudden:
		return
	match state:
		MEASURING: _say(&"height_gate/measure")
		OPEN: _say(&"height_gate/right")
		WRONG: _say(&"height_gate/wrong")
		UNLOCKED: _say(&"obstacle/unlock")
