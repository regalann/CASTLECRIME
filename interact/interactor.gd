class_name Interactor
extends Node
## Bu makinedeki oyuncunun eli: nişandaki şeyi bulur, ipucunu yayar, tuşları host'a isteğe çevirir.
## Yerel oyuncuyu PlayerRig'inden tanır; ayrıca bağlanması gerekmez.

var hub: Interaction
## Nişandaki şey, engelli de olsa; yoksa &"".
var aimed: StringName
var _rig: PlayerRig
var _shown: InteractOffer
var _hold_key: StringName
var _hold_time := 0.0
var _progress := 0.0
var _kept_key: StringName   # basılı tuttuğu şey
var _pocket := 0            # son seçilen cep; tekerlek, host'un yanıtını beklemeden bundan devam eder
var _pose := 0              # saklanırken yaptığı: HideSpot.AJAR, HOLDING, PUSHING
var _held_since_entry := 0  # saklanmadan önce basılmış tuşlar; bırakılana kadar sayılmaz
var _shovable := 0          # boş elle itebileceği arkadaş

func _ready() -> void:
	EventBus.inventory_changed.connect(func(peer_id: int, _items: Array[StringName], active: int) -> void:
		var body := local_body()
		if body and body.peer_id == peer_id and active < InteractTuning.POCKETS:
			_pocket = active)

func local_body() -> PlayerBody:
	return _rig.get_parent() as PlayerBody if is_instance_valid(_rig) and _rig.is_inside_tree() else null

func rig() -> PlayerRig:
	return _rig

## Gövde yerel oyuncununsa ve ona kendi gözünden bakılıyorsa kamerası, değilse null.
func camera_of(body: PlayerBody) -> Camera3D:
	return _rig.camera if local_body() == body and not _rig.outside.is_far() else null

func _physics_process(delta: float) -> void:
	if local_body() == null:
		_rig = _find_rig()
	var body := local_body()
	if body == null or not hub.is_open or not _rig.controls_enabled or body.is_stunned():
		aimed = &""
		_show(null)
		_show_friend(null)
		_let_go(body)
		_set_pose(body, 0)
		return
	_read_pose(body)
	var best := best_offer(body, _rig.camera.global_position, _rig.look_direction())
	aimed = best[0]
	_show(best[1])
	var empty_handed := hub.items.active_item(body.peer_id) == null and not hub.is_settled(body.peer_id) \
			and hub.darts.thrower != body.peer_id
	_show_friend(hub.pranks.target_of(body, _rig.look_direction()) if empty_handed else null)
	_read_keys(body, best[0], best[1], delta)

func _find_rig() -> PlayerRig:
	for body in hub.bodies():
		for child in body.get_children():
			if child is PlayerRig and not child.is_queued_for_deletion():
				Controls.ensure_actions()
				return child
	return null

## Nişana en yakın öneri: [anahtar, InteractOffer] ya da [&"", null].
func best_offer(body: PlayerBody, eye: Vector3, look: Vector3) -> Array:
	var best: Array = [&"", null]
	var fallback: Array = [&"", null]
	var best_miss := INF
	for thing in hub.things_near(body.global_position):
		var o := thing.offer(body)
		if o == null:
			continue
		if o.anywhere:
			fallback = [thing.key, o]
			continue
		var miss := InteractRules.aim_miss(eye, look, o.aim_at)
		var allowed := InteractRules.aim_allowance(eye, o)
		# Geniş hedefler (kapı) küçük eşyanın önüne geçmesin: ıskalama payına göre karşılaştırılır.
		if miss <= allowed and miss / allowed < best_miss:
			best_miss = miss / allowed
			best = [thing.key, o]
	var settled := hub.is_settled(body.peer_id)
	if settled or best[1] == null or (fallback[1] and best[1].blocker):
		return fallback if fallback[1] or settled else best
	return best

func _read_keys(body: PlayerBody, key: StringName, o: InteractOffer, delta: float) -> void:
	var can := o != null and not o.blocker and not o.passive
	if Input.is_action_just_pressed(Controls.INTERACT) and can:
		if o.sustained:
			_kept_key = key
		if o.hold_time <= 0.0:
			hub.request_interact(body.peer_id, key)
		else:
			_hold_key = key
			_hold_time = 0.0
	if not Input.is_action_pressed(Controls.INTERACT):
		_let_go(body)
	if _hold_key:
		if not can or key != _hold_key:
			_hold_key = &""
			_set_progress(0.0)
		else:
			_hold_time += delta
			_set_progress(minf(_hold_time / o.hold_time, 1.0))
			if _hold_time >= o.hold_time:
				_hold_key = &""
				_set_progress(0.0)
				hub.request_interact(body.peer_id, key)
	if Input.is_action_just_pressed(Controls.USE_ITEM) and not _rig.takes_click():
		hub.request_use(body.peer_id, _rig.look_direction())
	if Input.is_action_just_pressed(Controls.DROP_ITEM):
		hub.request_drop(body.peer_id)
	for slot in InteractTuning.POCKETS:
		if Input.is_action_just_pressed(Controls.SLOTS[slot]):
			_select(body, slot)
	if Input.is_action_just_pressed(Controls.SLOT_NEXT):
		_select(body, _pocket + 1)
	if Input.is_action_just_pressed(Controls.SLOT_PREVIOUS):
		_select(body, _pocket - 1)

func _select(body: PlayerBody, slot: int) -> void:
	_pocket = posmod(slot, InteractTuning.POCKETS)
	hub.request_select(body.peer_id, _pocket)

## Saklanırken ileri tuşu kapağı aralar, zıplama tuşu nefesini tutar. Basılı tutularak yapılan tek iş,
## dışarıdan tutulan kapağı zorlamaktır.
func _read_pose(body: PlayerBody) -> void:
	var wanted := (HideSpot.AJAR if Input.is_action_pressed(Controls.MOVE_FORWARD) else 0) \
			| (HideSpot.HOLDING if Input.is_action_pressed(Controls.JUMP) else 0) \
			| (HideSpot.PUSHING if _hold_key else 0)
	if not hub.hiding.is_hidden(body.peer_id):
		_held_since_entry = wanted
		_pose = 0
		return
	_held_since_entry &= wanted
	_set_pose(body, wanted & ~_held_since_entry)

func _set_pose(body: PlayerBody, pose: int) -> void:
	if body and pose != _pose:
		_pose = pose
		hub.request_hide_pose(body.peer_id, pose)

func _let_go(body: PlayerBody) -> void:
	if _kept_key and body:
		hub.request_release(body.peer_id, _kept_key)
	_kept_key = &""
	_hold_key = &""
	_set_progress(0.0)

func _show(o: InteractOffer) -> void:
	if o == _shown or (o and o.same_as(_shown)):
		return
	_shown = o
	if o:
		EventBus.interact_target_changed.emit(o.action, o.subject, o.value, o.blocker, o.needed_height)
	else:
		EventBus.interact_target_changed.emit(&"", &"", 0, &"", 0.0)

func _show_friend(friend: PlayerBody) -> void:
	var id := friend.peer_id if friend else 0
	if id != _shovable:
		_shovable = id
		EventBus.shove_target_changed.emit(id)

func _set_progress(ratio: float) -> void:
	if ratio != _progress:
		_progress = ratio
		EventBus.interact_progress_changed.emit(ratio)
