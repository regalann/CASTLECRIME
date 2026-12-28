class_name CreatureSounds
extends Node
## Kedi ve şato sahibi. Davranışı bilmez; durum sinyallerini ve düğümlerin hareketini sese çevirir.
## Kedi `cats` grubundadır ve `cat_id` taşır, sahip `castle_owner` grubundadır.
## Düğüm henüz yoksa ses, şatodaki yatak noktasından gelir.

const CATS := &"cats"
const OWNER := &"castle_owner"
const CAT_MOUTH := Vector3(0, 0.25, 0)
const OWNER_MOUTH := Vector3(0, 1.6, 0)
const BED_MOUTH := Vector3(0, 0.8, 0)
const CAT_STRIDE := 0.45              # m
const OWNER_STRIDE := 0.8
const JUMP := 1.0                     # m, tek karede bundan büyük yer değişimi ışınlanmadır
const MUTTER_WAIT := [5.0, 10.0]      # sn, ararken iki homurtu arası
const COUGH_CHANCE := 0.2
const SNORE_DELAY := 4.0              # sn, yatağa girdikten sonra

var cat_states: Dictionary[int, EventBus.CatState] = {}
var owner_state := EventBus.OwnerState.SLEEPING

var _cat_loops: Dictionary[int, SoundLoop] = {}
var _snore: SoundLoop
var _snore_wait := 0.0
var _mutter_wait := 0.0
# Düğüm kimliği -> son adımdan beri yürüdüğü yol, son yeri.
var _walked: Dictionary[int, float] = {}
var _last: Dictionary[int, Vector3] = {}
var _active := false

@onready var _sfx: Sfx = %Sfx

func _ready() -> void:
	EventBus.castle_ready.connect(func(_day: int) -> void: _reset(true))
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _reset(false))
	EventBus.cat_state_changed.connect(_on_cat_state_changed)
	EventBus.owner_state_changed.connect(_on_owner_state_changed)
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.player_caught.connect(_on_player_caught)

func _reset(active: bool) -> void:
	for loop: Variant in _cat_loops.values() + [_snore]:
		if is_instance_valid(loop):
			loop.finish()
	_cat_loops.clear()
	_snore = null
	_snore_wait = 0.0
	cat_states.clear()
	owner_state = EventBus.OwnerState.SLEEPING
	_walked.clear()
	_last.clear()
	_active = active

func _process(delta: float) -> void:
	if not _active:
		return
	for id in _cat_ids():
		_keep_cat_loop(id)
	_snore_wait -= delta
	var asleep := owner_state == EventBus.OwnerState.SLEEPING and _snore_wait <= 0.0
	_snore = _keep(_snore, &"owner/snore" if asleep else &"", owner_node(), _owner_offset())
	if owner_state == EventBus.OwnerState.SEARCHING and owner_node():
		_mutter_wait -= delta
		if _mutter_wait <= 0.0:
			_mutter_wait = randf_range(MUTTER_WAIT[0], MUTTER_WAIT[1])
			_say(&"owner/cough" if randf() < COUGH_CHANCE else &"owner/mutter")

func _physics_process(_delta: float) -> void:
	if not _active:
		return
	for cat: Node3D in get_tree().get_nodes_in_group(CATS):
		if _stepped(cat, CAT_STRIDE):
			_sfx.play(&"step/cat", cat.global_position)
	var owner_body := get_tree().get_first_node_in_group(OWNER) as Node3D
	if owner_body and _stepped(owner_body, OWNER_STRIDE):
		_sfx.play(&"step/owner", owner_body.global_position)

func cat_node(cat_id: int) -> Node3D:
	for cat: Node3D in get_tree().get_nodes_in_group(CATS):
		if cat.get(&"cat_id") == cat_id:
			return cat
	var beds := _cat_beds()
	return beds[cat_id] if cat_id >= 0 and cat_id < beds.size() else null

func owner_node() -> Node3D:
	var body := get_tree().get_first_node_in_group(OWNER) as Node3D
	return body if body else get_tree().get_first_node_in_group(&"level_owner_bed") as Node3D

# --- Kedi ---

func _on_cat_state_changed(cat_id: int, state: EventBus.CatState) -> void:
	var before: EventBus.CatState = cat_states.get(cat_id, EventBus.CatState.SLEEPING)
	cat_states[cat_id] = state
	var cat := cat_node(cat_id)
	if state == before or cat == null:
		return
	match state:
		EventBus.CatState.STIRRING:
			_sfx.play(&"cat/stir", cat.global_position + CAT_MOUTH)
		EventBus.CatState.CHASING:
			_sfx.play(&"cat/wake", cat.global_position + CAT_MOUTH)
		EventBus.CatState.SCARED:
			_sfx.play(&"cat/scared", cat.global_position + CAT_MOUTH)
	_keep_cat_loop(cat_id)

func _on_noise_made(at: Vector3, _loudness: float, kind: EventBus.NoiseKind, _peer_id: int) -> void:
	if kind == EventBus.NoiseKind.CAT:
		_sfx.play(&"cat/meow", at)

func _keep_cat_loop(cat_id: int) -> void:
	var cue := &""
	match cat_states.get(cat_id, EventBus.CatState.SLEEPING):
		EventBus.CatState.SLEEPING:
			cue = &"cat/sleep"
		EventBus.CatState.DRINKING:
			cue = &"cat/drink"
	_cat_loops[cat_id] = _keep(_cat_loops.get(cat_id), cue, cat_node(cat_id), CAT_MOUTH)

func _cat_ids() -> Array[int]:
	var out: Array[int] = []
	for cat in get_tree().get_nodes_in_group(CATS):
		if cat.get(&"cat_id") != null:
			out.append(cat.cat_id)
	if out.is_empty():
		out.assign(range(_cat_beds().size()))
	return out

func _cat_beds() -> Array[Node]:
	return get_tree().get_nodes_in_group(&"level_hazard").filter(func(m: Node) -> bool: return m.tag == &"cat") \
			+ get_tree().get_nodes_in_group(&"level_cat_bed")

# --- Şato sahibi ---

func _on_owner_state_changed(state: EventBus.OwnerState) -> void:
	var before := owner_state
	owner_state = state
	if state == before or not _active:
		return
	match state:
		EventBus.OwnerState.SEARCHING:
			_say(&"owner/wake" if before == EventBus.OwnerState.SLEEPING else &"owner/give_up")
			_mutter_wait = MUTTER_WAIT[0]
		EventBus.OwnerState.CHASING:
			_say(&"owner/spot")
		EventBus.OwnerState.RETURNING:
			_say(&"owner/give_up")
		EventBus.OwnerState.SLEEPING:
			_say(&"owner/bed")
			_snore_wait = SNORE_DELAY

func _on_player_caught(_peer_id: int) -> void:
	_say(&"owner/laugh")

func _say(cue: StringName) -> void:
	var body := owner_node()
	if body:
		_sfx.play(cue, body.global_position + _owner_offset())

func _owner_offset() -> Vector3:
	return BED_MOUTH if owner_state == EventBus.OwnerState.SLEEPING else OWNER_MOUTH

# --- Ortak ---

## İstenen sesi verilen düğümde açık tutar; ses veya düğüm değişince eskisini kısıp yenisini açar.
func _keep(loop: Variant, cue: StringName, target: Node3D, offset: Vector3) -> SoundLoop:
	var current: SoundLoop = loop if is_instance_valid(loop) and not loop.is_ending() else null
	if current and current.cue == cue and current.target == target:
		return current
	if current:
		current.finish()
	return _sfx.loop(cue, target, offset) if cue and target else null

## Düğüm son adımından beri bir adım boyu yürüdü mü?
func _stepped(node: Node3D, stride: float) -> bool:
	var id := node.get_instance_id()
	var moved: Vector3 = node.global_position - _last.get(id, node.global_position)
	_last[id] = node.global_position
	moved.y = 0.0
	if moved.length() > JUMP:
		return false
	_walked[id] = _walked.get(id, 0.0) + moved.length()
	if _walked[id] < stride:
		return false
	_walked[id] = 0.0
	return true
