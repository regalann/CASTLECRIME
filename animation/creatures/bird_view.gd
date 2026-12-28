class_name BirdView
extends CreatureView
## Kuşların ortak hareketi: paytak yürüyüş, koşu, baş çevirme, kanat, göz kırpma.
## Her kuş kendi modelini, ölçülerini ve hareketlerini verir.

var rig: BirdRig
var stepper := Stepper.new()

## Yürürken iki yana yatması (derece) ve başını gövdeden ayrı sabit tutması (0-1).
var waddle := 7.0
var look_limit := Vector2(45.0, 85.0)

var _running := 0.0
## Koşunun başladığı hız (m/sn).
var _run_speed := 2.2

func _set_bird(model: PackedScene, eye: Vector3, eye_size: Vector3, lid: Color) -> void:
	var node := model.instantiate()
	add_child(node)
	_skeleton = node.find_children("*", "Skeleton3D")[0] as Skeleton3D
	rig = BirdRig.new(_skeleton)
	clips = ClipPlayer.new(BirdClips.find)
	pose = BirdPose.standing(rig.leg_length)
	face = FaceParts.attach(_skeleton, eye, eye_size, lid)
	stepper.add_foot(Vector3(rig.foot_spread, 0.0, 0.0), 0.0)
	stepper.add_foot(Vector3(-rig.foot_spread, 0.0, 0.0), 0.5)
	stepper.reach = rig.leg_length * 0.95
	stepper.slack = rig.leg_length * 0.25
	stepper.step_time = 0.14
	stepper.foot_down.connect(func(leg: int, at: Vector3) -> void: foot_down.emit(leg, at))

func _on_jump() -> void:
	stepper.reset(motion.root)

func _pose_body(delta: float) -> void:
	_moving = move_toward(_moving, smoothstep(0.08, 0.5, _speed), delta * 8.0)
	_running = move_toward(_running, smoothstep(_run_speed * 0.8, _run_speed * 1.2, _speed), delta * 5.0)
	stepper.update(delta, motion.root, motion.velocity, motion.yaw_rate,
			0.0 if _still else StrideRules.frequency(_speed, rig.leg_length),
			StrideRules.ground_share(StrideRules.pace(_speed, rig.leg_length)))
	pose = BirdPose.standing(rig.leg_length)
	var cycle := stepper.cycle * TAU
	var side := sin(cycle - 0.5) * _moving
	var bounce := cos(cycle * 2.0) * _moving
	var breath := sin((_clock + _seed) * 2.2)
	var leg := rig.leg_length
	pose[BirdPose.BODY] = Vector3(
			side * leg * 0.10, leg * (-0.05 * _moving + 0.03 * bounce * (1.0 + _running) + 0.008 * breath), 0.0)
	pose[BirdPose.BODY_TURN] = Vector3(bounce * 2.0 + _running * 4.0, side * waddle * 0.8, -side * waddle)
	pose[BirdPose.CHEST] = Vector3(-1.5 * breath * (1.0 - _moving), -side * waddle * 0.5, side * waddle * 0.4)
	pose[BirdPose.NECK_1] = Vector3(bounce * 5.0, 0.0, side * waddle * 0.4)
	pose[BirdPose.TAIL] = Vector3(-4.0, sin(_clock * 11.0 + _seed) * 9.0 * _wag(), side * waddle)
	pose[BirdPose.L_WING] = Vector3(0.05 * _running, 0.0, 0.0)
	pose[BirdPose.R_WING] = pose[BirdPose.L_WING]

## Kuyruk ara sıra titrer.
func _wag() -> float:
	return smoothstep(0.75, 0.95, sin((_clock + _seed) * 0.9))

func _finish(delta: float) -> void:
	var calm := 1.0 - pose[BirdPose.FACE].z
	var look := _look_angles(delta, rig.at[rig.head], look_limit, 11.0, 1.0 - _running) * calm
	# Boyun da başla birlikte döner; yoksa baş kopmuş gibi durur.
	pose[BirdPose.NECK_1].y += look.y * 0.35
	pose[BirdPose.HEAD] += Vector3(look.x, look.y, 0.0)
	_show_face(delta, pose[BirdPose.FACE].x)
	_solve()

func _solve() -> void:
	var ground := pose[BirdPose.GROUND]
	var hips := rig.hips_rest()
	hips.y = lerpf(hips.y, ground.y, ground.x)
	rig.solve_body(pose, hips + pose[BirdPose.BODY])
	var inverse := motion.root.affine_inverse()
	var root_yaw := motion.root.basis.get_euler().y
	var free := pose[BirdPose.FREE].x
	for leg in 2:
		var foot := stepper.feet[leg]
		var side := 1.0 - 2.0 * leg
		var pitch := 0.0
		var lift := 0.0
		if foot.is_down():
			pitch = 35.0 * smoothstep(0.65, 1.0, foot.stance) * _moving
		else:
			pitch = lerpf(55.0, -12.0, smoothstep(0.2, 0.9, foot.swing)) * _moving
			lift = sin(PI * foot.swing) * rig.leg_length * lerpf(0.22, 0.34, _running)
		var sole := Quaternion(Vector3.UP, angle_difference(root_yaw, foot.yaw)) \
				* Quaternion(Vector3.RIGHT, deg_to_rad(pitch))
		var ankle := inverse * foot.at + Vector3.UP * (rig.ankle_height + lift + rig.leg_length * pitch * 0.002)
		if free > 0.0:
			var loose := rig.leg_joint(leg) + rig.turn[BirdRig.HIPS] * (pose[BirdPose.L_FOOT + leg] * Vector3(side, 1.0, 1.0))
			ankle = ankle.lerp(loose, free)
			sole = sole.slerp(rig.turn[BirdRig.HIPS] * Quaternion(Vector3.RIGHT, 0.7), free)
		rig.solve_leg(leg, ankle, sole)
	rig.write()
