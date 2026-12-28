class_name SoldierView
extends HumanView
## Kurmalı askerin görüntüsü. Sırtındaki anahtar, kurması bitene kadar döner.

enum State { MARCHING, WATCHING, ALARM, UNWOUND }

const MODEL := preload("res://assets/characters/toy_soldier.glb")
const TRUMPET := preload("res://assets/props/toy_trumpet.glb")
const LOOK_TIME := 2.0
const CLIPS := {
	State.MARCHING: &"march", State.WATCHING: &"watch", State.ALARM: &"trumpet", State.UNWOUND: &"unwound",
}
## Anahtarın hızı (derece/sn).
const KEY_SPEED := {State.MARCHING: 150.0, State.WATCHING: 45.0, State.ALARM: 240.0, State.UNWOUND: 0.0}

var state := 0
var obstacle_id := 0

var _held: StringName = &""
var _look_left := 0.0
var _trumpet: Node3D
var _key := -1
var _key_angle := 0.0
var _key_speed := 0.0

func _ready() -> void:
	super()
	walk_speed = 2.0
	clips = ClipPlayer.new(SoldierClips.find)
	_set_model(MODEL)
	face = FaceParts.attach(_skeleton, Vector3(0.075, 0.24, 0.177), Vector3(0.058, 0.070, 0.050), Color("e8b48c"))
	_key = _skeleton.find_bone("Key")
	_trumpet = TRUMPET.instantiate() as Node3D
	_trumpet.visible = false
	add_child(_trumpet)
	_read_state()
	_choose_clip(true)

func set_state(value: int) -> void:
	state = value

## Durumdan bağımsız, bir kez öttürür.
func trumpet() -> void:
	clips.play(&"trumpet_once")

func look_at_point(point: Vector3) -> void:
	super(point)
	_look_left = LOOK_TIME

func _read_state() -> void:
	var now: Variant = _body.get(&"state")
	if now is int:
		state = now

func _choose_clip(at_once := false) -> void:
	var wanted: StringName = CLIPS.get(state, &"")
	# Yürürken ayaklar gerçek adımını atar; yalnızca kollar sayar.
	if wanted == &"march" and _moving > 0.3:
		wanted = &""
	if wanted == _held:
		return
	if _held != &"":
		clips.release(_held)
	_held = wanted
	if wanted != &"":
		clips.hold(wanted, 1.0, at_once)

func animate(delta: float) -> void:
	_read_state()
	_choose_clip()
	_look_left -= delta
	look_weight = 1.0 if _look_left > 0.0 and state != State.UNWOUND else 0.0
	super(delta)

func _shape_pose(_delta: float) -> void:
	# Oyuncaktır: beli ve boynu esnemez, kolları düz sallanır.
	var swing := cos(_leg_phase(0.0)) * _moving
	for side in 2:
		var ahead := swing if side == 1 else -swing
		pose[HumanPose.L_HAND + side] = Vector3(0.05, -0.96 + 0.26 * maxf(ahead, 0.0), 0.72 * maxf(ahead, 0.0) + 0.26 * minf(ahead, 0.0))
	pose[HumanPose.SPINE] = Vector3.ZERO
	pose[HumanPose.CHEST] = Vector3(-3.0, 0.0, 0.0)

func _solve(delta: float) -> void:
	super(delta)
	_key_speed = move_toward(_key_speed, KEY_SPEED.get(state, 0.0), delta * 260.0)
	_key_angle = fposmod(_key_angle + deg_to_rad(_key_speed) * delta, TAU)
	_skeleton.set_bone_pose_rotation(_key, _skeleton.get_bone_rest(_key).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, _key_angle))
	_trumpet.visible = clips.is_playing(&"trumpet") or clips.is_playing(&"trumpet_once")
	if _trumpet.visible:
		var head := rig.bone_transform(HumanRig.HEAD)
		_trumpet.transform = head * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.085, 0.38))
