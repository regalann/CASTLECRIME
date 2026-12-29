class_name CatView
extends Node3D
## Kedinin görüntüsü. Gövdesinin altına konur; durumu EventBus.cat_state_changed'den alır,
## yürüyüş ve dörtnal gövdenin yer değişiminden çıkar.

signal foot_down(leg: int, position: Vector3)

## Uyanıp zıplaması (sn). Bu sürede gövde yerinde durmalı.
const WAKE_TIME := 0.7
const LOOK_TIME := 2.0
const STAND_SPEED := 0.12      # m/sn, altında duruyor sayılır
const PAW_HEIGHT := 0.04
## Patilerin döngüdeki sırası: sol ön, sağ ön, sol arka, sağ arka
const WALK: Array[float] = [0.25, 0.75, 0.0, 0.5]
const GALLOP: Array[float] = [0.42, 0.54, 0.0, 0.10]

@export var cat_id := 0
## Gövdenin büyüklüğü; yavru kedininki küçüktür.
var size := 1.0

var state := EventBus.CatState.SLEEPING
var rig: QuadRig
var motion: BodyMotion
var stepper := Stepper.new()
var clips := ClipPlayer.new(CatClips.find)
var pose := PackedVector3Array()
var face: FaceParts

var _body: Node3D
var _clock := 0.0
var _moving := 0.0
var _galloping := 0.0
var _look_point := Vector3.ZERO
var _look_left := 0.0
var _look_now := Vector2.ZERO
var _blink_in := 2.0
var _still := false

func _ready() -> void:
	top_level = true
	_body = get_parent() as Node3D
	if _body == null:
		_body = BodyMotion.stand_in(self)
	motion = BodyMotion.new(_body)
	var home := CastleLook.castle_id(self)
	var model := CastleLook.cat(home).instantiate()
	add_child(model)
	var skeleton := model.find_children("*", "Skeleton3D")[0] as Skeleton3D
	rig = QuadRig.new(skeleton)
	for i in 4:
		stepper.add_foot(Vector3(0.07 * (1.0 - 2.0 * (i % 2)), 0.0, 0.17 if i < 2 else -0.17), WALK[i])
	stepper.slack = 0.05 * size
	stepper.step_time = 0.14
	stepper.reach = 0.16
	stepper.foot_down.connect(func(leg: int, at: Vector3) -> void: foot_down.emit(leg, at))
	face = FaceParts.attach(skeleton, Vector3(0.062, 0.068, 0.174), Vector3(0.036, 0.040, 0.026),
			Color("35353f") if home == CastleLook.BLACK_CAT_CASTLE else Color("c9702f"), Vector3(0.0, -0.012, 0.178), Vector3(0.024, 0.026, 0.022))
	EventBus.cat_state_changed.connect(_on_state_changed)
	# Soygun ortasında katılan oyuncu sinyali kaçırmış olabilir.
	var now: Variant = _body.get(&"state")
	state = now if now is int else EventBus.CatState.SLEEPING
	_choose_clip(true)

func _physics_process(delta: float) -> void:
	motion.sample(delta, true)

func _process(delta: float) -> void:
	animate(delta)

# --- Durum ---

func _on_state_changed(id: int, value: EventBus.CatState) -> void:
	if id == cat_id:
		set_state(value)

func set_state(value: EventBus.CatState) -> void:
	if value == state:
		return
	var was_lying := clips.is_playing(&"sleep") or clips.is_playing(&"stir")
	state = value
	_choose_clip(false)
	if was_lying and state != EventBus.CatState.SLEEPING and state != EventBus.CatState.STIRRING:
		clips.play(&"wake")

func look_at_point(point: Vector3) -> void:
	_look_point = point
	_look_left = LOOK_TIME

func pounce() -> void:
	clips.play(&"pounce")

## Duruma ve durup durmadığına göre sürekli hareket. Yürürken yalnızca adımlar oynar.
func _choose_clip(at_once: bool) -> void:
	var wanted: StringName = &""
	if _still or at_once:
		wanted = {
			EventBus.CatState.SLEEPING: &"sleep", EventBus.CatState.STIRRING: &"stir",
			EventBus.CatState.SCARED: &"cower", EventBus.CatState.DRINKING: &"drink",
		}.get(state, &"")
	for clip_name: StringName in [&"sleep", &"stir", &"cower", &"drink"]:
		if clip_name != wanted and clips.is_playing(clip_name):
			clips.release(clip_name)
	if wanted != &"" and not clips.is_playing(wanted):
		clips.hold(wanted, 1.0, at_once)

# --- Kare kare ---

func animate(delta: float) -> void:
	_clock += delta
	motion.update(delta)
	motion.root = motion.root.scaled_local(Vector3.ONE * size)
	global_transform = motion.root
	if motion.jumped:
		motion.jumped = false
		stepper.reset(motion.root)
	var speed := Vector2(motion.velocity.x, motion.velocity.z).length()
	var still := speed < STAND_SPEED
	if still != _still:
		_still = still
		_choose_clip(false)
	_step(delta, speed)
	_base_pose()
	clips.apply(delta, pose)
	_look(delta)
	_solve()

func _step(delta: float, speed: float) -> void:
	_moving = move_toward(_moving, smoothstep(0.1, 0.5, speed), delta * 9.0)
	_galloping = move_toward(_galloping, smoothstep(1.8, 2.8, speed / size), delta * 6.0)
	for i in 4:
		stepper.feet[i].offset = lerpf(WALK[i], GALLOP[i], _galloping)
	# Dört ayaklı, gövdesini de uzattığı için bacağından uzun adım atar.
	var reach := lerpf(0.24, 0.36, _galloping) * size
	stepper.reach = lerpf(0.11, 0.20, _galloping) * size
	var share := lerpf(0.62, 0.34, _galloping)
	stepper.update(delta, motion.root, motion.velocity, motion.yaw_rate,
			0.0 if _still else StrideRules.frequency(speed, reach), share)

func _base_pose() -> void:
	pose = QuadPose.standing()
	var cycle := stepper.cycle * TAU
	var gather := sin(cycle) * _galloping   # dörtnalda gövde toplanıp açılır
	var walk := _moving * (1.0 - _galloping)
	var breath := sin(_clock * 2.4) * (1.0 - _moving)
	var sleepy := 1.0 if state == EventBus.CatState.STIRRING else 0.0
	pose[QuadPose.BODY] = Vector3(
			sin(cycle) * 0.010 * walk,
			-0.012 + sin(cycle * 2.0) * 0.004 * walk + cos(cycle) * 0.030 * _galloping + breath * 0.002, 0.0)
	pose[QuadPose.BODY_TURN] = Vector3(-gather * 15.0, sin(cycle) * 4.0 * walk, sin(cycle) * 3.0 * walk)
	pose[QuadPose.SPINE] = Vector3(gather * 14.0, -sin(cycle) * 5.0 * walk, 0.0)
	pose[QuadPose.CHEST] = Vector3(gather * 13.0, -sin(cycle) * 3.0 * walk, -sin(cycle) * 3.0 * walk)
	pose[QuadPose.NECK] = Vector3(10.0 * _galloping + sleepy * 14.0, 0.0, 0.0)
	pose[QuadPose.HEAD] = Vector3(sin(cycle * 2.0) * 3.0 * walk - gather * 4.0 + sleepy * 14.0, 0.0, 0.0)
	pose[QuadPose.FACE] = Vector3(sleepy * 0.55, _galloping * 0.35, 0.0)
	# Kuyruk: dururken yavaşça yalanır, koşarken arkada dalgalanır.
	var rise := lerpf(lerpf(48.0, 62.0, _moving), 14.0, _galloping) - sleepy * 45.0
	for i in 4:
		var wave := sin(_clock * lerpf(1.7, 9.0, _galloping) - i * 0.8)
		var curl := 9.0 if i > 0 else rise
		pose[QuadPose.TAIL_1 + i] = Vector3(
				QuadPose.TAIL_FLAT[i] + curl * (1.0 - _galloping * 0.8 * float(i > 0)) + wave * 6.0 * _galloping,
				wave * lerpf(11.0, 5.0, _galloping), 0.0)

func _look(delta: float) -> void:
	_look_left -= delta
	var want := Vector2.ZERO
	if _look_left > 0.0:
		var way := motion.root.affine_inverse() * _look_point - Vector3(0.0, 0.42, 0.25)
		var pitch := -rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length()))
		want = Vector2(clampf(pitch, -55.0, 40.0), clampf(rad_to_deg(atan2(way.x, way.z)), -80.0, 80.0))
	want *= 1.0 - pose[QuadPose.FACE].z
	_look_now = _look_now.lerp(want, 1.0 - exp(-10.0 * delta))
	pose[QuadPose.HEAD] += Vector3(_look_now.x, _look_now.y, 0.0)
	_blink_in -= delta
	if _blink_in < -0.12:
		_blink_in = randf_range(2.0, 6.0)
	var shut := pose[QuadPose.FACE].x
	if _blink_in < 0.0:
		shut = maxf(shut, 1.0 - absf(_blink_in + 0.06) / 0.06 * 0.6)
	face.express(shut, pose[QuadPose.FACE].y)

func _solve() -> void:
	var ground := pose[QuadPose.GROUND]
	var hips := rig.hips_rest()
	hips.y = lerpf(hips.y, ground.y, ground.x)
	rig.solve_body(pose, hips + pose[QuadPose.BODY])
	var inverse := motion.root.affine_inverse()
	var root_yaw := motion.root.basis.get_euler().y
	var free := pose[QuadPose.FREE]
	for leg in 4:
		var foot := stepper.feet[leg]
		var side := 1.0 - 2.0 * (leg % 2)
		var loose := free.x if leg < 2 else free.z
		var pitch := 0.0
		var lift := 0.0
		if foot.is_down():
			pitch = 40.0 * smoothstep(0.6, 1.0, foot.stance) * _moving
		else:
			pitch = lerpf(60.0, -10.0, smoothstep(0.2, 0.9, foot.swing)) * _moving
			lift = sin(PI * foot.swing) * lerpf(0.05, 0.075, _galloping)
		var paw := Quaternion(Vector3.UP, angle_difference(root_yaw, foot.yaw)) \
				* Quaternion(Vector3.RIGHT, deg_to_rad(pitch))
		var ankle := inverse * foot.at + Vector3.UP * (PAW_HEIGHT + lift + pitch * 0.0003)
		if loose > 0.0:
			var root := rig.leg_joint(leg)
			var parent: Quaternion = rig.turn[QuadRig.CHEST if leg < 2 else QuadRig.HIPS]
			var tucked := root + parent * (pose[QuadPose.L_FRONT + leg] * Vector3(side, 1.0, 1.0))
			tucked.y = maxf(tucked.y, PAW_HEIGHT * 0.8)
			ankle = ankle.lerp(tucked, loose)
			paw = paw.slerp(parent, loose)
		rig.solve_leg(leg, ankle, paw)
	rig.write()
