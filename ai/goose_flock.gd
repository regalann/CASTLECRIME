class_name GooseFlock
extends Flock
## Avludaki kaz sürüsü. Koşanın peşine takılıp bağırır, durulunca yatışır.
## Kısa oyuncudan kaçar, böylece kümese sürülebilir; uzun biri sürgüyü kapatınca orada kalır. Mısır oyalar.

enum State { GUARD, ALERT, CHASING, HERDED, EATING, PENNED }

const TAG := &"geese"
const CORN := &"corn"
const SLOTS: Array[Vector2] = [Vector2(0, 0), Vector2(-0.8, 0.9), Vector2(0.8, 1.0), Vector2(-0.35, 1.9), Vector2(1.1, 2.1)]

var _coop: AABB
var _pause := 0.0
var _latched := false
var _bait := 0
var _left := 0.0                              # yemin kalanı
var _target := 0
var _calm := 0.0                              # kovaladığı ne zamandır koşmuyor
var _fear_left := 0.0
var _coop_left := 0.0                         # kimse kovalamazken kümeste oyalandığı süre
var _running: Dictionary[int, float] = {}     # avluda ne kadardır koştuğu
var _runners: Dictionary[int, bool] = {}      # bu karede avluda koşanlar

func _init(world: Creatures, marker: LevelMarker) -> void:
	super(world, marker)
	_coop = world.level.global_transform * (marker.settings.coop as AABB)

func hatch() -> Array[ObstacleCreature]:
	for i in CastleTuning.GOOSE_COUNT:
		var goose := Goose.new()
		goose.index = i
		members.append(goose)
	return members

## Elebaşının arkasında dizili başlarlar.
func line_up() -> void:
	for goose: Goose in members:
		goose.global_position = _slot(_rounds[0], goose.index, _yaw)

## Sürgü kapanınca kümestekiler kilitli kalır.
func on_switch(closed: bool, _switch_id: int) -> void:
	_latched = closed
	for goose: Goose in members:
		goose.locked = closed and _is_home(goose)

func think(delta: float) -> void:
	_measure(delta)
	var free := _unlocked()
	for goose: Goose in members:
		if goose.locked:
			_rest_in_coop(goose, delta)
	if free.is_empty():
		_set_state(State.PENNED)
		return
	if state == State.PENNED:
		_set_state(State.GUARD)
	if state != State.EATING:
		_look_for_corn(free)
	if state != State.EATING:
		_look_for_herder(free, delta)
	if state in [State.GUARD, State.ALERT, State.CHASING]:
		_look_for_runner()
	match state:
		State.GUARD: _guard(free, delta)
		State.ALERT: _stare(free, delta)
		State.CHASING: _chase(free, delta)
		State.HERDED: _flee(free, delta)
		State.EATING: _eat(free, delta)

func _unlocked() -> Array[Goose]:
	var free: Array[Goose] = []
	free.assign(members.filter(func(g: Goose) -> bool: return not g.locked))
	return free

# --- Nöbet ---

func _guard(free: Array[Goose], delta: float) -> void:
	var leader := free[0]
	if _coop_left > 0.0 and _is_home(leader):
		_coop_left -= delta
		for goose in free:
			_rest_in_coop(goose, delta)
		return
	_pause -= delta
	if _pause <= 0.0 and leader.travel(_rounds[_stop], CreatureTuning.GOOSE_WALK_SPEED, delta, 0.3):
		_stop = (_stop + 1) % _rounds.size()
		_pause = CreatureTuning.GOOSE_PAUSE
	elif _pause > 0.0:
		leader.halt(delta)
	for i in range(1, free.size()):
		var goose := free[i]
		var at := _slot(leader.global_position, i, leader.rotation.y)
		if goose.flat_distance(at) > 0.5:
			goose.travel(at, CreatureTuning.GOOSE_FOLLOW_SPEED, delta, 0.3)
		else:
			goose.halt(delta)

func _slot(at: Vector3, index: int, yaw: float) -> Vector3:
	var offset := SLOTS[index % SLOTS.size()]
	return _keep_in(at + Vector3(offset.x, 0.0, offset.y).rotated(Vector3.UP, yaw))

func _rest_in_coop(goose: Goose, delta: float) -> void:
	goose.travel(_nest(goose), CreatureTuning.GOOSE_FOLLOW_SPEED, delta, 0.3)

func _nest(goose: Goose) -> Vector3:
	var share := (goose.index + 0.5) / members.size()
	var along_x := _coop.size.x > _coop.size.z
	var at := _coop.position + Vector3(_coop.size.x * (share if along_x else 0.5), 0.0, _coop.size.z * (0.5 if along_x else share))
	return at

# --- Koşan ---

func _measure(delta: float) -> void:
	_runners.clear()
	var known: Dictionary[int, bool] = {}
	for body in _world.thieves.loose():
		var id := body.peer_id
		known[id] = true
		if _world.pace.is_running(body) and _inside(_zone, body.global_position) and not _scares(body):
			_runners[id] = true
		_running[id] = clampf(_running.get(id, 0.0) + (delta if _runners.has(id) else -delta), 0.0, CreatureTuning.GOOSE_NOTICE_TIME)
	for id: int in _running.keys():
		if not known.has(id):
			_running.erase(id)

func _look_for_runner() -> void:
	var worst := 0
	for id in _running:
		if worst == 0 or _running[id] > _running[worst]:
			worst = id
	var level: float = _running.get(worst, 0.0)
	if level >= CreatureTuning.GOOSE_NOTICE_TIME and (state != State.CHASING or not _runners.has(_target)):
		if state != State.CHASING or worst != _target:
			_target = worst
			_calm = 0.0
			for goose: Goose in members:
				goose.honk_left = goose.index * 0.2
				goose.forget_path()
		_set_state(State.CHASING)
	elif state == State.GUARD and level >= CreatureTuning.GOOSE_ALERT_TIME:
		_target = worst
		_set_state(State.ALERT)
	elif state == State.ALERT and level <= 0.0:
		_set_state(State.GUARD)

## Kovalamadan önce başlarını kaldırıp bakarlar; yürümeye geçene son uyarı.
func _stare(free: Array[Goose], delta: float) -> void:
	var body := _world.thieves.body_of(_target)
	for goose in free:
		goose.halt(delta)
		if body:
			goose.face(body.global_position, delta)

func _chase(free: Array[Goose], delta: float) -> void:
	var body := _world.thieves.body_of(_target)
	_calm = 0.0 if _runners.has(_target) else _calm + delta
	if body == null or not _world.thieves.is_loose(_target) or _calm >= CreatureTuning.GOOSE_CALM_TIME:
		_target = 0
		_set_state(State.GUARD)
		return
	for goose in free:
		var ring := Vector3(0, 0, 0.9).rotated(Vector3.UP, TAU * goose.index / members.size())
		var at := _keep_in(body.global_position + ring)
		if goose.travel(at, CreatureTuning.GOOSE_CHASE_SPEED, delta, 0.3):
			goose.face(body.global_position, delta)
		goose.honk_left -= delta
		if goose.honk_left <= 0.0:
			goose.honk_left += 1.0
			var bites := goose.global_position.distance_to(body.global_position) < CreatureTuning.GOOSE_PECK_RANGE
			_world.gesture(goose, &"peck" if bites else &"honk")
			EventBus.noise_made.emit(goose.global_position, CastleTuning.GOOSE_HONK, EventBus.NoiseKind.OBSTACLE, 0)

# --- Kısa boylu çoban ---

func _look_for_herder(free: Array[Goose], delta: float) -> void:
	_fear_left -= delta
	for goose in free:
		if _herder_of(goose):
			_fear_left = CreatureTuning.GOOSE_FEAR_TIME
			break
	if _fear_left > 0.0:
		_target = 0
		_set_state(State.HERDED)
	elif state == State.HERDED:
		_coop_left = CreatureTuning.GOOSE_COOP_TIME
		_set_state(State.GUARD)

## Boy ağdan yuvarlanarak gelir; sınırdaki 1,40 kısa sayılır.
func _scares(body: PlayerBody) -> bool:
	return ObstacleRules.herds_geese(body.height - 0.005)

func _herder_of(goose: Goose) -> PlayerBody:
	var found: PlayerBody = null
	var nearest := CreatureTuning.GOOSE_FEAR_RANGE
	for body in _world.thieves.loose():
		var gap := goose.global_position.distance_to(body.global_position)
		if gap < nearest and _scares(body):
			found = body
			nearest = gap
	return found

func _flee(free: Array[Goose], delta: float) -> void:
	var center := Vector3.ZERO
	for goose in free:
		center += goose.global_position / free.size()
	for goose in free:
		if _is_home(goose):
			_rest_in_coop(goose, delta)
			continue
		goose.refuge_left -= delta
		var herder := _herder_of(goose)
		if herder == null and _near_open_coop(goose) and free.any(_is_home):
			goose.refuge = _nest(goose)  # içeri girenlerin peşinden gider
		elif herder and (goose.refuge_left <= 0.0 or goose.refuge == Vector3.INF):
			goose.refuge = _away(goose, herder.global_position, center)
			goose.refuge_left = CreatureTuning.REPATH_TIME
		if goose.refuge == Vector3.INF:
			goose.halt(delta)
		elif goose.travel(goose.refuge, CreatureTuning.GOOSE_FLEE_SPEED, delta, 0.2):
			goose.refuge = Vector3.INF

## Çobandan uzağa kaçar; ters yönde değilse kümesin kapısını yeğler, yakınsa doğrudan girer.
func _away(goose: Goose, threat: Vector3, center: Vector3) -> Vector3:
	var here := goose.global_position
	var away := _flat(here - threat)
	var home := Vector3.ZERO
	var path := goose.route(_nest(goose))
	if not _latched and path.size() > 1:
		home = _flat(path[1] - here)
		if away.dot(home) > -0.3 and _near_open_coop(goose):
			return _nest(goose)
	var flock := _flat(center - here)
	var best := here
	var best_score := -INF
	for i in 16:
		var way := Vector3(0, 0, 1).rotated(Vector3.UP, TAU * i / 16.0)
		var at := here + way * CreatureTuning.GOOSE_FLEE_STEP
		if not _inside(_zone, at) or not goose.can_stand(at):
			continue
		var score := way.dot(away) + CreatureTuning.GOOSE_HOME_PULL * way.dot(home) + CreatureTuning.GOOSE_FLOCK_PULL * way.dot(flock)
		if score > best_score:
			best = at
			best_score = score
	return best

# --- Mısır ---

func _look_for_corn(free: Array[Goose]) -> void:
	var from := free[0].global_position
	var found := _find_bait(CORN, from, CreatureTuning.GOOSE_SMELL_RANGE, _zone)
	if found == 0:
		found = _find_bait(CORN, from, CreatureTuning.GOOSE_SMELL_RANGE, _coop)
	if found:
		_bait = found
		_left = CreatureTuning.GOOSE_EAT_TIME
		_target = 0
		_set_state(State.EATING)

func _eat(free: Array[Goose], delta: float) -> void:
	if not _world.baits.has(_bait):
		_set_state(State.GUARD)
		return
	var at: Vector3 = _world.baits[_bait].position
	var arrived := false
	for goose in free:
		var ring := Vector3(0, 0, 0.55).rotated(Vector3.UP, TAU * goose.index / members.size())
		if goose.travel(at + ring, CreatureTuning.GOOSE_CORN_SPEED, delta, 0.25):
			goose.face(at, delta)
			arrived = true
	if arrived:
		_left -= delta
	if _left <= 0.0:
		_world.finish_bait(_bait)
		_coop_left = CreatureTuning.GOOSE_COOP_TIME
		_set_state(State.GUARD)

# --- Yer ---

func _is_home(goose: Goose) -> bool:
	return _inside(_coop, goose.global_position)

func _near_open_coop(goose: Goose) -> bool:
	var at := goose.global_position
	return not _latched and goose.flat_distance(at.clamp(_coop.position, _coop.end)) < CreatureTuning.GOOSE_NEAR_COOP

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z).normalized()
