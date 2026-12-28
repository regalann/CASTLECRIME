class_name Ghost
extends ObstacleCreature
## Utangaç hayalet. Ona bakan varken donar; kimse bakmazken eşya taşıyanın arkasından yaklaşır, dokununca elindekini
## kapıp başka odaya götürür. Götürürken uzun uzun bakılırsa bırakır. Avizesi yanan odaya giremez.

enum State { ROAMING, APPROACHING, FROZEN, CARRYING, FLEEING }

const TAG := &"ghost"
const VIEW := "res://animation/ghost_view.tscn"
const MODEL := "res://assets/characters/ghost.glb"
const MIDDLE := 1.1

var _rounds: Array[Vector3] = []
var _stop := 0
var _lit: Dictionary[StringName, bool] = {}
var _carrying := false
var _drop_at: Vector3
var _dash_left := 0.0    # kaptığı anda sevinçten bakışa aldırmaz
var _watched := 0.0      # üst üste ne kadardır bakılıyor
var _unwatched := 0.0
var _rest_left := 0.0    # kaptıktan veya kaçtıktan sonra kimseye yaklaşmadığı süre
var _target := 0
var _think_left := 0.0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	for point in marker.path:
		_rounds.append(p_world.level.global_transform * point)
	_show(VIEW, MODEL)

func on_switch(on: bool, switch_id: int) -> void:
	var switches := world.level.markers(LevelMarker.Kind.SWITCH)
	if switch_id < 0 or switch_id >= switches.size():
		return
	var room: StringName = switches[switch_id].settings.get("room", &"")
	if on:
		_lit[room] = true
	else:
		_lit.erase(room)
	if on and world.level.room_at(global_position) == room:
		_target = 0
		_unwatched = 0.0
		if _carrying:
			_let_go()
		_rest_left = CreatureTuning.GHOST_REST
		_stop = _nearest_dark_point()
		forget_path()
		_set_state(State.FLEEING)

func think(delta: float) -> void:
	_rest_left -= delta
	_dash_left -= delta
	if state == State.FLEEING:  # ışıktan kaçarken bakışa aldırmaz
		if travel(_rounds[_stop], CreatureTuning.GHOST_FLEE_SPEED, delta, 0.4):
			_set_state(State.ROAMING)
		return
	if _dash_left <= 0.0 and _is_watched():
		_watched += delta
		_unwatched = 0.0
	else:
		_unwatched += delta
	if _watched > 0.0 and _unwatched < CreatureTuning.GHOST_THAW_TIME:
		halt(delta)
		_set_state(State.FROZEN)
		if _carrying and _watched >= CreatureTuning.GHOST_SHAME_TIME:
			_let_go()
		return
	_watched = 0.0
	if _carrying:
		_carry(delta)
		return
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = CreatureTuning.GHOST_THINK_TIME
		_target = _choose_target()
	var body := world.thieves.body_of(_target)
	if body and world.thieves.is_loose(_target):
		_creep(body, delta)
	else:
		_roam(delta)

# --- Gezme ---

func _roam(delta: float) -> void:
	_set_state(State.ROAMING)
	if _is_lit(_rounds[_stop]) or travel(_rounds[_stop], CreatureTuning.GHOST_ROAM_SPEED, delta, 0.4):
		_stop = (_stop + 1) % _rounds.size()
	_stay_dark()

func _nearest_dark_point() -> int:
	var best := 0
	var best_length := INF
	for i in _rounds.size():
		var length := path_length(_rounds[i])
		if not _is_lit(_rounds[i]) and length < best_length:
			best = i
			best_length = length
	return best

func _is_lit(at: Vector3) -> bool:
	return not _lit.is_empty() and _lit.has(world.level.room_at(at))

## Yolu aydınlık odadan geçiyorsa kapısında geri döner.
func _stay_dark() -> void:
	if _is_lit(global_position):
		_stop = _nearest_dark_point()
		_target = 0
		_rest_left = CreatureTuning.GHOST_REST * 0.5
		forget_path()
		_set_state(State.FLEEING)

# --- Yaklaşma ve kapma ---

## Üstünde eşya olan, karanlıktaki en yakın hırsız.
func _choose_target() -> int:
	if _rest_left > 0.0:
		return 0
	var best := 0
	var best_length := CreatureTuning.GHOST_RANGE
	for body in world.thieves.loose():
		if not world.thieves.carries_loot(body.peer_id) or _is_lit(body.global_position):
			continue
		var length := path_length(body.global_position)
		if length < best_length:
			best = body.peer_id
			best_length = length
	return best

func _creep(body: PlayerBody, delta: float) -> void:
	_set_state(State.APPROACHING)
	var at := body.global_position
	travel(at, CastleTuning.GHOST_SPEED, delta, 0.5)
	_stay_dark()
	if state != State.APPROACHING or flat_distance(at) > CreatureTuning.GHOST_TOUCH_RANGE or absf(at.y - global_position.y) > 1.5:
		return
	_carrying = true
	_dash_left = CreatureTuning.GHOST_DASH_TIME
	_target = 0
	_drop_at = _far_place()
	forget_path()
	world.gesture(self, &"snatch")
	EventBus.item_snatched.emit(body.peer_id, obstacle_id)
	_set_state(State.CARRYING)

func _carry(delta: float) -> void:
	_set_state(State.CARRYING)
	if travel(_drop_at, CreatureTuning.GHOST_CARRY_SPEED, delta, 0.4):
		_let_go()
		_set_state(State.ROAMING)
	else:
		_stay_dark()
		if state == State.FLEEING:
			_let_go()

func _let_go() -> void:
	_carrying = false
	_rest_left = CreatureTuning.GHOST_REST
	EventBus.snatch_ended.emit(obstacle_id, global_position)

## Başka bir odada, çok uzak olmayan ve karanlık bir devriye noktası.
func _far_place() -> Vector3:
	var here := world.level.room_at(global_position)
	var best := _rounds[_stop]
	var best_gap := INF
	for marker in world.level.markers(LevelMarker.Kind.PATROL):
		var at := marker.global_position
		if marker.room == here or _is_lit(at):
			continue
		var gap := absf(path_length(at) - CreatureTuning.GHOST_CARRY_DISTANCE)
		if gap < best_gap:
			best = at
			best_gap = gap
	return best

# --- Bakış ---

## Biri yüzünü ona dönmüş ve arada duvar yoksa. Yalnızca yatay yöne bakılır; başını eğen de bakıyor sayılır.
func _is_watched() -> bool:
	var middle := global_position + Vector3.UP * MIDDLE
	for body in world.thieves.loose():
		var to := middle - body.global_position
		if absf(to.y) > 4.0 or Vector2(to.x, to.z).length() > CreatureTuning.GHOST_SEEN_RANGE:
			continue
		var off := absf(angle_difference(body.global_rotation.y, atan2(-to.x, -to.z)))
		if rad_to_deg(off) <= CreatureTuning.GHOST_SEEN_HALF_FOV and clear_line(body.global_position + Vector3.UP * body.eye_height(), middle):
			return true
	return false
