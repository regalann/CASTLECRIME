class_name EventRelay
extends Node
## Host'un verdiği kararları (EventBus sinyalleri) istemcilerde yeniden yayar,
## istemcinin boy verme isteğini host'a taşır, sonradan gelene son durumu anlatır.

## İletilen sinyal -> [grup, hangi alanı kimlik]. Aynı grup ve kimlikte yalnızca son olay saklanır,
## sonradan gelene o anlatılır. Grubu boş olan anlık olaydır, saklanmaz.
const RELAYED: Dictionary[StringName, Array] = {
	&"phase_changed": [&"phase", -1],
	&"owner_state_changed": [&"owner", -1],
	&"loot_total_changed": [&"loot", -1],
	&"heist_time_changed": [&"time", -1],
	&"noise_meter_changed": [&"meter", -1],
	&"toast_requested": [&"", -1],
	&"height_changed": [&"height", 0],
	&"height_flow_started": [&"flow", 0],
	&"height_flow_stopped": [&"flow", 0],
	&"cat_state_changed": [&"cat", 0],
	&"item_picked_up": [&"item", 0],
	&"item_dropped": [&"item", 0],
	&"item_secured": [&"item", 0],
	&"hide_entered": [&"hide", 1],
	&"hide_exited": [&"hide", 1],
	&"player_caught": [&"caught", 0],
	&"player_freed": [&"caught", 0],
}
## Durumu bitiren olaylar: saklanan kaydı siler. Sonradan gelen için zaten hiç başlamamıştır.
const ENDINGS: Array[StringName] = [&"height_flow_stopped", &"hide_exited", &"player_freed"]
const PEER_GROUPS: Array[StringName] = [&"height", &"flow", &"hide", &"caught"]
const DAILY_GROUPS: Array[StringName] = [&"cat", &"item", &"hide", &"caught"]

var _state: Dictionary[Array, Array] = {}  # [grup, kimlik] -> [sinyal, alanlar]

func _ready() -> void:
	for signal_name: StringName in RELAYED:
		# Tabloda olup EventBus'a henüz eklenmemiş sinyal (öteki masaların işi) atlanır.
		if EventBus.has_signal(signal_name):
			EventBus.connect(signal_name, _on_decision.bind(signal_name))
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.height_give_requested.connect(_on_give_requested)

## Bir gruptaki son olayın alanları; yoksa missing.
func last(group: StringName, id: int, missing: Array) -> Array:
	return _state[[group, id]][1] if _state.has([group, id]) else missing

## Başkasının odasına girerken ve çıkınca. Kendi odamızda durum, oda açılmadan önce de birikir.
func reset() -> void:
	_state.clear()

func remove_player(peer_id: int) -> void:
	for group in PEER_GROUPS:
		_state.erase([group, peer_id])

# --- Host -> istemciler ---

func _on_decision(...args: Array) -> void:
	var signal_name: StringName = args.pop_back()
	if signal_name == &"phase_changed" and args[0] == EventBus.Phase.LOBBY:
		for old: Array in _state.keys():
			if old[0] in DAILY_GROUPS:
				_state.erase(old)
	var rule: Array = RELAYED[signal_name]
	var key := [rule[0], args[rule[1]] if rule[1] >= 0 else 0]
	if signal_name in ENDINGS:
		_state.erase(key)
	elif rule[0]:
		_state[key] = [signal_name, args]
	if Net.is_online() and Net.is_host():
		_repeat.rpc(signal_name, args)

func send_snapshot_to(peer_id: int) -> void:
	# Önce evre: öteki sistemler evre değişince kendini sıfırlayabilir.
	if _state.has([&"phase", 0]):
		_repeat.rpc_id(peer_id, _state[[&"phase", 0]][0], _state[[&"phase", 0]][1])
	for key: Array in _state:
		if key[0] != &"phase":
			_repeat.rpc_id(peer_id, _state[key][0], _state[key][1])

@rpc("authority", "call_remote", "reliable")
func _repeat(signal_name: StringName, args: Array) -> void:
	if RELAYED.has(signal_name) and EventBus.has_signal(signal_name):
		Signal(EventBus, signal_name).emit.callv(args)

# --- Boy verme isteği ---

func _on_give_requested(giver_id: int, target_id: int) -> void:
	if Net.is_online() and not Net.is_host() and giver_id == Net.my_id():
		_request_give.rpc_id(Net.HOST_ID, target_id)

## Veren her zaman gönderendir; başkasının boyu verilemez.
@rpc("any_peer", "call_remote", "reliable")
func _request_give(target_id: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if Net.is_online() and Net.is_host() and Net.players.has(sender):
		EventBus.height_give_requested.emit(sender, target_id)

# --- Gürültü ---
# STEP iletilmez: her makine adımları gövdelerin hareketinden kendisi hesaplar (player/).
# VOICE iletilmez: host onu gelen ses paketlerinden kendisi çıkarır (voice/).
# ITEM ve CAT host'ta doğar, istemcilere ses çalınsın diye gider.

func _on_noise_made(position: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if Net.is_online() and Net.is_host() and (kind == EventBus.NoiseKind.ITEM or kind == EventBus.NoiseKind.CAT):
		_repeat_noise.rpc(position, loudness, kind, peer_id)

@rpc("authority", "call_remote", "reliable")
func _repeat_noise(position: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	EventBus.noise_made.emit(position, loudness, kind, peer_id)
