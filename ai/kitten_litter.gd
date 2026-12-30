class_name KittenLitter
extends Flock
## Kedinin yavruları (NightRules.KITTENS): annelerinin yanında uyur, yakından yürüyünce ondan önce uyanıp en yakın
## hırsızın peşine takılırlar. Miyavladıkça sayaç inmez. Annelerinin yanına götürülünce, süt bulunca, uzun biri
## korkutunca ve peşindeki koşup kaçınca ya da saklanınca yatağa dönerler.

enum State { SLEEPING, FOLLOWING, DRINKING, HOMING }

const TAG := &"kittens"
const ID := 9002

var ear := CreatureEar.new()

var _bed: Vector3
var _target := 0
var _lost := 0.0       # peşindekini ne zamandır bulamıyor
var _strayed := false  # yataktan uzaklaştılar; annelerine yaklaşınca kıvrılırlar
var _full := 0.0       # bu kadar daha uyanmazlar
var _mew_left := 0.0
var _bait := 0
var _left := 0.0

func _init(world: Creatures, marker: LevelMarker) -> void:
	super(world, marker)
	obstacle_id = ID
	tag = TAG
	_bed = marker.global_position

func hatch() -> Array[ObstacleCreature]:
	for i in CastleTuning.KITTEN_COUNT:
		var kitten := Kitten.new()
		kitten.index = i
		kitten.litter = self
		members.append(kitten)
	return members

func line_up() -> void:
	for kitten: Kitten in members:
		kitten.global_position = _nook(kitten.index)
		kitten.rotation.y = _yaw + 0.9 * (kitten.index - 1)

## Annesinin önündeki yeri.
func _nook(index: int) -> Vector3:
	return _bed + Vector3(0.42 * (index - 1), 0.0, -0.62 - 0.1 * (index % 2)).rotated(Vector3.UP, _yaw)

func hear(heard: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if state == State.SLEEPING and _full <= 0.0 and kind != EventBus.NoiseKind.CAT:
		ear.hear(heard, kind, peer_id)

func think(delta: float) -> void:
	ear.fade(delta, CreatureTuning.KITTEN_CALM_DECAY)
	_full = maxf(_full - delta, 0.0)
	if state == State.FOLLOWING:
		_look_for_milk()
	if state in [State.FOLLOWING, State.DRINKING] and _giant_near():
		_go_home()
	match state:
		State.SLEEPING:
			for kitten in members:
				kitten.halt(delta)
			if ear.alert >= CreatureTuning.KITTEN_WAKE_AT:
				_wake()
		State.FOLLOWING: _follow(delta)
		State.DRINKING: _drink(delta)
		State.HOMING: _return(delta)

# --- Peşine takılma ---

func _wake() -> void:
	_target = _nearest(CreatureTuning.KITTEN_RANGE)
	ear.forget()
	if _target == 0:
		return
	_lost = 0.0
	_strayed = false
	_mew_left = CastleTuning.KITTEN_MEW_TIME * 0.5
	_set_state(State.FOLLOWING)

func _nearest(reach: float) -> int:
	var center := _center()
	var best := 0
	for body in _world.thieves.loose():
		var gap := center.distance_to(body.global_position)
		if gap <= reach:
			reach = gap
			best = body.peer_id
	return best

func _follow(delta: float) -> void:
	var center := _center()
	var body := _world.thieves.body_of(_target)
	if body == null or not _world.thieves.is_loose(_target) or center.distance_to(body.global_position) > CreatureTuning.KITTEN_KEEP_RANGE:
		_target = _nearest(CreatureTuning.KITTEN_RANGE)
		_lost += delta
		for kitten in members:
			kitten.halt(delta)
		if _lost >= CreatureTuning.KITTEN_LOST_TIME and _target == 0:
			_go_home()
		return
	_lost = 0.0
	for kitten: Kitten in members:
		if kitten.travel(body.global_position, CreatureTuning.KITTEN_SPEED, delta, 0.8 + 0.45 * kitten.index):
			kitten.face(body.global_position, delta)
	_mew_left -= delta
	if _mew_left <= 0.0:
		_mew_left = CastleTuning.KITTEN_MEW_TIME
		EventBus.noise_made.emit(members[0].global_position, mew(), EventBus.NoiseKind.OBSTACLE, 0)
	var from_bed := center.distance_to(_bed)
	_strayed = _strayed or from_bed > CreatureTuning.KITTEN_STRAY
	if _strayed and from_bed < CreatureTuning.KITTEN_HOME_RANGE:
		_go_home()

## Peşindeyken sayacın inmesini tam karşılar.
func mew() -> float:
	return NoiseRules.meter_decay(_world.level.players) * CastleTuning.KITTEN_MEW_TIME

func _giant_near() -> bool:
	var center := _center()
	return _world.thieves.loose().any(func(body: PlayerBody) -> bool:
		return HeightRules.scares_cat(snappedf(body.height, 0.01)) and center.distance_to(body.global_position) <= CreatureTuning.KITTEN_SCARE_RANGE)

# --- Süt ve dönüş ---

func _look_for_milk() -> void:
	_bait = _find_bait(CastleCat.MILK, _center(), CreatureTuning.KITTEN_SMELL_RANGE)
	if _bait:
		_target = 0
		_left = CreatureTuning.KITTEN_DRINK_TIME
		_set_state(State.DRINKING)

func _drink(delta: float) -> void:
	if not _world.baits.has(_bait):
		_go_home()
		return
	var at: Vector3 = _world.baits[_bait].position
	for kitten: Kitten in members:
		var place := at + Vector3(0, 0, 0.3).rotated(Vector3.UP, TAU * kitten.index / members.size())
		if kitten.travel(place, CreatureTuning.KITTEN_SPEED, delta, 0.12):
			kitten.face(at, delta)
	_left -= delta
	if _left <= 0.0:
		_world.finish_bait(_bait)
		_go_home()

func _go_home() -> void:
	_target = 0
	for kitten in members:
		kitten.forget_path()
	_set_state(State.HOMING)

func _return(delta: float) -> void:
	var home := true
	for kitten: Kitten in members:
		home = kitten.travel(_nook(kitten.index), CreatureTuning.KITTEN_HOME_SPEED, delta) and home
	if home:
		ear.forget()
		_full = CreatureTuning.KITTEN_FULL_TIME
		_set_state(State.SLEEPING)
