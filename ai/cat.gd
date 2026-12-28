class_name CastleCat
extends Creature
## Uyuyan kedi. Yanındaki sesleri duyar, uyanınca en yakın hırsızı kovalar.
## Boyu yetmeyen kaçar veya arkadaşından boy ister: Tuning.CAT_SCARE_HEIGHT ve üstü onu kaçırır. Süt de oyalar.
## STIRRING iki iş görür: yatağında kulak kabartır ya da uykulu uykulu yatağına döner.

const State := EventBus.CatState
const VIEW := "res://animation/cat_view.tscn"
const MODEL := "res://assets/characters/cat.glb"
const EYE := 0.35
const MILK := &"milk"
const THINK_INTERVAL := 0.25       # sn, yol soran kararların aralığı

## `cat_state_changed` ile aynı kimlik.
var cat_id := 0
var state := State.SLEEPING
var ear := CreatureEar.new()

var _bed: Vector3
var _bed_yaw: float
var _hold := 0.0        # bu kadar daha yerinde durur (gerinme, yakalama)
var _left := 0.0        # içinde bulunduğu durumun kalan süresi
var _think_left := 0.0
var _target := 0        # kovaladığı oyuncu
var _spared := 0        # az önce yakaladığı; başkası varken yeniden seçilmez
var _bait := 0
var _refuge: Vector3
var _hiding := false    # kaçtığı yere vardı

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	cat_id = marker.id
	small = true
	add_to_group(&"cats")
	_bed = marker.global_position
	_bed_yaw = rotation.y
	_add_view(VIEW, MODEL)
	view.set(&"cat_id", cat_id)
	add_child(view)

func on_noise(_position: Vector3, heard: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	# Kovalarken, korkmuşken ve içerken dinlemez; kendi miyavlaması da uyandırmaz.
	if kind != EventBus.NoiseKind.CAT and state in [State.SLEEPING, State.STIRRING]:
		ear.hear(heard, kind, peer_id)

func think(delta: float) -> void:
	ear.fade(delta, Tuning.CAT_CALM_DECAY)
	_hold = maxf(_hold - delta, 0.0)
	_think_left -= delta
	var decide := _think_left <= 0.0
	if decide:
		_think_left = THINK_INTERVAL
	if state != State.DRINKING and (state != State.SCARED or _hiding):
		var giant := _giant_near()
		if giant:
			_flee(giant)
	if decide and state in [State.SLEEPING, State.STIRRING, State.CHASING] and _smells_milk():
		return
	match state:
		State.SLEEPING: _sleep(delta)
		State.STIRRING: _stir(delta)
		State.CHASING: _chase(delta, decide)
		State.SCARED: _cower(delta)
		State.DRINKING: _drink(delta)

func _set_state(value: State) -> void:
	if state != value:
		state = value
		EventBus.cat_state_changed.emit(cat_id, state)

# --- Uyku ---

func _sleep(delta: float) -> void:
	halt(delta)
	if ear.alert >= Tuning.CAT_WAKE_AT:
		_start_chase()
	elif ear.alert >= CreatureTuning.CAT_STIR_AT:
		_set_state(State.STIRRING)

func _stir(delta: float) -> void:
	if ear.alert >= Tuning.CAT_WAKE_AT:
		_start_chase()
	elif not travel(_bed, CreatureTuning.CAT_WALK_SPEED, delta):
		return
	elif turn_to(_bed_yaw, delta) and ear.alert < CreatureTuning.CAT_SETTLE_AT:
		_set_state(State.SLEEPING)

func _go_home() -> void:
	_target = 0
	_hold = 0.0
	ear.forget()
	forget_path()
	_set_state(State.STIRRING)

# --- Kovalama ---

func _start_chase() -> void:
	_spared = 0
	_target = _nearest_thief()
	if _target == 0:
		# Sesi duydu ama ortada kimse yok; kulağı dik kalır.
		ear.alert = CreatureTuning.CAT_STIR_AT
		_set_state(State.STIRRING)
		return
	ear.forget()
	_left = CreatureTuning.CAT_CHASE_TIME
	_hold = CreatureTuning.CAT_WAKE_TIME
	_set_state(State.CHASING)
	_look(world.thieves.body_of(_target).global_position)

func _chase(delta: float, decide: bool) -> void:
	_left -= delta
	if _hold > 0.0:
		halt(delta)
		return
	if decide or not world.thieves.is_loose(_target):
		_target = _nearest_thief()
	var body := world.thieves.body_of(_target)
	if body == null or _left <= 0.0:
		_go_home()
		return
	var at := body.global_position
	travel(at, CreatureTuning.CAT_CHASE_SPEED, delta, 0.4)
	if flat_distance(at) <= CreatureTuning.CAT_POUNCE_RANGE \
			and absf(at.y - global_position.y) <= CreatureTuning.CAT_POUNCE_HEIGHT and _sees(body):
		_pounce(body)

func _pounce(body: PlayerBody) -> void:
	_spared = body.peer_id
	_hold = CreatureTuning.CAT_POUNCE_REST
	world.gesture(self, &"pounce")
	EventBus.drop_forced.emit(body.peer_id)
	EventBus.noise_made.emit(global_position, CreatureTuning.CAT_MEOW, EventBus.NoiseKind.CAT, 0)

## En yakın hırsız, yürüme yoluna göre. Şimdiki hedef, yenisi belirgin biçimde yakın değilse değişmez.
func _nearest_thief() -> int:
	var best := 0
	var best_length := CreatureTuning.CAT_CHASE_RANGE
	for body in world.thieves.loose():
		if body.peer_id == _spared:
			continue
		var length := path_length(body.global_position)
		if body.peer_id == _target:
			length -= CreatureTuning.CAT_SWITCH_GAIN
		if length < best_length:
			best = body.peer_id
			best_length = length
	if best == 0 and _spared and world.thieves.is_loose(_spared):
		var spared := world.thieves.body_of(_spared)
		if spared and path_length(spared.global_position) < CreatureTuning.CAT_CHASE_RANGE:
			return _spared
	return best

func _sees(body: PlayerBody) -> bool:
	return clear_line(global_position + Vector3.UP * EYE, body.global_position + Vector3.UP * body.body_height * 0.5)

func _look(at: Vector3) -> void:
	world.gesture(self, &"look_at_point", [at])

# --- Korku ---

## Yakındaki, ayakta duran uzun oyuncu. Çömelen uzun görünmez.
func _giant_near() -> PlayerBody:
	for body in world.thieves.loose():
		if HeightRules.scares_cat(snappedf(body.body_height, 0.01)) \
				and global_position.distance_to(body.global_position) <= CreatureTuning.CAT_SCARE_RANGE and _sees(body):
			return body
	return null

func _flee(giant: PlayerBody) -> void:
	_refuge = _pick_refuge(giant.global_position)
	_hiding = false
	_hold = 0.0
	_target = 0
	ear.forget()
	forget_path()
	_left = CreatureTuning.CAT_SCARED_TIME
	_look(giant.global_position)
	_set_state(State.SCARED)

func _cower(delta: float) -> void:
	if not _hiding:
		_hiding = travel(_refuge, CreatureTuning.CAT_FLEE_SPEED, delta)
		return
	halt(delta)
	_left -= delta
	if _left <= 0.0:
		_go_home()

## Korkutandan uzak, yolu onun yanından geçmeyen ve çok dolaşmadan varılan devriye noktası.
func _pick_refuge(threat: Vector3) -> Vector3:
	var best := global_position
	var best_score := -INF
	for marker in world.level.markers(LevelMarker.Kind.PATROL):
		var at := marker.global_position
		var path := route(at)
		if path.size() < 2:
			continue
		var nearest := INF
		var length := 0.0
		for i in range(1, path.size()):
			length += path[i - 1].distance_to(path[i])
			nearest = minf(nearest, Geometry3D.get_closest_point_to_segment(threat, path[i - 1], path[i]).distance_to(threat))
		# Yol zaten korkutanın yanından başlar; önemli olan ona doğru koşmamak.
		var score := minf(threat.distance_to(at), CreatureTuning.CAT_FLEE_DISTANCE) \
				+ 3.0 * minf(nearest, threat.distance_to(global_position)) - 0.25 * length
		if score > best_score:
			best = at
			best_score = score
	return best

# --- Süt ---

func _smells_milk() -> bool:
	var best := 0
	var best_length := CreatureTuning.CAT_SMELL_RANGE
	for id in world.baits:
		if world.baits[id].kind != MILK:
			continue
		var length := path_length(world.baits[id].position)
		if length <= best_length:
			best = id
			best_length = length
	if best == 0:
		return false
	_bait = best
	_target = 0
	_left = Tuning.CAT_MILK_TIME
	_hold = CreatureTuning.CAT_WAKE_TIME if state == State.SLEEPING else 0.0
	forget_path()
	_set_state(State.DRINKING)
	return true

func _drink(delta: float) -> void:
	if not world.baits.has(_bait):  # kabı aldılar
		_go_home()
		return
	if _hold > 0.0:
		halt(delta)
		return
	var at: Vector3 = world.baits[_bait].position
	if not travel(at, CreatureTuning.CAT_WALK_SPEED, delta, 0.35):
		return
	face(at, delta)
	_left -= delta
	if _left <= 0.0:
		world.finish_bait(_bait)
		_go_home()
