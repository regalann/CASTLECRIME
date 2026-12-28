class_name SoldierSquad
extends Flock
## Kurmalı askerler heykel oyunu oynatır: müzik çalarken tören yürüyüşü yapar, susunca durup kıpırdayanı arar.
## Müziği rules/ çalar (castle_cycle_changed: açık, müzik sustu demektir). Anahtarı çekilen asker o gün bir daha yürümez.

enum State { MARCHING, WATCHING, ALARM, UNWOUND }

const TAG := &"soldiers"

var _silent_for := 0.0
var _caught: Dictionary[int, bool] = {}   # bu sessizlikte yakalananlar
var _stood: Dictionary[int, Vector3] = {} # kıpırdayıp kıpırdamadığı bu yere göre ölçülür
var _length := 0.0

func _init(world: Creatures, marker: LevelMarker) -> void:
	super(world, marker)
	for i in _rounds.size():
		_length += _rounds[i].distance_to(_rounds[(i + 1) % _rounds.size()])

func hatch() -> Array[ObstacleCreature]:
	for i in CreatureTuning.SOLDIER_COUNT:
		var soldier := ToySoldier.new()
		soldier.index = i
		members.append(soldier)
	return members

## Tur boyunca eşit aralıkla.
func line_up() -> void:
	for soldier: ToySoldier in members:
		soldier.lap = _length * soldier.index / members.size()
		var spot := _along(soldier.lap)
		soldier.global_position = Vector3(spot.x, spot.y, spot.z)
		soldier.rotation.y = spot.w

func show_state(value: int) -> void:
	state = value
	for soldier: ToySoldier in members:
		soldier.state = State.UNWOUND if soldier.unwound else value

func show_unwound(member_id: int, unwound: bool) -> void:
	for soldier: ToySoldier in members:
		if soldier.member_id == member_id:
			soldier.unwound = unwound
	show_state(state)

func on_music(silent: bool) -> void:
	_silent_for = 0.0
	_caught.clear()
	_stood.clear()
	_set_state(State.WATCHING if silent else State.MARCHING)

## Host'ta: oyuncu bu askerin anahtarını çekti.
func pull_key(member_id: int) -> void:
	show_unwound(member_id, true)
	EventBus.obstacle_state_changed.emit(member_id, TAG, State.UNWOUND)

func think(delta: float) -> void:
	if state == State.MARCHING:
		_march(delta)
		return
	for soldier in members:
		soldier.halt(delta)
	_silent_for += delta
	if _silent_for < CastleTuning.FREEZE_GRACE:
		return
	for body in _world.thieves.loose():
		var at := body.global_position
		if not _stood.has(body.peer_id):
			_stood[body.peer_id] = at
		if not _caught.has(body.peer_id) and _stood[body.peer_id].distance_to(at) > CreatureTuning.SOLDIER_MOVING and _inside(_zone, at):
			var witness := _witness(body)
			if witness:
				_caught[body.peer_id] = true
				_set_state(State.ALARM)
				_world.gesture(witness, &"look_at_point", [body.global_position + Vector3.UP * body.body_height])
				_world.gesture(witness, &"trumpet")
				EventBus.noise_made.emit(witness.global_position, CastleTuning.SOLDIER_NOISE, EventBus.NoiseKind.OBSTACLE, 0)

## Onu gören en yakın kurulu asker. Başları her yöne döner; yalnızca eşya ve duvar saklar.
func _witness(body: PlayerBody) -> ToySoldier:
	var best: ToySoldier = null
	var nearest := CreatureTuning.SOLDIER_RANGE
	var chest := body.global_position + Vector3.UP * body.body_height * 0.7
	for soldier: ToySoldier in members:
		var gap := soldier.flat_distance(chest)
		if not soldier.unwound and gap < nearest and soldier.clear_line(soldier.global_position + Vector3.UP * ToySoldier.EYE, chest):
			best = soldier
			nearest = gap
	return best

func _march(delta: float) -> void:
	for soldier: ToySoldier in members:
		if soldier.unwound:
			soldier.halt(delta)
			continue
		soldier.lap = fposmod(soldier.lap + CreatureTuning.SOLDIER_SPEED * delta, _length)
		var spot := _along(soldier.lap)
		soldier.travel(Vector3(spot.x, spot.y, spot.z), CreatureTuning.SOLDIER_SPEED * 1.3, delta, 0.05)

## Turun üstünde, başından `gap` metre ilerideki yer ve yürüyüş yönü.
func _along(gap: float) -> Vector4:
	gap = fposmod(gap, _length)
	for i in _rounds.size():
		var from := _rounds[i]
		var to := _rounds[(i + 1) % _rounds.size()]
		var piece := from.distance_to(to)
		if gap <= piece:
			var at := from.lerp(to, gap / piece)
			return Vector4(at.x, at.y, at.z, atan2(from.x - to.x, from.z - to.z))
		gap -= piece
	return Vector4(_rounds[0].x, _rounds[0].y, _rounds[0].z, 0.0)
