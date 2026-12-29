class_name Emoting
extends Node
## Emote kuralı: kim yapabilir, yapılan ne zaman biter. Oyun sahnesine bir tane konur, kararı host verir.
## Öteki makinelerde yalnızca blocker() kullanılır: yerel oyuncu kabul edilmeyecek hareketi boşuna istemez.

const GROUP := &"emoting"
const HANDS_FULL := &"TOAST_EMOTE_HANDS_FULL"  # hem engel hem de ekrandaki uyarının anahtarı
const BUSY := &"busy"
const SETTLE := 0.6       # sn; uzaktaki gövde durduğunu geç gösterir, hareketin başında yürüyor sayılmaz
const WALK_SPEED := 1.0   # m/sn, bundan hızlı giden yürüyordur; iç içe duran arkadaşlar daha yavaş ayrılır
const REPEAT_GAP := 0.25  # sn, süren hareket bundan sık baştan başlamaz
const CAUGHT_TIME := 1.3  # sn; yakalanan önce havada çırpınır (ThiefView.CAUGHT_TIME), sonra hücrede serbesttir

var _open := false  # soygun sürüyor
var _full: Dictionary[int, bool] = {}   # kucağında büyük eşya olanlar
var _hidden: Dictionary[int, bool] = {}
var _grabbed: Dictionary[int, bool] = {}
var _caught: Dictionary[int, float] = {}  # yakalanan -> çırpınmasının bitmesine kalan, sn
var _lids: Dictionary[int, int] = {}    # saklanma yeri -> kapağını dışarıdan tutan
var _flows: Dictionary[int, int] = {}   # boy veren -> alan
var _running: Dictionary[int, StringName] = {}  # host: oyuncu -> yaptığı hareket
var _since: Dictionary[int, float] = {}         # host: ne kadardır yapıyor, sn

func _ready() -> void:
	add_to_group(GROUP)
	EventBus.emote_requested.connect(_on_requested)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.player_left.connect(_forget)
	EventBus.inventory_changed.connect(func(id: int, items: Array[StringName], _active: int) -> void:
		_mark(_full, id, items.back() != &""))
	EventBus.hide_entered.connect(func(_spot: int, id: int) -> void: _mark(_hidden, id, true))
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: _mark(_hidden, id, false))
	EventBus.player_grabbed.connect(func(id: int, _obstacle: int) -> void: _mark(_grabbed, id, true))
	EventBus.player_released.connect(func(id: int) -> void: _mark(_grabbed, id, false))
	EventBus.player_caught.connect(func(id: int) -> void: _caught[id] = CAUGHT_TIME)
	EventBus.player_freed.connect(func(id: int) -> void: _caught.erase(id))
	EventBus.hide_held.connect(func(spot: int, by: int, _grip: Vector3) -> void: _lids[spot] = by)
	EventBus.height_flow_started.connect(func(giver: int, receiver: int) -> void: _flows[giver] = receiver)
	EventBus.height_flow_stopped.connect(func(giver: int, _receiver: int, _why: EventBus.HeightStop) -> void:
		_flows.erase(giver))

## Şu an neden yapamaz: HANDS_FULL, BUSY ya da boş.
func blocker(body: PlayerBody) -> StringName:
	var id := body.peer_id
	if _full.has(id):
		return HANDS_FULL
	if not _open or body.is_stunned() or body.is_swimming() or _hidden.has(id) or _grabbed.has(id) \
			or _caught.has(id) or id in _lids.values() or _flows.has(id) or id in _flows.values():
		return BUSY
	return &""

## Bütün gövdeyle yapılanlar için: ayağı yerde ve yürümüyor.
static func stands_still(body: PlayerBody) -> bool:
	return Vector2(body.velocity.x, body.velocity.z).length() < WALK_SPEED and body.is_grounded()

func _on_requested(peer_id: int, emote: StringName) -> void:
	if not multiplayer.is_server():
		return
	if emote == &"":
		_end(peer_id)
		return
	var body := _body_of(peer_id)
	if body == null or emote not in Emotes.ALL or blocker(body):
		return
	if _running.get(peer_id, &"") == emote and (not Emotes.SECONDS.has(emote) or _since[peer_id] < REPEAT_GAP):
		return
	_running[peer_id] = emote
	_since[peer_id] = 0.0
	EventBus.player_emoted.emit(peer_id, emote)

func _physics_process(delta: float) -> void:
	for id: int in _caught.keys():
		_caught[id] -= delta
		if _caught[id] <= 0.0:
			_caught.erase(id)
	for id: int in _running.keys():
		var body := _body_of(id)
		if body == null:
			_running.erase(id)
			continue
		_since[id] += delta
		var emote := _running[id]
		var walked := emote in Emotes.WHOLE_BODY and _since[id] > SETTLE and not stands_still(body)
		if walked or blocker(body) or _since[id] >= Emotes.SECONDS.get(emote, INF):
			_end(id)

func _end(peer_id: int) -> void:
	if _running.erase(peer_id):
		EventBus.player_emoted.emit(peer_id, &"")

func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	_open = phase == EventBus.Phase.HEIST
	for id: int in _running.keys():
		_end(id)
	if phase == EventBus.Phase.LOBBY:  # yeni günde herkes boş elle ve serbest başlar
		for state: Dictionary in [_full, _hidden, _grabbed, _caught, _lids, _flows]:
			state.clear()

func _forget(peer_id: int) -> void:
	for state: Dictionary in [_full, _hidden, _grabbed, _caught, _flows, _running]:
		state.erase(peer_id)

func _mark(state: Dictionary[int, bool], id: int, on: bool) -> void:
	if on:
		state[id] = true
	else:
		state.erase(id)

func _body_of(peer_id: int) -> PlayerBody:
	for body: PlayerBody in get_tree().get_nodes_in_group(HeightTransfer.PLAYERS):
		if body.peer_id == peer_id and not body.is_queued_for_deletion():
			return body
	return null
