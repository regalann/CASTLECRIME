class_name Guest
extends ObstacleCreature
## Sahibin misafiri (NightRules.GUEST): uykusu kaçmış, elinde mumla odaları gezer. Hırsızı görünce çığlık atıp kaçar,
## kimseyi yakalamaz. Boyu kısa olanı çocuk sanıp el sallar, devi görünce ve kafasına eşya yiyince bayılır.
## Çığlığı sayacı doldurur, uyanık sahibi de oraya çağırır.

enum State { STROLLING, GREETING, SCREAMING, FLEEING, FAINTED }

const TAG := &"guest"
## Engel noktalarının kimlikleriyle ve askerlerinkilerle (1000 ve üstü) çakışmaz.
const ID := 9001
const VIEW := "res://animation/guest_view.tscn"
const MODEL := "res://assets/characters/owner.glb"
const HALF_FOV := 60.0       # derece
const EYE := 1.6

var _solid := StaticBody3D.new()   # atılan eşyanın çarptığı gövde
var _left := CreatureTuning.GUEST_PAUSE
var _stop := Vector3.INF           # gittiği yer; INF ise duruyor
var _calm := 0.0                   # bu kadar daha kimseyi fark etmez
var _notice: Dictionary[int, float] = {}
var _greeted: Dictionary[int, float] = {}  # oyuncu -> yeniden el sallamasına kalan
var _friend := 0
var _scare: Vector3
var _running := false
var _random := RandomNumberGenerator.new()

## Soyguna oyuncuların girdiği yerden en uzak odada başlar.
static func first_stop(level: Level) -> LevelMarker:
	var spawns := level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	var best: LevelMarker = null
	var farthest := -1.0
	for marker in level.markers(LevelMarker.Kind.PATROL):
		var gap := marker.global_position.distance_to(spawns[0].global_position) if spawns else 0.0
		if gap > farthest:
			farthest = gap
			best = marker
	return best

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	name = "Guest"
	obstacle_id = ID
	tag = TAG
	_random.seed = hash([p_world.level.night_seed, "guest"])
	_show(VIEW, MODEL)
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = CreatureTuning.OWNER_GIRTH
	shape.shape.height = CreatureTuning.OWNER_TALL
	_solid.position.y = CreatureTuning.OWNER_TALL * 0.5
	_solid.collision_layer = BodyTuning.LAYER_CREATURE
	_solid.collision_mask = 0
	_solid.add_child(shape)
	add_child(_solid)

func think(delta: float) -> void:
	_left -= delta
	_calm = maxf(_calm - delta, 0.0)
	for id: int in _greeted:
		_greeted[id] -= delta
	match state:
		State.STROLLING:
			var seen := _look_around(delta)
			if seen:
				_meet(seen)
			else:
				_stroll(delta)
		State.GREETING: _greet(delta)
		State.SCREAMING:
			halt(delta)
			face(_scare, delta)
			if _left <= 0.0:
				_run_away()
		State.FLEEING: _flee(delta)
		State.FAINTED:
			halt(delta)
			if _left <= 0.0:
				_calm = CreatureTuning.GUEST_CALM_TIME
				_rest()

# --- Gezinti ---

func _rest() -> void:
	_stop = Vector3.INF
	_left = CreatureTuning.GUEST_PAUSE
	_notice.clear()
	_set_state(State.STROLLING)

func _stroll(delta: float) -> void:
	if _stop == Vector3.INF:
		halt(delta)
		if _left <= 0.0:
			_stop = _somewhere_else()
	elif travel(_stop, CreatureTuning.GUEST_WALK_SPEED, delta):
		_stop = Vector3.INF
		_left = CreatureTuning.GUEST_PAUSE

## Yürüyerek varabildiği rastgele başka bir oda.
func _somewhere_else() -> Vector3:
	var stops := world.level.markers(LevelMarker.Kind.PATROL).filter(func(m: LevelMarker) -> bool:
		return flat_distance(m.global_position) > 2.0 and path_length(m.global_position) < INF)
	return stops[_random.randi_range(0, stops.size() - 1)].global_position if stops else global_position

# --- Karşılaşma ---

func _look_around(delta: float) -> PlayerBody:
	if _calm > 0.0:
		return null
	for body in world.thieves.loose():
		var id := body.peer_id
		if _greeted.get(id, 0.0) > 0.0 and _is_child(body):
			continue
		var seen := _sees(body)
		_notice[id] = clampf(_notice.get(id, 0.0) + (delta if seen else -delta), 0.0, CreatureTuning.GUEST_NOTICE_TIME)
		if seen and _notice[id] >= CreatureTuning.GUEST_NOTICE_TIME:
			return body
	return null

func _sees(body: PlayerBody) -> bool:
	var at := body.global_position
	var reach := CreatureTuning.GUEST_SIGHT * (CastleTuning.BLACKOUT_SIGHT if world.dark else 1.0)
	if global_position.distance_to(at) > reach or angle_to(at) > HALF_FOV:
		return false
	var eye := global_position + Vector3.UP * EYE
	return clear_line(eye, at + Vector3.UP * (body.body_height - 0.12)) \
			or clear_line(eye, at + Vector3.UP * minf(body.body_height * 0.5, EYE))

static func _is_child(body: PlayerBody) -> bool:
	return snappedf(body.height, 0.01) <= CastleTuning.THIN_VOICE

func _meet(body: PlayerBody) -> void:
	_scare = body.global_position
	_stop = Vector3.INF
	_notice.clear()
	world.gesture(self, &"look_at_point", [_scare + Vector3.UP * body.body_height])
	if HeightRules.scares_cat(snappedf(body.height, 0.01)):
		faint()
	elif _is_child(body):
		_friend = body.peer_id
		_left = CreatureTuning.GUEST_GREET_TIME
		_set_state(State.GREETING)
	else:
		_left = CreatureTuning.GUEST_SCREAM_TIME
		_set_state(State.SCREAMING)
		EventBus.noise_made.emit(global_position + Vector3.UP * EYE, CastleTuning.GUEST_SCREAM, EventBus.NoiseKind.OBSTACLE, 0)

## Cüceyle ilgilenirken başkasına bakmaz: arkadaşları arkasından geçebilir.
func _greet(delta: float) -> void:
	halt(delta)
	var body := world.thieves.body_of(_friend)
	if body and world.thieves.is_loose(_friend):
		face(body.global_position, delta)
	if _left <= 0.0:
		_greeted[_friend] = CreatureTuning.GUEST_GREET_REST
		_rest()

## Dev gördü ya da kafasına eşya yedi. Bayılması gürültü sayılmaz.
func faint() -> void:
	if state == State.FAINTED:
		return
	_left = CreatureTuning.GUEST_FAINT_TIME
	forget_path()
	_set_state(State.FAINTED)

# --- Kaçış ---

func _run_away() -> void:
	_running = true
	_stop = global_position
	var farthest := 0.0
	for marker in world.level.markers(LevelMarker.Kind.PATROL):
		var gap := marker.global_position.distance_to(_scare)
		if gap > farthest and path_length(marker.global_position) < INF:
			farthest = gap
			_stop = marker.global_position
	_set_state(State.FLEEING)

func _flee(delta: float) -> void:
	if _running:
		if travel(_stop, CreatureTuning.GUEST_FLEE_SPEED, delta):
			_running = false
			_left = CreatureTuning.GUEST_COWER_TIME
		return
	halt(delta)
	if _left <= 0.0:
		_rest()
