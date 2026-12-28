class_name GhostView
extends CreatureView
## Utangaç hayaletin görüntüsü. Yerde ayağı yoktur; süzülür, eteği arkasından gelir.

enum State { ROAMING, APPROACHING, FROZEN, CARRYING, FLEEING }

const MODEL := preload("res://assets/characters/ghost.glb")
const CLIPS := {
	State.APPROACHING: &"approach", State.FROZEN: &"frozen", State.CARRYING: &"carry", State.FLEEING: &"flee",
}
const LOOK_LIMIT := Vector2(35.0, 60.0)

var rig: GhostRig
## Kaptığı eşya buna bağlanır.
var hand_socket: BoneAttachment3D

var _trail := Spring.new(1.5, 0.35)
var _trail_turn := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var _alive := 1.0   # donunca süzülmesi de durur

func _build() -> void:
	var node := MODEL.instantiate()
	add_child(node)
	_skeleton = node.find_children("*", "Skeleton3D")[0] as Skeleton3D
	rig = GhostRig.new(_skeleton)
	clips = ClipPlayer.new(GhostClips.find)
	pose = GhostPose.standing()
	face = FaceParts.attach(_skeleton, Vector3(0.082, 0.240, 0.252), Vector3(0.060, 0.076, 0.042), Color("dfe3f2"))
	hand_socket = BoneAttachment3D.new()
	hand_socket.name = "HandSocket"
	_skeleton.add_child(hand_socket)
	hand_socket.bone_name = "RightHand"

func snatch() -> void:
	clips.play(&"snatch")

func _state_clip() -> StringName:
	return CLIPS.get(state, &"")

func _on_jump() -> void:
	_trail.reset()

func _pose_body(delta: float) -> void:
	_alive = move_toward(_alive, 0.0 if state == State.FROZEN else 1.0, delta * 6.0)
	pose = GhostPose.standing()
	var time := _clock + _seed
	var local := motion.local_velocity()
	var drift := sin(time * 1.5)
	pose[GhostPose.BODY] = Vector3(sin(time * 0.8) * 0.04, 0.06 + drift * 0.05, 0.0) * _alive
	pose[GhostPose.BODY_TURN] = Vector3(clampf(local.z * 6.0, -12.0, 22.0), 0.0,
			clampf(-local.x * 6.0, -15.0, 15.0) + sin(time * 0.8 + 0.6) * 4.0 * _alive)
	pose[GhostPose.CHEST] = Vector3(cos(time * 1.5) * 3.0 * _alive, 0.0, 0.0)
	pose[GhostPose.JAW] = Vector3(3.0, 0.0, 0.0)
	for side in 2:
		pose[GhostPose.L_HAND + side] += Vector3(0.04 * drift, 0.06 * sin(time * 1.5 + 1.0 + side), 0.0) * _alive
		pose[GhostPose.L_WRIST + side] = Vector3(0.0, 0.0, -28.0 + 10.0 * sin(time * 1.5 + 2.0) * _alive)
	# Etek: hızın gerisinde kalır, durunca öne savrulup sallanır.
	var pull := _trail.update(delta, Vector3(local.z, 0.0, local.x).limit_length(3.0))
	for i in 3:
		var wave := sin(time * 2.6 - i * 1.1) * (4.0 + i * 3.0) * _alive
		_trail_turn[i] = Vector3(pull.x * (9.0 + i * 5.0) + wave * 0.6, 0.0, -pull.z * (9.0 + i * 5.0) + wave)

func _finish(delta: float) -> void:
	var calm := 1.0 - pose[GhostPose.FACE].z
	var look := _look_angles(delta, rig.at[GhostRig.HEAD], LOOK_LIMIT, 5.0) * calm
	pose[GhostPose.HEAD] += Vector3(look.x, look.y, 0.0)
	pose[GhostPose.CHEST].y += look.y * 0.3
	_show_face(delta, pose[GhostPose.FACE].x)
	rig.solve(pose, rig.hips_rest() + pose[GhostPose.BODY], _trail_turn)
	rig.write()
