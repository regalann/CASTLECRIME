class_name CatGuest
extends CatView
## Sandalyede insan gibi dik oturan kedi: arka bacakları önünde, bir patisi masada, ötekinde kâğıtları.
## Başlangıcı oturma yerinin üstüdür.

const PLAY_TIME := 0.6
const SIZE := 1.2           # masanın karşısından da seçilsin diye şatodakinden iri
const HIPS := Vector3(0.0, 0.10, 0.07)
## Aşağıdakiler modelin kendi ölçüsündedir.
const TABLE := (SeatPose.TABLE_TOP - SeatPose.SEAT) / SIZE
const EDGE := SeatPose.TABLE_EDGE / SIZE
const REST_PAW := Vector3(-0.10, TABLE + 0.035, EDGE + 0.05)
const CARD_PAW := Vector3(0.135, TABLE + 0.075, EDGE + 0.03)
const YAWN_EVERY := 13.0    # sn

var cards := CardFan.new()
var grown := 1.0
var _play_left := 0.0
var _play_at := Vector3.ZERO
var _holds := 0.0

func _ready() -> void:
	cat_id = -1   # şatonun kedisinin haberleri bunu ilgilendirmez
	super()
	cards.name = "Cards"
	add_child(cards)
	_clock = randf() * YAWN_EVERY

func play_card(point: Vector3) -> void:
	_play_at = motion.root.affine_inverse() * point / SIZE
	_play_left = PLAY_TIME
	look_at_point(point)

func animate(delta: float) -> void:
	_play_left = maxf(_play_left - delta, 0.0)
	_holds = move_toward(_holds, 1.0 if cards.count > 0 else 0.0, delta * 5.0)
	super(delta)
	scale = Vector3.ONE * SIZE * maxf(grown, 0.01)

func _choose_clip(_at_once: bool) -> void:
	pass

func _step(_delta: float, _speed: float) -> void:
	pass

## 0-1-0: kâğıt atarken öne eğilmesi.
func _reaching() -> float:
	return sin(PI * _play_left / PLAY_TIME)

func _base_pose() -> void:
	pose = QuadPose.standing()
	var breath := sin(_clock * 1.9)
	var reach := _reaching()
	var yawn := smoothstep(0.0, 0.5, fmod(_clock, YAWN_EVERY)) * smoothstep(1.9, 1.3, fmod(_clock, YAWN_EVERY)) * (1.0 - reach)
	pose[QuadPose.GROUND] = Vector3(1.0, HIPS.y, 0.0)
	pose[QuadPose.BODY_TURN] = Vector3(-76.0 + 8.0 * reach, 0.0, sin(_clock * 0.7) * 2.0)
	pose[QuadPose.SPINE] = Vector3(6.0 + 7.0 * reach - 6.0 * yawn, 0.0, 0.0)
	pose[QuadPose.CHEST] = Vector3(10.0 + 1.5 * breath + 3.0 * reach - 6.0 * yawn, -8.0 * reach, 0.0)
	pose[QuadPose.HEAD] = Vector3(10.0 * _holds + 4.0 * reach - 26.0 * yawn, 12.0 * _holds * (1.0 - reach), sin(_clock * 0.45) * 4.0)
	# Miskin: göz kapakları hep yarı inik.
	pose[QuadPose.FACE] = Vector3(maxf(0.34 - 0.2 * reach, 0.9 * yawn), yawn, 0.0)
	var channels := CatClips.tail(112.0, 22.0 + 8.0 * sin(_clock * 1.3), 12.0 + 9.0 * sin(_clock * 1.3 - 0.9))
	for channel: int in channels:
		pose[channel] = channels[channel]

func _solve() -> void:
	rig.solve_body(pose, HIPS + Vector3(0.0, 0.0, 0.03 * _reaching()))
	var reach := _reaching()
	var tap := maxf(sin(_clock * 13.0), 0.0) * smoothstep(0.7, 0.9, sin(_clock * 0.6)) * (1.0 - reach)
	var right := (REST_PAW + Vector3.UP * 0.03 * tap).lerp(_play_at + Vector3.UP * 0.04, reach)
	rig.solve_leg(1, right, Quaternion(Vector3.RIGHT, 0.25 * reach))
	var left := (REST_PAW * Vector3(-1.0, 1.0, 1.0)).lerp(CARD_PAW + Vector3.UP * 0.004 * sin(_clock * 1.9), _holds)
	rig.solve_leg(0, left, Quaternion(Vector3.RIGHT, deg_to_rad(-62.0) * _holds))
	for leg: int in [2, 3]:
		var side := 1.0 - 2.0 * (leg % 2)
		var swing := sin(_clock * 2.1 + leg * 1.7) * 0.012
		rig.solve_leg(leg, rig.leg_joint(leg) + Vector3(0.035 * side, -0.035 + swing, 0.185), Quaternion(Vector3.RIGHT, deg_to_rad(-78.0)))
	rig.write()
	var paw := rig.at[QuadRig.L_FRONT_PAW]
	cards.visible = cards.count > 0
	cards.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(18.0), PI, 0.0)).scaled_local(Vector3.ONE * 0.85), paw + Vector3(0.0, 0.0, 0.02))
