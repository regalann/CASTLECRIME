class_name HeightTransfer
extends Node
## Host'taki boy defteri: kimin kaç metre olduğuna yalnızca bu düğüm karar verir. Oyun sahnesinde bir tane bulunur.
## "players" grubundaki gövdeleri izler; gövdeden peer_id ve body_height okur.
## İstemcide hiçbir şey yapmaz; sonuç oraya ağ katmanından height_changed ile gelir.

const PLAYERS := &"players"

var _heights: Dictionary[int, float] = {}
var _present: Dictionary[int, bool] = {}
var _flows: Dictionary[int, int] = {}  # veren -> alan
var _hidden: Dictionary[int, bool] = {}
var _dirty: Dictionary[int, bool] = {}
var _sync_left := 0.0

func _ready() -> void:
	EventBus.height_give_requested.connect(_on_give_requested)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.hide_entered.connect(func(_spot: int, id: int) -> void: _hidden[id] = true)
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: _hidden.erase(id))
	EventBus.player_stunned.connect(func(id: int, _by: int, _seconds: float) -> void:
		_stop(id, EventBus.HeightStop.UNAVAILABLE))
	if EventBus.has_signal(&"player_rejoined"):  # sinyali ağ katmanı ekler
		EventBus.connect(&"player_rejoined", _on_player_rejoined)

func height_of(peer_id: int) -> float:
	return _heights.get(peer_id, Tuning.HEIGHT_BASE)

func total_height() -> float:
	var sum := 0.0
	for h: float in _heights.values():
		sum += h
	return sum

func reset_heights() -> void:
	_heights.clear()
	for id in _bodies():
		_heights[id] = Tuning.HEIGHT_BASE
		_dirty[id] = true
	_send()

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	var bodies := _bodies()
	_track_players(bodies)
	for giver: int in _flows.keys():
		_flow(giver, _flows[giver], bodies, delta)
	_sync_left -= delta
	if _sync_left <= 0.0:
		_send()

func _bodies() -> Dictionary[int, Node3D]:
	var found: Dictionary[int, Node3D] = {}
	for node in get_tree().get_nodes_in_group(PLAYERS):
		if not node.is_queued_for_deletion():
			found[node.peer_id] = node
	return found

## Boy yalnızca başkası verince değişir. Ayrılanın boyu gün sonuna kadar saklanır: dönen oyuncu
## (player_rejoined) kaldığı boydan sürer, çıkıp girerek uzayamaz.
func _track_players(bodies: Dictionary[int, Node3D]) -> void:
	for id in bodies:
		if not _heights.has(id):
			_heights[id] = Tuning.HEIGHT_BASE
			_dirty[id] = true
		elif not _present.has(id):
			_dirty[id] = true
	for id: int in _present.keys():
		if not bodies.has(id):
			_hidden.erase(id)
			_return_borrowed(id, bodies)
	_present.clear()
	for id in bodies:
		_present[id] = true

## Ayrılan, arkadaşlarından aldığı boyu geride bırakır; yoksa kalanlar yüksek eşyalara bir daha yetişemez.
## Fazlası yalnızca eksik kalanlara, eksiği oranında döner: kimse normal boyunu bununla aşamaz.
func _return_borrowed(leaver: int, bodies: Dictionary[int, Node3D]) -> void:
	var missing := 0.0
	for id in bodies:
		missing += maxf(Tuning.HEIGHT_BASE - _heights[id], 0.0)
	var returned := minf(_heights.get(leaver, Tuning.HEIGHT_BASE) - Tuning.HEIGHT_BASE, missing)
	if returned <= 0.0:
		return
	_heights[leaver] -= returned
	for id in bodies:
		var short := maxf(Tuning.HEIGHT_BASE - _heights[id], 0.0)
		if short > 0.0:
			_heights[id] += returned * short / missing
			_dirty[id] = true

func _flow(giver: int, receiver: int, bodies: Dictionary[int, Node3D], delta: float) -> void:
	if not _available(giver, bodies) or not _available(receiver, bodies):
		_stop(giver, EventBus.HeightStop.UNAVAILABLE)
		return
	var from := bodies[giver]
	var to := bodies[receiver]
	if not TransferRules.connected(from, to, Tuning.TRANSFER_KEEP_RANGE):
		_stop(giver, EventBus.HeightStop.OUT_OF_RANGE)
		return
	if _heights[giver] <= Tuning.HEIGHT_MIN + 0.0001:
		_stop(giver, EventBus.HeightStop.GIVER_AT_MIN)
		return
	var result := HeightRules.transfer(_heights[giver], _heights[receiver], TransferRules.rate(_heights[giver]) * delta)
	_heights[giver] = result[0]
	_heights[receiver] = result[1]
	_dirty[giver] = true
	_dirty[receiver] = true

func _available(id: int, bodies: Dictionary[int, Node3D]) -> bool:
	return _heights.has(id) and bodies.has(id) and not _hidden.has(id)

func _on_give_requested(giver: int, target: int) -> void:
	if not multiplayer.is_server():
		return
	_stop(giver, EventBus.HeightStop.RELEASED)
	var bodies := _bodies()
	if target == 0 or target == giver:
		return
	# İki kişi birbirine aynı anda verirse boy boşa döner; ilk başlayan sürer.
	if not _available(giver, bodies) or not _available(target, bodies) or _flows.get(target, 0) == giver \
			or bodies[giver].is_stunned():
		EventBus.height_flow_stopped.emit(giver, target, EventBus.HeightStop.UNAVAILABLE)
		return
	# İstemci 2 m içindekini hedefler; host gecikme payıyla denetler, yoksa sınırda istekler boşa döner.
	if not TransferRules.connected(bodies[giver], bodies[target], Tuning.TRANSFER_KEEP_RANGE):
		EventBus.height_flow_stopped.emit(giver, target, EventBus.HeightStop.OUT_OF_RANGE)
		return
	_flows[giver] = target
	EventBus.height_flow_started.emit(giver, target)

## Dönen oyuncunun kimliği değişir; saklanan boyu yeni kimliğine taşınır.
func _on_player_rejoined(old_id: int, new_id: int) -> void:
	if not multiplayer.is_server() or not _heights.has(old_id) or old_id == new_id:
		return
	_heights[new_id] = _heights[old_id]
	_heights.erase(old_id)
	_dirty.erase(old_id)
	_dirty[new_id] = true

func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if not multiplayer.is_server():
		return
	_stop_all()
	if phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:  # üste denenen boylar soyguna taşınmaz
		_hidden.clear()
		reset_heights()

func _stop_all() -> void:
	for giver: int in _flows.keys():
		_stop(giver, EventBus.HeightStop.UNAVAILABLE)

func _stop(giver: int, reason: EventBus.HeightStop) -> void:
	if not _flows.has(giver):
		return
	var receiver := _flows[giver]
	_flows.erase(giver)
	_send()
	EventBus.height_flow_stopped.emit(giver, receiver, reason)

func _send() -> void:
	_sync_left = Tuning.TRANSFER_SYNC_INTERVAL
	var ids := _dirty.keys()
	_dirty.clear()
	for id: int in ids:
		EventBus.height_changed.emit(id, _heights[id])
