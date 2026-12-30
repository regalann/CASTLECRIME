class_name EventRelay
extends Node
## Host'un verdiği kararları (EventBus sinyalleri) istemcilerde yeniden yayar,
## istemcinin boy verme, mırıldanma ve emote isteğini host'a taşır, sonradan gelene son durumu anlatır.

## İletilen sinyal -> [grup, hangi alanı kimlik]. Aynı grup ve kimlikte yalnızca son olay saklanır,
## sonradan gelene o anlatılır. Grubu boş olan anlık olaydır, saklanmaz.
const RELAYED: Dictionary[StringName, Array] = {
	&"phase_changed": [&"phase", -1],
	&"crew_size_changed": [&"crew", -1],
	&"night_rolled": [&"night", -1],
	&"owner_state_changed": [&"owner", -1],
	&"owner_sleep_changed": [&"sleep", -1],
	&"owner_sleepless": [&"sleepless", -1],
	&"loot_total_changed": [&"loot", -1],
	&"heist_time_changed": [&"time", -1],
	&"hideout_changed": [&"hideout", -1],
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
	&"obstacle_state_changed": [&"obstacle", 0],
	&"noise_mask_changed": [&"mask", -1],
	&"castle_cycle_changed": [&"cycle", 0],
	&"player_grabbed": [&"grabbed", 0],
	&"player_released": [&"grabbed", 0],
	&"humming_changed": [&"humming", 0],
	&"player_stunned": [&"", -1],
	&"player_shoved": [&"", -1],
	&"player_emoted": [&"emote", 0],
}
## Durumu bitiren olaylar: saklanan kaydı siler. Sonradan gelen için zaten hiç başlamamıştır.
const ENDINGS: Array[StringName] = [&"height_flow_stopped", &"hide_exited", &"player_freed", &"player_released"]
## Sonradan gelene bu sırayla önce anlatılanlar. Şato evreyi duyunca kurulur ve rafları kişi sayısına göre
## yerleştirir, eşyaları gecenin sayısına göre dağıtır; ikisi de ondan önce bilinmeli. Öteki sistemler de evre değişince kendini sıfırlayabilir.
const FIRST_GROUPS: Array[StringName] = [&"crew", &"night", &"phase"]
const PEER_GROUPS: Array[StringName] = [&"height", &"flow", &"hide", &"caught", &"grabbed", &"humming", &"emote"]
const DAILY_GROUPS: Array[StringName] = [&"sleep", &"sleepless", &"cat", &"item", &"hide", &"caught", &"obstacle", &"mask", &"cycle", &"grabbed"]
## Bir oyuncunun saniyede başlatabileceği en çok emote. Bırakma isteği sayılmaz: atılsa hareket hiç bitmezdi.
const MAX_EMOTES := 10

var _state: Dictionary[Array, Array] = {}  # [grup, kimlik] -> [sinyal, alanlar]
var _emotes: Dictionary[int, Array] = {}   # host: oyuncu -> [hangi saniye, o saniyede kaç emote]

func _ready() -> void:
	for signal_name: StringName in RELAYED:
		# Tabloda olup EventBus'a henüz eklenmemiş sinyal (öteki masaların işi) atlanır.
		if EventBus.has_signal(signal_name):
			EventBus.connect(signal_name, _on_decision.bind(signal_name))
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.height_give_requested.connect(_on_give_requested)
	EventBus.emote_requested.connect(_on_emote_requested)

## Bir gruptaki son olayın alanları; yoksa missing.
func last(group: StringName, id: Variant, missing: Array) -> Array:
	return _state[[group, id]][1] if _state.has([group, id]) else missing

## Başkasının odasına girerken ve çıkınca. Kendi odamızda durum, oda açılmadan önce de birikir.
func reset() -> void:
	_state.clear()

func remove_player(peer_id: int) -> void:
	for group in PEER_GROUPS:
		_state.erase([group, peer_id])
	_emotes.erase(peer_id)

# --- Host -> istemciler ---

func _on_decision(...args: Array) -> void:
	var signal_name: StringName = args.pop_back()
	if signal_name == &"phase_changed" and args[0] in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:
		for old: Array in _state.keys():
			if old[0] in DAILY_GROUPS:
				_state.erase(old)
	var rule: Array = RELAYED[signal_name]
	var key := [rule[0], args[rule[1]] if rule[1] >= 0 else 0]
	if signal_name in ENDINGS or (signal_name == &"player_emoted" and not args[1]):
		_state.erase(key)
	elif rule[0]:
		_state[key] = [signal_name, args]
	if not Net.is_online():
		return
	if Net.is_host():
		for peer_id in multiplayer.get_peers():
			# Mırıldanan kendi tuşunu zaten biliyor; yankısı geç gelir ve sesi kekeletir.
			if signal_name != &"humming_changed" or peer_id != args[0]:
				_repeat.rpc_id(peer_id, signal_name, args)
	elif signal_name == &"humming_changed" and args[0] == Net.my_id():
		_request_humming.rpc_id(Net.HOST_ID, args[1])

func send_snapshot_to(peer_id: int) -> void:
	for group in FIRST_GROUPS:
		if _state.has([group, 0]):
			_repeat.rpc_id(peer_id, _state[[group, 0]][0], _state[[group, 0]][1])
	for key: Array in _state:
		if key[0] not in FIRST_GROUPS:
			_repeat.rpc_id(peer_id, _state[key][0], _state[key][1])

@rpc("authority", "call_remote", "reliable")
func _repeat(signal_name: StringName, args: Array) -> void:
	if RELAYED.has(signal_name) and EventBus.has_signal(signal_name):
		Signal(EventBus, signal_name).emit.callv(args)

# --- İstemcinin istekleri ---

func _on_give_requested(giver_id: int, target_id: int) -> void:
	if Net.is_online() and not Net.is_host() and giver_id == Net.my_id():
		_request_give.rpc_id(Net.HOST_ID, target_id)

## Veren her zaman gönderendir; başkasının boyu verilemez.
@rpc("any_peer", "call_remote", "reliable")
func _request_give(target_id: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if Net.is_online() and Net.is_host() and Net.players.has(sender):
		EventBus.height_give_requested.emit(sender, target_id)

@rpc("any_peer", "call_remote", "reliable")
func _request_humming(on: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if Net.is_online() and Net.is_host() and Net.players.has(sender) and EventBus.has_signal(&"humming_changed"):
		EventBus.emit_signal(&"humming_changed", sender, on)

func _on_emote_requested(peer_id: int, emote: StringName) -> void:
	if Net.is_online() and not Net.is_host() and peer_id == Net.my_id():
		_request_emote.rpc_id(Net.HOST_ID, emote)

## Yapan her zaman gönderendir. Kesinti bitince birikenler bir anda gelir; aralarındaki süreye değil sayılarına bakılır.
@rpc("any_peer", "call_remote", "reliable")
func _request_emote(emote: StringName) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not Net.is_online() or not Net.is_host() or not Net.players.has(sender):
		return
	if emote:
		var second := Time.get_ticks_msec() / 1000
		var count: Array = _emotes.get_or_add(sender, [second, 0])
		if count[0] != second:
			count.assign([second, 0])
		count[1] += 1
		if emote not in Emotes.ALL or count[1] > MAX_EMOTES:
			return
	EventBus.emote_requested.emit(sender, emote)

# --- Gürültü ---
# STEP iletilmez: her makine adımları gövdelerin hareketinden kendisi hesaplar (player/).
# VOICE iletilmez: host onu gelen ses paketlerinden kendisi çıkarır (voice/).
# Ötekiler (eşya, kedi, engel) host'ta doğar, istemcilere ses çalınsın diye gider.

func _on_noise_made(position: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if Net.is_online() and Net.is_host() and kind != EventBus.NoiseKind.STEP and kind != EventBus.NoiseKind.VOICE:
		_repeat_noise.rpc(position, loudness, kind, peer_id)

@rpc("authority", "call_remote", "reliable")
func _repeat_noise(position: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	EventBus.noise_made.emit(position, loudness, kind, peer_id)
