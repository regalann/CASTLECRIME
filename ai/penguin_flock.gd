class_name PenguinFlock
extends Flock
## Penguenler yakındaki en uzun oyuncuyu anneleri sanıp tek sıra peşine takılır, adımları gürültü yapar.
## En uzun iki kişi boylarını eşitlerse şaşırıp dururlar. Balık oyalar. Kapıyı tıkayan sürü böyle götürülür.

enum State { CALM, FOLLOWING, CONFUSED, EATING }

const TAG := &"penguins"
const FISH := &"fish"
const HUDDLE: Array[Vector2] = [Vector2(0, 0), Vector2(0.8, 0.1), Vector2(-0.8, 0.1), Vector2(0.4, 0.8), Vector2(-0.4, 0.8), Vector2(1.2, 0.9)]

var _mother := 0
var _trail: Array[Vector3] = []   # annenin izi, en yenisi sonda
var _pause := INF                 # ilk kez götürülene kadar kapının önünden ayrılmazlar
var _steps := 0                   # henüz duyurulmamış adımlar
var _step_left := 0.0
var _bait := 0
var _left := 0.0

func hatch() -> Array[ObstacleCreature]:
	for i in CastleTuning.PENGUIN_COUNT:
		var penguin := Penguin.new()
		penguin.index = i
		members.append(penguin)
	return members

func line_up() -> void:
	for penguin: Penguin in members:
		penguin.global_position = _huddle(_rounds[0], penguin.index)

func _huddle(at: Vector3, index: int) -> Vector3:
	var offset := HUDDLE[index % HUDDLE.size()]
	return _keep_in(at + Vector3(offset.x, 0.0, offset.y).rotated(Vector3.UP, _yaw))

func think(delta: float) -> void:
	if state != State.EATING:
		_look_for_fish()
	if state != State.EATING:
		_choose_mother(delta)
	match state:
		State.CALM: _wander(delta)
		State.FOLLOWING: _follow(delta)
		State.CONFUSED: _stand(delta)
		State.EATING: _eat(delta)

# --- Anne ---

func _choose_mother(delta: float) -> void:
	var center := _center()
	var reach := CreatureTuning.PENGUIN_KEEP_RANGE if state == State.FOLLOWING else CreatureTuning.PENGUIN_RANGE
	var heights: Dictionary[int, float] = {}
	for body in _world.thieves.loose():
		var gap := center.distance_to(body.global_position)
		if gap <= CreatureTuning.PENGUIN_RANGE or (body.peer_id == _mother and gap <= reach):
			heights[body.peer_id] = snappedf(body.height, 0.01)
	if heights.is_empty():
		_mother = 0
		if state in [State.FOLLOWING, State.CONFUSED]:
			_left = CreatureTuning.PENGUIN_WAIT
			_pause = 0.0
			_set_state(State.CALM)
		return
	var leader := ObstacleRules.penguin_leader(heights)
	if leader == 0:
		_mother = 0
		_set_state(State.CONFUSED)
		return
	if leader != _mother:
		_steps = 0
		_mother = leader
		_trail = [center]
	_set_state(State.FOLLOWING)

## Anne durunca sıra ona yanaşıp bekler; herkes onun geçtiği yerden geçer.
func _follow(delta: float) -> void:
	var at := _world.thieves.body_of(_mother).global_position
	if _trail.is_empty() or _trail[-1].distance_to(at) > 0.25:
		_trail.append(at)
	var line := CreatureTuning.PENGUIN_FIRST_GAP + CreatureTuning.PENGUIN_GAP * members.size() + CreatureTuning.PENGUIN_KEEP_RANGE
	if _trail.size() > line / 0.25:
		_trail.remove_at(0)
	for penguin: Penguin in members:
		_waddle(penguin, _behind(at, CreatureTuning.PENGUIN_FIRST_GAP + CreatureTuning.PENGUIN_GAP * penguin.index), CreatureTuning.PENGUIN_SPEED, delta)
	# Adım adım duyurmak saniyede yirmi ses ve yirmi ağ iletisi ederdi.
	_step_left -= delta
	if _step_left <= 0.0 and _steps > 0:
		_step_left = CreatureTuning.PENGUIN_NOISE_TIME
		EventBus.noise_made.emit(_center(), CastleTuning.PENGUIN_STEP * _steps, EventBus.NoiseKind.OBSTACLE, 0)
		_steps = 0

## İz boyunca annenin `gap` metre gerisi.
func _behind(at: Vector3, gap: float) -> Vector3:
	var from := at
	for i in range(_trail.size() - 1, -1, -1):
		var piece := from.distance_to(_trail[i])
		if piece >= gap:
			return from.lerp(_trail[i], gap / piece)
		gap -= piece
		from = _trail[i]
	return from

## Yürütür ve adımlarını sayar.
func _waddle(penguin: Penguin, to: Vector3, speed: float, delta: float) -> bool:
	var from := penguin.global_position
	var arrived := penguin.travel(to, speed, delta, 0.25)
	penguin.stride += Vector2(penguin.global_position.x - from.x, penguin.global_position.z - from.z).length()
	if penguin.stride >= CreatureTuning.PENGUIN_STRIDE:
		penguin.stride -= CreatureTuning.PENGUIN_STRIDE
		_steps += 1
	return arrived

func _stand(delta: float) -> void:
	for penguin in members:
		penguin.halt(delta)

# --- Kendi başlarına ---

func _wander(delta: float) -> void:
	_left -= delta
	_pause -= delta
	if _left > 0.0 or _pause > 0.0:
		_stand(delta)
		return
	var arrived := true
	for penguin: Penguin in members:
		arrived = _waddle(penguin, _huddle(_rounds[_stop], penguin.index), CreatureTuning.PENGUIN_CALM_SPEED, delta) and arrived
	if arrived:
		_stop = (_stop + 1) % _rounds.size()
		_pause = CreatureTuning.PENGUIN_PAUSE

# --- Balık ---

func _look_for_fish() -> void:
	var found := _find_bait(FISH, _center(), CreatureTuning.PENGUIN_SMELL_RANGE)
	if found:
		_bait = found
		_mother = 0
		_left = CreatureTuning.PENGUIN_EAT_TIME
		_set_state(State.EATING)

func _eat(delta: float) -> void:
	if _world.baits.has(_bait) and _left > 0.0:
		var at: Vector3 = _world.baits[_bait].position
		for penguin: Penguin in members:
			var ring := Vector3(0, 0, 0.7).rotated(Vector3.UP, TAU * penguin.index / members.size())
			if _waddle(penguin, at + ring, CreatureTuning.PENGUIN_SPEED, delta):
				penguin.face(at, delta)
				if penguin.index == 0:
					_left -= delta
		return
	if _world.baits.has(_bait):
		_world.finish_bait(_bait)
	_left = CreatureTuning.PENGUIN_WAIT
	_pause = 0.0
	_set_state(State.CALM)
