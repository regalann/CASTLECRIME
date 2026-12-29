class_name GooseGuest
extends GooseView
## Sandalyede oturan kaz: ayakları önüne sarkar, kâğıtlarını kanadının ucunda tutar, attığını gagasıyla bırakır.
## Başlangıcı oturma yerinin üstüdür.

const PLAY_TIME := 0.7
const HIPS := Vector3(0.0, 0.19, 0.03)
## Kâğıt tutan kanadın iki parçasının göğse göre yönü.
const ARM := Vector3(0.55, -0.60, 0.60)
const HAND := Vector3(-0.45, -0.05, 0.85)
const HAND_LENGTH := 0.17

var cards := CardFan.new()
var grown := 1.0
var _play_left := 0.0
var _holds := 0.0

func _build() -> void:
	super()
	cards.name = "Cards"
	add_child(cards)

func play_card(point: Vector3) -> void:
	_play_left = PLAY_TIME
	look_at_point(point)

func animate(delta: float) -> void:
	_play_left = maxf(_play_left - delta, 0.0)
	_holds = move_toward(_holds, 1.0 if cards.count > 0 else 0.0, delta * 5.0)
	super(delta)
	scale = Vector3.ONE * maxf(grown, 0.01)

func _state_clip() -> StringName:
	return &""

func _reaching() -> float:
	return sin(PI * _play_left / PLAY_TIME)

func _pose_body(_delta: float) -> void:
	pose = BirdPose.standing(rig.leg_length)
	var breath := sin((_clock + _seed) * 2.0)
	var down := _reaching()
	pose[BirdPose.BODY_TURN] = Vector3(-46.0 + 18.0 * down, 0.0, sin((_clock + _seed) * 0.8) * 2.0)
	pose[BirdPose.CHEST] = Vector3(4.0 - 1.5 * breath + 10.0 * down, 0.0, 0.0)
	pose[BirdPose.NECK_1] = Vector3(26.0 + 36.0 * down, 0.0, 0.0)
	pose[BirdPose.NECK_2] = Vector3(4.0 + 22.0 * down, 0.0, 0.0)
	pose[BirdPose.NECK_3] = Vector3(4.0 + 8.0 * down, 0.0, 0.0)
	pose[BirdPose.HEAD] = Vector3(6.0 * _holds + 42.0 * down, 0.0, 0.0)
	pose[BirdPose.BEAK] = Vector3(16.0 * down, 0.0, 0.0)
	pose[BirdPose.TAIL] = Vector3(100.0, sin(_clock * 11.0 + _seed) * 9.0 * _wag(), 0.0)
	pose[BirdPose.FACE] = Vector3(0.0, 0.0, down)

func _solve() -> void:
	rig.solve_body(pose, HIPS)
	for leg in 2:
		var side := 1.0 - 2.0 * leg
		var swing := sin((_clock + _seed) * 2.3 + leg * 2.0) * 0.015
		rig.solve_leg(leg, rig.leg_joint(leg) + Vector3(0.02 * side, -0.02 + swing, 0.29), Quaternion(Vector3.RIGHT, deg_to_rad(-55.0)))
	rig.reach_wing(0, ARM, HAND, _holds)
	rig.write()
	var hand := rig.turn[BirdRig.CHEST] * HAND.normalized()
	cards.visible = cards.count > 0
	cards.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(14.0), PI, 0.0)), rig.at[BirdRig.L_TIP] + hand * HAND_LENGTH + Vector3(0.0, 0.03, 0.035))
