class_name HeightTransfer
extends Node
## Host'taki boy defteri: kimin kaç metre olduğuna yalnızca bu düğüm karar verir. Oyun sahnesinde bir tane bulunur.
## "players" grubundaki gövdeleri izler; gövdeden peer_id ve body_height okur.
## İstemcide hiçbir şey yapmaz; sonuç oraya ağ katmanından height_changed ile gelir.

const PLAYERS := &"players"

var _heights: Dictionary[int, float] = {}
var _flows: Dictionary[int, int] = {}  # veren -> alan
var _hidden: Dictionary[int, bool] = {}
var _dirty: Dictionary[int, bool] = {}
var _sync_left := 0.0

func _ready() -> void:
	EventBus.height_give_requested.connect(_on_give_requested)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.hide_entered.connect(func(_spot: int, id: int) -> void: _hidden[id] = true)
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: _hidden.erase(id))

func height_of(peer_id: int) -> float:
	return _heights.get(peer_id, Tuning.HEIGHT_BASE)

func total_height() -> float:
	var sum := 0.0
	for h: float in _heights.values():
		sum += h
	return sum

func reset_heights() -> void:
	for id in _heights:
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

func _track_players(bodies: Dictionary[int, Node3D]) -> void:
	for id in bodies:
		if not _heights.has(id):
			_heights[id] = Tuning.HEIGHT_BASE
			_dirty[id] = true
	for id: int in _heights.keys():
		if not bodies.has(id):
			_remove_player(id)

## Ayrılanın fazla ya da eksik boyu kalanlara paylaştırılır; kişi başı ortalama hep 1,85 m kalır.
func _remove_player(id: int) -> void:
	_stop(id, EventBus.HeightStop.UNAVAILABLE)
	for giver: int in _flows.keys():
		if _flows[giver] == id:
			_stop(giver, EventBus.HeightStop.UNAVAILABLE)
	var left := height_of(id) - Tuning.HEIGHT_BASE
	_heights.erase(id)
	_hidden.erase(id)
	_dirty.erase(id)
	while absf(left) > 0.0001:
		var open: Array[int] = []
		for other in _heights:
			if (left > 0.0 and _heights[other] < Tuning.HEIGHT_MAX) or (left < 0.0 and _heights[other] > Tuning.HEIGHT_MIN):
				open.append(other)
		if open.is_empty():
			return
		var share := left / open.size()
		for other in open:
			var before := _heights[other]
			_heights[other] = clampf(before + share, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
			left -= _heights[other] - before
			_dirty[other] = true

func _flow(giver: int, receiver: int, bodies: Dictionary[int, Node3D], delta: float) -> void:
	if not _available(giver, bodies) or not _available(receiver, bodies):
		_stop(giver, EventBus.HeightStop.UNAVAILABLE)
		return
	var from := bodies[giver]
	var to := bodies[receiver]
	if not _connected(from, to, Tuning.TRANSFER_KEEP_RANGE):
		_stop(giver, EventBus.HeightStop.OUT_OF_RANGE)
		return
	if _heights[giver] <= Tuning.HEIGHT_MIN + 0.0001:
		_stop(giver, EventBus.HeightStop.GIVER_AT_MIN)
		return
	if _heights[receiver] >= Tuning.HEIGHT_MAX - 0.0001:
		_stop(giver, EventBus.HeightStop.RECEIVER_AT_MAX)
		return
	var result := HeightRules.transfer(_heights[giver], _heights[receiver], Tuning.TRANSFER_RATE * delta)
	_heights[giver] = result[0]
	_heights[receiver] = result[1]
	_dirty[giver] = true
	_dirty[receiver] = true

func _available(id: int, bodies: Dictionary[int, Node3D]) -> bool:
	return _heights.has(id) and bodies.has(id) and not _hidden.has(id)

func _connected(from: Node3D, to: Node3D, max_distance: float) -> bool:
	var a := from.global_position
	var b := to.global_position
	if TransferRules.body_distance(a, from.body_height, b, to.body_height) > max_distance:
		return false
	return not TransferRules.wall_between(from.get_world_3d().direct_space_state,
			a + Vector3.UP * from.body_height * 0.7, b + Vector3.UP * to.body_height * 0.7)

func _on_give_requested(giver: int, target: int) -> void:
	if not multiplayer.is_server():
		return
	_stop(giver, EventBus.HeightStop.RELEASED)
	var bodies := _bodies()
	if target == 0 or target == giver:
		return
	# İki kişi birbirine aynı anda verirse boy boşa döner; ilk başlayan sürer.
	if not _available(giver, bodies) or not _available(target, bodies) or _flows.get(target, 0) == giver:
		EventBus.height_flow_stopped.emit(giver, target, EventBus.HeightStop.UNAVAILABLE)
		return
	if not _connected(bodies[giver], bodies[target], Tuning.TRANSFER_RANGE):
		EventBus.height_flow_stopped.emit(giver, target, EventBus.HeightStop.OUT_OF_RANGE)
		return
	_flows[giver] = target
	EventBus.height_flow_started.emit(giver, target)

func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if not multiplayer.is_server():
		return
	_stop_all()
	if phase == EventBus.Phase.LOBBY:  # yeni günün başı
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
