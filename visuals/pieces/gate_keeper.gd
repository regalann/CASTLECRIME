class_name GateKeeper
extends WatchingEyes
## Boy kapısının bekçisi: ölçü çubuğunun üstündeki baykuş. Başıyla geleni izler, ölçerken eğilip kanadını uzatır, boyu
## yanlışsa başını iki yana sallar. Kapı açılınca kanat çırpıp çubuğu yukarı kaldırır, geçeni selamlar. Kapı anahtarla
## hep açık kaldıysa işi biter, uyuklar.

const BAR := "height_bar"
const HEAD := Vector2(1.15, 0.50)    # rad, başın yana ve yukarı en çok dönüşü
const HEAD_FOLLOW := 5.0             # 1/sn
const TAG_AHEAD := 0.022              # m, yazının levhanın önünde durduğu yer
const UP := 2.58                     # m, kapı açıkken çubuğun yüksekliği; baykuş tabelaya değmez
const LIFT_TIME := 0.7               # sn, çubuğun kalkması ve inmesi
const FLAP := 5.5                    # 1/sn, kanat çırpması
const SHAKE_TIME := 1.5              # sn, "olmaz" diye başını sallaması
const SHAKE := 0.60                  # rad
const SALUTE_TIME := 1.4             # sn
const LEAN := 0.24                   # rad, ölçerken öne eğilmesi
const LIDS: Dictionary[int, float] = { LockedDoor.LISTENING: -0.30, LockedDoor.REFUSING: 0.24, LockedDoor.UNLOCKED: 0.62 }

var _pole: Node3D
var _body: Node3D
var _wings: Dictionary[int, Node3D] = {}   # yan (1 sağdaki) -> kanat
var _spread: Dictionary[int, float] = { 1: 0.0, -1: 0.0 }
var _head := Vector2.ZERO            # rad, (yan, yukarı)
var _tilt := 0.0                     # rad
var _tilt_goal := 0.0
var _lean := 0.0                     # rad
var _lift := 0.0                     # 0 inik, 1 kalkık
var _path := 0.0                     # m, çubuğun kalkacağı yol
var _state := 0
var _since := 0.0                    # sn, bu hâle geçeli

static func fit(gate: HeightGate) -> GateKeeper:
	var bar := gate.find_child(BAR, true, false)
	for child in bar.get_children():
		if child is GateKeeper:
			return child
	var keeper := GateKeeper.new()
	keeper._pole = bar.find_child("bar_pole", true, false)
	keeper._body = bar.find_child("keeper", true, false)
	keeper._wings = { 1: bar.find_child("wing_right", true, false), -1: bar.find_child("wing_left", true, false) }
	keeper._shut = 1.42
	keeper._path = maxf(UP - gate.wanted, 0.0)
	keeper._watch(bar.find_child("keeper_head", true, false))
	var moving: Array[Node3D] = [keeper._pole, keeper._body, keeper._face]
	moving.append_array(keeper._wings.values())
	var tag: Node3D = bar.find_child("bar_tag", true, false)
	tag.add_child(_number(gate.wanted))
	moving.append(tag)
	_no_shadow(moving)
	bar.add_child(keeper)
	return keeper

## İstenen boy çubuğun üstünde de yazar: kapının ortasına bakan, tepedeki tabelayı görmeden okur.
static func _number(wanted: float) -> Label3D:
	var text := Label3D.new()
	text.text = ("%.2f m" % wanted).replace(".", ",")
	text.font_size = 96
	text.pixel_size = 0.00128
	text.position = Vector3(0.0, 0.0, TAG_AHEAD)
	text.modulate = Color(1.0, 0.93, 0.72)
	text.outline_modulate = Color(0.2, 0.1, 0.05)
	text.outline_size = 24
	return text

func _act(delta: float, state: int) -> void:
	_since = _since + delta if state == _state else 0.0
	_state = state
	var up := _door != null and _door.is_passable()
	var moving := up and _lift < 1.0 or not up and _lift > 0.0
	_lift = move_toward(_lift, 1.0 if up else 0.0, delta / LIFT_TIME)
	_pole.position.y = _path * smoothstep(0.0, 1.0, _lift)
	_turn_head(delta)
	_lean = lerpf(_lean, LEAN if state == LockedDoor.LISTENING else 0.0, 1.0 - exp(-HEAD_FOLLOW * delta))
	_body.basis = Basis(Vector3.RIGHT, _lean)
	_wave(delta, moving)
	super(delta, state)

func _turn_head(delta: float) -> void:
	var goal := Vector2.ZERO
	var who := nearest(_body)
	if _state == LockedDoor.UNLOCKED:
		goal = Vector2(0.0, -0.30)
	elif who:
		goal = head_angle(_eyes_of(who))
	_head = _head.lerp(goal, 1.0 - exp(-HEAD_FOLLOW * delta))
	if _wait <= delta:   # her kırpmada başını başka yana yatırır
		_tilt_goal = [0.0, 0.0, 0.26, -0.26].pick_random()
	_tilt = lerpf(_tilt, 0.0 if _state in [LockedDoor.LISTENING, LockedDoor.REFUSING] else _tilt_goal, 1.0 - exp(-HEAD_FOLLOW * delta))
	var no := 0.0
	if _state == LockedDoor.REFUSING and _since < SHAKE_TIME:
		no = sin(_since * TAU * 2.0) * SHAKE * (1.0 - _since / SHAKE_TIME)
	_pose_head(no)

## Başın dünyada `point`e dönmesi için gereken açı; kalanını gözler tamamlar.
func head_angle(point: Vector3) -> Vector2:
	return angle_to(_body.to_local(point) - _face.position, HEAD)

func _pose_head(shake: float) -> void:
	_face.basis = Basis.from_euler(Vector3(-_head.y, _head.x + shake, -_tilt))

## Kanatlar: çubuk kıpırdarken çırpar, ölçerken biri ileri uzanır, açılınca sağdaki selam verir.
func _wave(delta: float, moving: bool) -> void:
	for side in _wings:
		var goal := 0.0
		if moving:
			goal = 1.35 + 0.75 * sin(_since * TAU * FLAP)
		elif _state == LockedDoor.LISTENING:
			goal = 1.45 if side == 1 else 0.35
		elif _state == LockedDoor.REFUSING and _since < SHAKE_TIME:
			goal = 0.75 + 0.20 * sin(_since * TAU * 4.0)
		elif _state == Door.OPEN and side == 1 and _since < LIFT_TIME + SALUTE_TIME:
			goal = 2.25
		_spread[side] = lerpf(_spread[side], goal, 1.0 - exp(-(30.0 if moving else 9.0) * delta))
		_wings[side].basis = wing(side, _spread[side])

## Yana açılan kanat aynı anda kendi boyunca da döner: geniş yüzü öne bakar.
static func wing(side: int, spread: float) -> Basis:
	return Basis(Vector3.BACK, side * spread) * Basis(Vector3.UP, -side * smoothstep(0.0, 1.0, spread) * 1.35)

func _lid(state: int) -> float:
	return LIDS.get(state, 0.0)
