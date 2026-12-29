class_name GuestView
extends HumanView
## Sahibin misafiri: sıradaki şatonun sahibi, geceliğiyle. Elinde mumla gezer. Durumu gövdesinin `state` alanındadır.

const CANDLE := preload("res://assets/props/candle_lit.glb")
const LIGHT := Color("ffc987")
const LOOK_TIME := 2.0
const HELD: Dictionary[Guest.State, StringName] = {
	Guest.State.GREETING: &"wave", Guest.State.SCREAMING: &"panic", Guest.State.FLEEING: &"panic", Guest.State.FAINTED: &"dazed",
}

var state := Guest.State.STROLLING
var obstacle_id := 0

var _candle: Node3D
var _look_left := 0.0

func _ready() -> void:
	super()
	foot_spread = 0.12
	bulk = 0.35
	walk_speed = 2.2
	var home := Castles.LIST.find_custom(func(castle: Dictionary) -> bool: return castle.id == CastleLook.castle_id(self))
	_set_model(CastleLook.owner(Castles.LIST[(home + 1) % Castles.count()].id))
	face = FaceParts.attach(_skeleton, Vector3(0.075, 0.24, 0.177), Vector3(0.062, 0.072, 0.052),
			Color("c98a63"), Vector3(0.0, 0.062, 0.176), Vector3(0.06, 0.05, 0.012))
	_candle = CANDLE.instantiate()
	add_child(_candle)
	var light := OmniLight3D.new()
	light.light_color = LIGHT
	light.omni_range = 4.5
	light.light_energy = 1.1
	light.position.y = 0.25
	_candle.add_child(light)
	state = _state_of_body()
	if HELD.has(state):
		clips.hold(HELD[state], 1.0, true)

func look_at_point(point: Vector3) -> void:
	super(point)
	_look_left = LOOK_TIME

func _state_of_body() -> Guest.State:
	var now: Variant = _body.get(&"state")
	return now if now is int else state

func animate(delta: float) -> void:
	_set_state(_state_of_body())
	super(delta)

func _set_state(value: Guest.State) -> void:
	if value == state:
		return
	var before: StringName = HELD.get(state, &"")
	var after: StringName = HELD.get(value, &"")
	if before != after:
		if before:
			clips.release(before)
		if after:
			clips.hold(after)
	if state == Guest.State.FAINTED:
		clips.play(&"get_up")
	state = value
	match state:
		Guest.State.SCREAMING: clips.play(&"startle")
		Guest.State.FAINTED: clips.play(&"knocked")

func _shape_pose(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0:
		look_ahead()
	if state == Guest.State.STROLLING:
		pose[HumanPose.R_HAND] = Vector3(0.12, -0.18, 0.62)
		pose[HumanPose.R_ELBOW] = Vector3(0.6, -1.0, -0.2)

## Mum elinde dik durur; bayılınca elinden düşmüş, sönmüştür.
func _after_solve() -> void:
	_candle.visible = state != Guest.State.FAINTED
	var hand := rig.bone_transform(HumanRig.R_HAND)
	_candle.transform = Transform3D(Basis.IDENTITY, hand * Vector3(-0.08, -0.03, 0.0) + Vector3.DOWN * 0.06)
