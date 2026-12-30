class_name VanDriver
extends GooseView
## Kaçış kamyonetinin şoförü: kasketli, göz maskeli bir kaz. Oturduğu yerin çocuğudur (kendi önü -Z), kanatları
## direksiyondadır. Motor susunca başını direksiyona düşürüp uyuklar, yük binince sıçrayıp arkaya bakar, farlar sönükken
## torpidonun arkasına siner.

enum Mood { DOZING, SNEAKING, DRIVING }

const KIT := preload("res://assets/vehicles/driver_cap.glb")
const SIZE := 0.84                                # kaz koltuğa ve tavanın altına böyle sığar
const HIPS := Vector3(0.0, 0.21, 0.02)            # m, oturma yerinden
## Direksiyonda tuttuğu yer, sol kanat (m, oturma yerinden; önü +Z). Sağı bunun aynasıdır.
const GRIP := Vector3(0.150, 0.348, 0.430)
const REACH := 0.20                               # m, kanat ucunun direksiyonu aşıp sarması
const STARTLED := 3.2                             # sn, sıçradıktan sonra uyanık kaldığı
const FAR := 26.0                                 # m, buradan ötede çizilmez ve kıpırdamaz

var mood := Mood.DOZING

var _awake := 0.0
var _low := 0.0
var _jump := 0.0
var _up_left := 0.0

func _ready() -> void:
	super()
	animate(0.0)

func _build() -> void:
	_perched = true
	super()
	var head := BoneAttachment3D.new()
	_skeleton.add_child(head)
	head.bone_name = "Head"
	var kit: Node3D = KIT.instantiate()
	kit.basis = _skeleton.get_bone_global_rest(_skeleton.find_bone("Head")).basis.inverse()
	head.add_child(kit)
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.visibility_range_end = FAR
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # kabin zaten gölgelidir

## Kasaya bir şey düştü: uyanır, omzunun üstünden oraya bakar.
func startle(at: Vector3) -> void:
	if mood == Mood.DOZING:
		_jump = 1.0 - _awake
		_up_left = STARTLED
		look_at_point(at)

func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_squared_to(global_position) < FAR * FAR:
		super(delta)

func animate(delta: float) -> void:
	_up_left = maxf(_up_left - delta, 0.0)
	_jump = move_toward(_jump, 0.0, delta * 2.2)
	_awake = move_toward(_awake, 1.0 if mood != Mood.DOZING or _up_left > 0.0 else 0.0, delta * (7.0 if _up_left > 0.0 else 0.9))
	_low = move_toward(_low, 1.0 if mood == Mood.SNEAKING else 0.0, delta * 2.5)
	super(delta)
	scale = Vector3.ONE * SIZE

func _state_clip() -> StringName:
	return &""

func _pose_body(_delta: float) -> void:
	pose = BirdPose.standing(rig.leg_length)
	var nap := 1.0 - smoothstep(0.0, 1.0, _awake)
	var breath := sin((_clock + _seed) * lerpf(2.4, 1.5, nap))
	var steer := sin((_clock + _seed) * 1.3) * (1.0 - nap)
	pose[BirdPose.BODY] = Vector3(0.0, 0.05 * sin(PI * _jump) - 0.05 * _low, 0.0)
	pose[BirdPose.BODY_TURN] = Vector3(-50.0 + 10.0 * nap + 16.0 * _low, 0.0, steer * 2.5)
	pose[BirdPose.CHEST] = Vector3(4.0 - 2.0 * breath, 0.0, steer * 2.0)
	pose[BirdPose.NECK_1] = Vector3(26.0 + 22.0 * nap + 30.0 * _low - 10.0 * _jump, 0.0, 0.0)
	pose[BirdPose.NECK_2] = Vector3(6.0 + 22.0 * nap + 8.0 * _low + 2.0 * breath * nap, 0.0, 0.0)
	pose[BirdPose.NECK_3] = Vector3(4.0 + 18.0 * nap - 24.0 * _low, 0.0, 0.0)
	pose[BirdPose.HEAD] = Vector3(40.0 * nap + 3.0 * breath * nap, 0.0, 12.0 * nap)
	pose[BirdPose.BEAK] = Vector3(9.0 * nap * maxf(breath, 0.0) + 22.0 * sin(PI * _jump), 0.0, 0.0)
	pose[BirdPose.TAIL] = Vector3(100.0, sin(_clock * 11.0 + _seed) * 9.0 * _wag(), 0.0)
	pose[BirdPose.FACE] = Vector3(nap, 0.0, nap)

func _solve() -> void:
	rig.solve_body(pose, HIPS + pose[BirdPose.BODY])
	for leg in 2:
		rig.solve_leg(leg, rig.leg_joint(leg) + Vector3(0.02 - 0.04 * leg, -0.02, 0.29), Quaternion(Vector3.RIGHT, deg_to_rad(-55.0)))
	for side in 2:
		_steer(side)
	rig.write()

## Kanadın iki parçasıyla direksiyona uzanır; dirseği dışa ve aşağı bakar.
func _steer(side: int) -> void:
	var wing := BirdRig.L_WING + side * 2
	var out := 1.0 - 2.0 * side
	var from := rig.at[wing]
	var upper := from.distance_to(rig.at[wing + 1])
	var lower := REACH
	var way := GRIP * Vector3(out, 1.0, 1.0) / SIZE - from
	var far := clampf(way.length(), absf(upper - lower) + 0.01, (upper + lower) * 0.995)
	way = way.normalized()
	var along := (upper * upper + far * far - lower * lower) / (2.0 * far)
	var pole := Vector3(out, -0.7, 0.0)
	pole = (pole - way * pole.dot(way)).normalized()
	var elbow := way * along + pole * sqrt(maxf(upper * upper - along * along, 0.0))
	var chest := rig.turn[BirdRig.CHEST].inverse()
	rig.reach_wing(side, chest * elbow, chest * (way * far - elbow), 1.0)
