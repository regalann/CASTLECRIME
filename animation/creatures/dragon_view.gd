class_name DragonView
extends CreatureView
## Ejderhanın görüntüsü. Hazinenin üstünde kıvrılmış uyur, yerinden yürümez.

enum State { BREATHING, SNORING, STIRRING, AWAKE }

const MODEL := preload("res://assets/characters/dragon.glb")
const CLIPS := {
	State.BREATHING: &"breathe", State.SNORING: &"snore", State.STIRRING: &"stir", State.AWAKE: &"awake",
}
const LOOK_LIMIT := Vector2(30.0, 70.0)

var rig: DragonRig

func _build() -> void:
	var node := MODEL.instantiate()
	add_child(node)
	_skeleton = node.find_children("*", "Skeleton3D")[0] as Skeleton3D
	rig = DragonRig.new(_skeleton)
	clips = ClipPlayer.new(DragonClips.find)
	pose = DragonPose.standing()
	face = FaceParts.attach(_skeleton, Vector3(0.175, 0.255, 0.430), Vector3(0.108, 0.123, 0.082), Color("3f8f4c"))

## Uyanınca kendiliğinden oynar; kükrerken yeniden çağrılırsa baştan başlamaz.
func roar() -> void:
	if not clips.is_playing(&"roar"):
		clips.play(&"roar")

func _state_clip() -> StringName:
	return CLIPS.get(state, &"")

func _on_state_changed(before: int) -> void:
	if state == State.AWAKE and before != State.AWAKE:
		roar()

func _pose_body(_delta: float) -> void:
	pose = DragonPose.standing()
	# Ayaktayken kuyruğu ağır ağır süpürür.
	for i in 6:
		pose[DragonPose.TAIL_1 + i] = Vector3(0.0, sin((_clock + _seed) * 1.3 - i * 0.5) * (4.0 + i * 5.0), 0.0)

func _finish(delta: float) -> void:
	var look := Vector2.ZERO
	if state == State.AWAKE:
		look = _look_angles(delta, rig.at[DragonRig.HEAD], LOOK_LIMIT, 4.0, 0.6)
	for i in 4:
		pose[DragonPose.NECK_1 + i].y += look.y * 0.2 * (i + 1)
	pose[DragonPose.HEAD] += Vector3(look.x, look.y, 0.0)
	face.wink = pose[DragonPose.FACE].y
	_show_face(delta, pose[DragonPose.FACE].x)
	rig.solve_body(pose, rig.hips_rest() + pose[DragonPose.BODY])
	var free := pose[DragonPose.FREE]
	for leg in 4:
		var loose := free.x if leg < 2 else free.z
		var side := 1.0 - 2.0 * (leg % 2)
		var tucked := rig.leg_joint(leg) + pose[DragonPose.L_FRONT + leg] * Vector3(side, 1.0, 1.0)
		tucked.y = rig.paw_height
		rig.solve_leg(leg, rig.paw_rest(leg).lerp(tucked, loose), Quaternion(Vector3.UP, deg_to_rad(12.0) * side * loose))
	rig.write()
