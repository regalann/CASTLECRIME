class_name Interaction
extends Node3D
## Eşya, saklanma, kapı ve zindan. Oyun sahnesine bir tane konur, yolu her makinede aynı olmalıdır.
## castle_ready gelince seviyenin noktalarından kurulur, soygunda ve üste çalışır. Bkz. interact/README.md.

const HOST := 1
const NOTHING := -1
const NEAR := 4.5   # m, bundan uzaktaki şeyler nişana bakılmadan elenir

var items := ItemWorld.new()
var hiding := Hiding.new()
var jail := Jail.new()
var input := Interactor.new()
var obstacles := Obstacles.new()
var pranks := Pranks.new()
var stations := Stations.new()
var seats := CardSeats.new()
var darts := Darts.new()

## Kurulu şatonun günü, üste Castles.HIDEOUT; kurulmadan önce NOTHING.
var day := NOTHING
## Soygun sürüyor mu ya da üste miyiz? Başka zaman hiçbir şeye dokunulmaz.
var is_open := false
## Günün hedefi doldu mu? Sonradan katılanın şatosu bu haberden sonra kurulur; o yüzden şoför kapısı değil burası dinler.
var quota_met := false

var _phase := EventBus.Phase.LOBBY
var _things: Dictionary[StringName, Interactable] = {}
var _holder := Node3D.new()

func _ready() -> void:
	_holder.name = "Things"
	add_child(_holder)
	for part: Array in [[items, "Items"], [hiding, "Hiding"], [jail, "Jail"], [input, "Input"],
			[obstacles, "Obstacles"], [pranks, "Pranks"], [stations, "Stations"], [seats, "Seats"], [darts, "Darts"]]:
		part[0].name = part[1]
		part[0].hub = self
		add_child(part[0])
	EventBus.castle_ready.connect(_on_castle_ready)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.loot_total_changed.connect(func(total: int, quota: int) -> void:
		quota_met = quota > 0 and total >= quota)

## Kararları bu makine mi veriyor? Bağlantı yokken de doğrudur.
func is_host() -> bool:
	return Net.is_host()

func bodies() -> Array[PlayerBody]:
	var out: Array[PlayerBody] = []
	for node in get_tree().get_nodes_in_group(&"players"):
		if node is PlayerBody:
			out.append(node)
	return out

## Saklanıyor ya da masada oturuyor: yalnızca oradan çıkabilir, itilmez, eli bir şeye uzanmaz.
func is_settled(peer_id: int) -> bool:
	return hiding.is_hidden(peer_id) or seats.is_seated(peer_id)

## Siste ıslak bezi yüzünde mi? Her makinede bilinir. Bezi yüzde göstermek visuals/ işidir.
func wears_rag(peer_id: int) -> bool:
	return obstacles.wears_rag(peer_id)

func body_of(peer_id: int) -> PlayerBody:
	for body in bodies():
		if body.peer_id == peer_id:
			return body
	return null

## Yalnızca host: oyuncuyu bir yere koyar.
func move_player(peer_id: int, to: Vector3) -> void:
	if Net.is_online() and Net.players.has(peer_id):
		Net.movement.teleport(peer_id, to)
		return
	var body := body_of(peer_id)
	if body:
		body.teleport(to)

# --- Şatoya göre kurulum ---

func in_hideout() -> bool:
	return day == Castles.HIDEOUT

func _on_phase_changed(phase: EventBus.Phase, _new_day: int) -> void:
	_phase = phase
	if is_open and is_host() and phase != EventBus.Phase.HEIST:
		hiding.everyone_out()
	if phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:  # şato ya da üs baştan kurulacak
		hiding.clear()
		jail.clear()
		_remove_things()
	_update_open()

## Üs yokken lobide günün şatosu kurulur; o, soygun başlayana kadar kapalıdır.
func _update_open() -> void:
	is_open = _phase == EventBus.Phase.HEIST or (_phase == EventBus.Phase.LOBBY and in_hideout())

func _remove_things() -> void:
	day = NOTHING
	items.clear()
	jail.door = null
	obstacles.clear()
	stations.clear()
	seats.clear()
	darts.clear()
	for thing: Interactable in _things.values():
		thing.queue_free()
	_things.clear()

func _on_castle_ready(new_day: int) -> void:
	_remove_things()
	day = new_day
	items.build()
	hiding.build()
	jail.build()
	_build_doors()
	if not in_hideout():
		obstacles.build()
	stations.build()
	_update_open()
	if _can_ask():
		_ask_everything.rpc_id(HOST, day)

func _build_doors() -> void:
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_door"):
		if marker.tag in [&"crawl", &"gap"]:  # kanatsız geçitler
			continue
		var is_cell := marker.tag == &"cell"
		var door: Door = CellDoor.new() if is_cell else obstacles.make_door(marker)
		door.hub = self
		door.opens_for_creatures = not is_cell
		door.setup(marker.opening)
		add_thing(StringName("door:%d" % marker.id), door)
		door.global_transform = marker.global_transform
		if is_cell:
			jail.door = door
	for marker: Marker3D in get_tree().get_nodes_in_group(&"level_driver_door"):
		var van_door := VanDoor.new()
		add_thing(&"van_door", van_door)
		van_door.global_transform = marker.global_transform

## key her makinede aynı olmalıdır; seviye noktasının kimliğinden türetilir.
func add_thing(key: StringName, thing: Interactable) -> void:
	thing.key = key
	thing.hub = self
	thing.name = String(key).replace(":", "_")
	_things[key] = thing
	_holder.add_child(thing)

func thing(key: StringName) -> Interactable:
	return _things.get(key)

func things_near(at: Vector3) -> Array[Interactable]:
	var out: Array[Interactable] = []
	for t: Interactable in _things.values():
		var where: Vector3 = (t as ItemHandle).item.global_position if t is ItemHandle else t.global_position
		if t.everywhere or InteractRules.flat_distance(where, at) < NEAR:
			out.append(t)
	return out

# --- İstekler: istemci ister, host karar verir ---

## Host çıkınca bağlantı hemen kapanır, oturum ise o karenin sonunda biter; arada soracak kimse yoktur.
func _can_ask() -> bool:
	return not is_host() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func request_interact(peer_id: int, key: StringName) -> void:
	if is_host():
		_interact(peer_id, key, 0.0)
	elif _can_ask():
		_ask_interact.rpc_id(HOST, key)

## Basılı tutulan şeyi bırakır.
func request_release(peer_id: int, key: StringName) -> void:
	if is_host():
		_release(peer_id, key)
	elif _can_ask():
		_ask_release.rpc_id(HOST, key)

## Eldeki yemi önüne koyar, ganimeti baktığı yöne fırlatır; eli boşsa baktığı arkadaşı iter.
func request_use(peer_id: int, look: Vector3) -> void:
	if is_host():
		_use(peer_id, look, 0.0)
	elif _can_ask():
		_ask_use.rpc_id(HOST, look)

func request_drop(peer_id: int) -> void:
	if is_host():
		_drop(peer_id)
	elif _can_ask():
		_ask_drop.rpc_id(HOST)

func request_select(peer_id: int, slot: int) -> void:
	if is_host():
		_select(peer_id, slot)
	elif _can_ask():
		_ask_select.rpc_id(HOST, slot)

## Saklanan kapağı aralar, nefesini tutar. Kendi göstergesi host'u beklemez.
func request_hide_pose(peer_id: int, pose: int) -> void:
	hiding.set_pose(peer_id, pose)
	if _can_ask():
		_ask_hide_pose.rpc_id(HOST, pose)

@rpc("any_peer", "call_remote", "reliable")
func _ask_interact(key: StringName) -> void:
	if is_host():
		_interact(multiplayer.get_remote_sender_id(), key, InteractTuning.HOST_SLACK)

@rpc("any_peer", "call_remote", "reliable")
func _ask_release(key: StringName) -> void:
	if is_host():
		_release(multiplayer.get_remote_sender_id(), key)

@rpc("any_peer", "call_remote", "reliable")
func _ask_use(look: Vector3) -> void:
	if is_host():
		_use(multiplayer.get_remote_sender_id(), look, InteractTuning.HOST_SLACK)

@rpc("any_peer", "call_remote", "reliable")
func _ask_drop() -> void:
	if is_host():
		_drop(multiplayer.get_remote_sender_id())

@rpc("any_peer", "call_remote", "reliable")
func _ask_select(slot: int) -> void:
	if is_host():
		_select(multiplayer.get_remote_sender_id(), slot)

@rpc("any_peer", "call_remote", "reliable")
func _ask_hide_pose(pose: int) -> void:
	if is_host():
		hiding.set_pose(multiplayer.get_remote_sender_id(), pose)

func _interact(peer_id: int, key: StringName, slack: float) -> void:
	var target := thing(key)
	var body := body_of(peer_id)
	if not is_open or target == null or body == null or body.is_stunned():
		return
	if is_settled(peer_id) and not (target is HideSpot and target.occupant == peer_id) \
			and not (target is SeatPiece and target.chair == seats.chair_of(peer_id)):
		return
	var o := target.offer(body, slack)
	if o and not o.blocker and not o.passive:
		if not (target is HideSpot or target is ItemHandle or target is SeatPiece):  # eşyaya uzanmayı ItemWorld gösterir
			_show_reach.rpc(peer_id, o.aim_at)
		target.perform(peer_id)

## Kapıya, kola uzanan el her makinede görünür.
@rpc("authority", "call_local", "reliable")
func _show_reach(peer_id: int, point: Vector3) -> void:
	var view := items.view_of(peer_id)
	if view:
		view.reach_to(point)

func _release(peer_id: int, key: StringName) -> void:
	var target := thing(key)
	if target:
		target.release(peer_id)

## Yalnızca host: tutan kişi hâlâ yerinde mi, boyu hâlâ yetiyor mu?
func can_keep(peer_id: int, target: Interactable) -> bool:
	var body := body_of(peer_id)
	if body == null or body.is_stunned() or is_settled(peer_id):
		return false
	var o := target.offer(body, InteractTuning.HOST_SLACK)
	return o != null and not o.blocker

func _can_use_hands(peer_id: int) -> bool:
	var body := body_of(peer_id)
	return is_open and body != null and not body.is_stunned() and not is_settled(peer_id)

func _use(peer_id: int, look: Vector3, slack: float) -> void:
	if not _can_use_hands(peer_id):
		return
	if darts.thrower == peer_id:
		darts.throw(peer_id, look)
		return
	var item := items.active_item(peer_id)
	if item and item.is_bait():
		items.place_bait(peer_id)
	elif item:
		items.throw(peer_id, look)
	else:
		pranks.shove(peer_id, look, slack)

func _drop(peer_id: int) -> void:
	if _can_use_hands(peer_id):
		items.put_down(peer_id)

func _select(peer_id: int, slot: int) -> void:
	if is_open and body_of(peer_id):
		items.select(peer_id, slot)

## Sesi audio/ masası çalar; sinyali de o ekler, o yüzden varlığına bakılır.
func play(cue: StringName, at: Vector3) -> void:
	if EventBus.has_signal(&"sound_requested"):
		EventBus.emit_signal(&"sound_requested", cue, at)

# --- Durumlar ---

## Yalnızca host: bir şeyin (kapı, kol) durumunu her makinede değiştirir.
func set_state(key: StringName, state: int) -> void:
	if thing(key).state != state:
		_sync_state.rpc(day, key, state, false)

@rpc("authority", "call_local", "reliable")
func _sync_state(for_day: int, key: StringName, state: int, sudden: bool) -> void:
	var target := thing(key)
	if for_day != day or target == null or target.state == state:
		return
	target.state = state
	target.on_state_changed(sudden)

## Şatosunu yeni kuran istemci son durumu ister: soygunun ortasında katılmış olabilir.
@rpc("any_peer", "call_remote", "reliable")
func _ask_everything(for_day: int) -> void:
	if not is_host() or for_day != day:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	stations.send_packed_to(peer_id)
	darts.send_to(peer_id)
	items.send_all_to(peer_id)
	for t: Interactable in _things.values():
		if t.state != t.first_state:
			_sync_state.rpc_id(peer_id, day, t.key, t.state, true)
