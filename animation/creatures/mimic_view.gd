class_name MimicView
extends CreatureView
## Taklit sandık. HIDDEN iken gerçek sandıkla birebir aynıdır ve kılı kıpırdamaz.

enum State { HIDDEN, GIGGLING, BITING, OPENED }
enum { BODY, BODY_TURN, LID, TONGUE, CURL, REACH, EYES, COUNT }

const MODEL := preload("res://assets/characters/mimic.glb")
const TONGUE_BONES := 4

var rig: PoseRig

## Kemiklerin sırası: gövde, kapak, dil, gözler.
const NAMES: Array[StringName] = [
	&"Hips", &"Lid", &"Tongue1", &"Tongue2", &"Tongue3", &"Tongue4", &"LeftEye", &"RightEye",
]
const PARENTS: Array[int] = [-1, 0, 0, 2, 3, 4, 0, 0]
const CLIPS := {State.GIGGLING: &"giggle", State.BITING: &"bite", State.OPENED: &"opened"}

static var _made: Dictionary[StringName, PoseClip] = {}

func _build() -> void:
	var node := MODEL.instantiate()
	add_child(node)
	_skeleton = node.find_children("*", "Skeleton3D")[0] as Skeleton3D
	rig = PoseRig.new(_skeleton, NAMES, PARENTS)
	clips = ClipPlayer.new(_find)
	pose.resize(COUNT)

func _state_clip() -> StringName:
	return CLIPS.get(state, &"")

func _on_state_changed(before: int) -> void:
	if state == State.BITING and before != State.BITING:
		clips.play(&"snap")

func _pose_body(_delta: float) -> void:
	pose.fill(Vector3.ZERO)

func _finish(_delta: float) -> void:
	var dizzy := pose[EYES].z
	rig.at[0] = pose[BODY]
	rig.turn[0] = PoseRig.angles(pose[BODY_TURN])
	_set_bone(1, Vector3(-maxf(pose[LID].x, 0.0), 0.0, pose[LID].z))
	for i in TONGUE_BONES:
		var bend := pose[TONGUE] if i == 0 else pose[CURL]
		_set_bone(2 + i, bend)
	for i in 2:
		# Sersemleyince gözleri iki ayrı yöne döner.
		var roll := _clock * 7.0 * (1.0 if i == 0 else -1.0) + i * 2.0
		_set_bone(6 + i, Vector3(pose[EYES].x + sin(roll) * 28.0 * dizzy, pose[EYES].y + cos(roll) * 28.0 * dizzy, 0.0))
	rig.write()
	# Dil, ağızdan taşacak kadar uzar.
	for i in range(1, TONGUE_BONES):
		var bone := _skeleton.find_bone(NAMES[2 + i])
		_skeleton.set_bone_pose_position(bone, _skeleton.get_bone_rest(bone).origin * (1.0 + pose[REACH].x))

func _set_bone(bone: int, degrees: Vector3) -> void:
	rig.turn[bone] = rig.turn[PARENTS[bone]] * PoseRig.angles(degrees)

# --- Hareketler ---

static func _find(clip_name: StringName) -> PoseClip:
	if clip_name not in _made:
		match clip_name:
			&"giggle":
				_made[clip_name] = _giggle()
			&"bite":
				_made[clip_name] = _bite()
			&"snap":
				_made[clip_name] = _snap()
			&"opened":
				_made[clip_name] = _opened()
	return _made[clip_name]

## Kendini tutamaz: kapağı tıkırdar, iki kez hoplar, sonra susar.
static func _giggle() -> PoseClip:
	var clip := PoseClip.new(2.6, true).with_fade(0.12)
	for i in 8:
		var up := float(i % 2)
		clip.key(0.11 * i, {
			LID: Vector3(2.0 + 9.0 * up, 0, 0), BODY: Vector3(0, 0.018 * up, 0), BODY_TURN: Vector3(0, 0, (1.0 - 2.0 * (i / 2 % 2)) * 1.6 * up),
			EYES: Vector3(0, -14, 0),
		})
	return clip.key(0.95, _shut(0.0)).key(1.35, _shut(5.0)).key(1.75, _shut(6.0)).key(2.0, _shut(0.0))

static func _shut(gap: float) -> Dictionary:
	return {LID: Vector3(gap, 0, 0), BODY: Vector3.ZERO, BODY_TURN: Vector3.ZERO, EYES: Vector3(0, 16, 0)}

## Kapak ardına kadar açılıp kapanır.
static func _snap() -> PoseClip:
	return PoseClip.new(0.42).with_fade(0.04) \
		.key(0.0, _jaws(20.0, 0.0, 0.0, 0.2)).key(0.12, _jaws(78.0, 0.10, -8.0, 0.8)).key(0.24, _jaws(14.0, 0.0, 6.0, 0.4)) \
		.key(0.36, _jaws(26.0, 0.0, 0.0, 0.5))

## Tuttuğunu çiğner, bırakmamak için sağa sola silkelenir.
static func _bite() -> PoseClip:
	return PoseClip.new(1.0, true).with_fade(0.1) \
		.key(0.0, _chewing(34.0, 0.0, 1.0)).key(0.14, _chewing(15.0, 5.0, 0.6)).key(0.3, _chewing(32.0, 7.0, -0.4)) \
		.key(0.46, _chewing(14.0, 0.0, -1.0)).key(0.62, _chewing(34.0, -6.0, -0.6)).key(0.8, _chewing(15.0, -6.0, 0.6))

static func _chewing(open: float, yaw: float, lick: float) -> Dictionary:
	var out := _jaws(open, 0.0, 0.0, 0.55)
	out[BODY] = Vector3(0, 0.02 * absf(lick), 0)
	out[BODY_TURN] = Vector3(-3.0 * absf(lick), yaw, 2.0 * lick)
	out[TONGUE] = Vector3(-24, 14.0 * lick, 0)
	out[CURL] = Vector3(12.0 + 5.0 * lick, 9.0 * lick, 0)
	return out

static func _jaws(open: float, hop: float, tip: float, tongue: float) -> Dictionary:
	return {
		LID: Vector3(open, 0, 0), BODY: Vector3(0, hop, 0), BODY_TURN: Vector3(tip, 0, 0),
		TONGUE: Vector3(-24, 0, 0), CURL: Vector3(12, 0, 0), REACH: Vector3(tongue, 0, 0), EYES: Vector3(10, 0, 0),
	}

## Zorla açılmış, sersemlemiş: dili dışarıda sarkar.
static func _opened() -> PoseClip:
	return PoseClip.new(2.4, true).with_fade(0.2) \
		.key(0.0, _dazed(-1.0)).key(1.2, _dazed(1.0))

static func _dazed(side: float) -> Dictionary:
	return {
		LID: Vector3(84.0 + side * 2.0, 0, side * 1.5), BODY: Vector3.ZERO, BODY_TURN: Vector3(0, 0, side * 1.2),
		TONGUE: Vector3(-30, 9.0 * side, 0), CURL: Vector3(21, 4.0 * side, 0), REACH: Vector3(0.75, 0, 0), EYES: Vector3(0, 0, 1),
	}
