class_name ItemSync
extends Node
## Eşya gövdelerinin yeri. Fizik yalnızca host'ta işler; istemciler gelen yere doğru süzülür.
## Eşyaları buraya NetItemBody bağlar. Duran eşya veri göndermez.

const MAX_PER_PACKET := 25  # tek ağ paketine sığsın

var _bodies: Dictionary[int, RigidBody3D] = {}
var _targets: Dictionary[int, Transform3D] = {}  # host: son gönderilen, istemci: son gelen
var _moving: Dictionary[int, bool] = {}          # host: son hâli henüz güvenilir gitmedi
var _applied: Dictionary[int, int] = {}          # istemci: eşya -> son paketin sırası
var _pushes: Dictionary[int, Array] = {}         # istemci: eşya -> [toplam itme, itilen nokta]
var _seq := 0
var _since_send := 0.0

func reset() -> void:
	_targets.clear()
	_moving.clear()
	_applied.clear()
	_pushes.clear()
	_seq = 0

func add_body(item_id: int, body: RigidBody3D) -> void:
	_bodies[item_id] = body
	if not Net.is_host() and _targets.has(item_id):
		body.global_transform = _targets[item_id]

func remove_body(item_id: int) -> void:
	for d: Dictionary in [_bodies, _targets, _moving, _applied, _pushes]:
		d.erase(item_id)

## İstemci odaya girince ister. Host kendiliğinden gönderse, ayrı kanaldan giden paket
## kabul haberinden önce varabilir ve atılır; duran eşya bir daha gönderilmediği için yeri yanlış kalırdı.
func request_all() -> void:
	_send_all.rpc_id(Net.HOST_ID)

@rpc("any_peer", "call_remote", "reliable")
func _send_all() -> void:
	var sender := multiplayer.get_remote_sender_id()
	if Net.is_host() and Net.players.has(sender):
		_send(_bodies.keys(), true, sender)

## İstemcide itilen eşya: her karedeki itmeler toplanıp host'a gider, eşyayı o oynatır.
func push(body: RigidBody3D, impulse: Vector3, offset: Vector3) -> void:
	var id: Variant = _bodies.find_key(body)
	if id != null and Net.is_online() and not Net.is_host():
		var so_far: Vector3 = _pushes[id][0] if _pushes.has(id) else Vector3.ZERO
		_pushes[id] = [so_far + impulse, offset]

@rpc("any_peer", "call_remote", "unreliable", NetConfig.CHANNEL_ITEM)
func _request_push(item_id: int, impulse: Vector3, offset: Vector3) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not Net.is_online() or not Net.is_host() or not Net.players.has(sender) or not _bodies.has(item_id) \
			or not impulse.is_finite() or not offset.is_finite():
		return
	var body := _bodies[item_id]
	if body.freeze or not Net.movement.has_position(sender) \
			or Net.movement.position_of(sender).distance_to(body.global_position) > NetConfig.PUSH_REACH:
		return
	# İstemci eşyanın kaçtığını geç görür ve itmeyi sürdürür; eşya iteninden hızlı gitmesin.
	# body.linear_velocity ancak sonraki fizik adımında tazelenir. Oyun bir an donunca itmeler aynı karede
	# topluca gelir; hepsi eski hızı görürse eşya fırlar. Bu yüzden hız fizik sunucusundan okunur.
	var direction := impulse.normalized()
	var velocity: Vector3 = PhysicsServer3D.body_get_state(body.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
	var missing := maxf(Net.movement.top_speed(sender) - velocity.dot(direction), 0.0)
	var limit := minf(BodyTuning.PUSH_FORCE * 2.0 / NetConfig.ITEM_SEND_RATE, missing * body.mass)
	body.apply_impulse(impulse.limit_length(limit), offset.limit_length(NetConfig.PUSH_REACH))

func _physics_process(delta: float) -> void:
	if not Net.is_online():
		return
	_since_send += delta
	if _since_send < 1.0 / NetConfig.ITEM_SEND_RATE - 0.001:
		return
	_since_send = 0.0
	if Net.is_host():
		_send_moved()
	else:
		for id: int in _pushes:
			_request_push.rpc_id(Net.HOST_ID, id, _pushes[id][0], _pushes[id][1])
		_pushes.clear()

func _send_moved() -> void:
	var moved: Array = []
	var stopped: Array = []
	for id: int in _bodies:
		var now := _bodies[id].global_transform
		if not _targets.has(id) or not _close(now, _targets[id]):
			_targets[id] = now
			_moving[id] = true
			moved.append(id)
		elif _moving.erase(id):
			stopped.append(id)
	_send(moved, false)
	# Durduğu yer kaybolmasın diye son hâli güvenilir gider.
	_send(stopped, true)

static func _close(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_squared_to(b.origin) < 0.000004 and a.basis.x.dot(b.basis.x) > 0.99999 \
			and a.basis.y.dot(b.basis.y) > 0.99999

## to: 0 ise herkese.
func _send(ids: Array, reliable: bool, to := 0) -> void:
	for start in range(0, ids.size(), MAX_PER_PACKET):
		_seq += 1
		var part := PackedInt32Array(ids.slice(start, start + MAX_PER_PACKET))
		var places := PackedVector3Array()
		for id in part:
			var t := _bodies[id].global_transform
			var q := t.basis.get_rotation_quaternion()
			# Dördüncü bileşen ötekilerden bulunur; işareti artı olsun.
			if q.w < 0.0:
				q = -q
			places.append(t.origin)
			places.append(Vector3(q.x, q.y, q.z))
		if reliable:
			_update.rpc_id(to, _seq, part, places)
		else:
			_update_fast.rpc_id(to, _seq, part, places)

@rpc("authority", "call_remote", "unreliable_ordered", NetConfig.CHANNEL_ITEM)
func _update_fast(seq: int, ids: PackedInt32Array, places: PackedVector3Array) -> void:
	_apply(seq, ids, places)

@rpc("authority", "call_remote", "reliable", NetConfig.CHANNEL_ITEM)
func _update(seq: int, ids: PackedInt32Array, places: PackedVector3Array) -> void:
	_apply(seq, ids, places)

func _apply(seq: int, ids: PackedInt32Array, places: PackedVector3Array) -> void:
	for i in ids.size():
		var id := ids[i]
		if seq <= _applied.get(id, 0):
			continue
		var v := places[i * 2 + 1]
		var w := sqrt(maxf(0.0, 1.0 - v.length_squared()))
		var first := not _targets.has(id)
		_applied[id] = seq
		_targets[id] = Transform3D(Basis(Quaternion(v.x, v.y, v.z, w).normalized()), places[i * 2])
		if first and _bodies.has(id):
			_bodies[id].global_transform = _targets[id]

func _process(delta: float) -> void:
	if not Net.is_online() or Net.is_host():
		return
	var weight := 1.0 - exp(-NetConfig.ITEM_SMOOTHING * delta)
	for id: int in _bodies:
		if not _targets.has(id):
			continue
		var body := _bodies[id]
		var target := _targets[id]
		var from := body.global_transform
		if from.origin.distance_to(target.origin) > NetConfig.ITEM_SNAP_DISTANCE:
			body.global_transform = target
		elif from != target:
			body.global_transform = target if _close(from, target) else from.interpolate_with(target, weight)
