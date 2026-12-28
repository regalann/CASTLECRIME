class_name Dragon
extends ObstacleCreature
## Hazinenin üstünde uyuyan ejderha. Horlarken hiçbir şey duymaz (rules/ gürültüyü örter), nefes alırken salondaki her sesi
## biriktirir. Önce tek gözünü açar, sonra uyanır: salondakiler elindekini düşürür, kükremesi şato sahibini kaldırır.
## Biri ince, biri kalın sesle yeterince ninni söylerse derin uykuya dalar.

enum State { BREATHING, SNORING, STIRRING, AWAKE }

const TAG := &"dragon"
const VIEW := "res://animation/dragon_view.tscn"
const MODEL := "res://assets/characters/dragon.glb"

var ear := CreatureEar.new()
## Ninninin ne kadarı söylendi, 0-1.
var lullaby := 0.0

var _zone: AABB
var _snoring := false
var _left := 0.0
var _thin_left := 0.0
var _deep_left := 0.0
var _deaf_left := 0.0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	_zone = p_world.level.global_transform * marker.zone
	_show(VIEW, MODEL)

func on_snore(on: bool) -> void:
	_snoring = on

func on_noise(at: Vector3, heard: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if state == State.AWAKE or not _in_hall(at):
		return
	if kind == EventBus.NoiseKind.VOICE and _sings(at, heard, peer_id):
		return
	if _deaf_left <= 0.0:
		ear.hear(heard, kind, peer_id)

## İnce veya kalın ses ninnidir; biri tek başına söylerse de uyandırmaz. Ortadaki sesler gürültüdür.
func _sings(at: Vector3, heard: float, peer_id: int) -> bool:
	var body := world.thieves.body_of(peer_id)
	if body == null or heard < 0.1 or global_position.distance_to(at) > CastleTuning.LULLABY_RANGE:
		return false
	var height := snappedf(body.height, 0.01)
	if ObstacleRules.is_thin_voice(height - 0.005):
		_thin_left = CreatureTuning.DRAGON_LULL_KEEP
	elif ObstacleRules.is_deep_voice(height + 0.005):
		_deep_left = CreatureTuning.DRAGON_LULL_KEEP
	else:
		return false
	return true

func think(delta: float) -> void:
	_deaf_left -= delta
	if state == State.AWAKE:
		_left -= delta
		if _left <= 0.0:
			ear.forget()
			EventBus.castle_cycle_hold_requested.emit(TAG, false)
			_set_state(State.BREATHING)
		return
	_lull(delta)
	ear.fade(delta, CreatureTuning.DRAGON_CALM_DECAY)
	if ear.alert >= CreatureTuning.DRAGON_WAKE_AT:
		_wake()
	elif ear.alert >= CreatureTuning.DRAGON_STIR_AT:
		_set_state(State.STIRRING)
	else:
		_set_state(State.SNORING if _snoring else State.BREATHING)

func _lull(delta: float) -> void:
	_thin_left -= delta
	_deep_left -= delta
	if _thin_left > 0.0 and _deep_left > 0.0:
		lullaby += delta / CastleTuning.LULLABY_TIME
	else:
		lullaby = maxf(lullaby - delta / CastleTuning.LULLABY_TIME, 0.0)
	if lullaby >= 1.0:
		lullaby = 0.0
		_deaf_left = CreatureTuning.DRAGON_DEEP_SLEEP
		ear.forget()
		world.gesture(self, &"soothed")

func _wake() -> void:
	_left = CreatureTuning.DRAGON_AWAKE_TIME
	lullaby = 0.0
	_set_state(State.AWAKE)
	EventBus.castle_cycle_hold_requested.emit(TAG, true)
	world.gesture(self, &"roar")
	for body in world.thieves.loose():
		if _in_hall(body.global_position):
			EventBus.drop_forced.emit(body.peer_id)
	EventBus.noise_made.emit(global_position, Tuning.METER_MAX, EventBus.NoiseKind.OBSTACLE, 0)

func _in_hall(at: Vector3) -> bool:
	return _zone.has_point(Vector3(at.x, clampf(at.y, _zone.position.y, _zone.end.y), at.z)) and absf(at.y - global_position.y) < _zone.size.y
