extends Node
## Oturum: oda kurma, katılma, ayrılma ve oyuncu listesi. Autoload adı "Net".
## Olup biteni EventBus sinyalleriyle duyurur. Kullanımı: net/README.md

enum State { OFFLINE, CONNECTING, ONLINE }

const HOST_ID := 1

# session_ended ile gelen nedenler. Oyuncunun göreceği metni arayüz bu anahtarla bulur.
const REASON_LEFT := &"net_left"
const REASON_FULL := &"net_full"
const REASON_VERSION := &"net_version_mismatch"
const REASON_FAILED := &"net_connect_failed"
const REASON_HOST_LOST := &"net_host_lost"
const REASON_KICKED := &"net_kicked"

var state := State.OFFLINE
## `host` ve `join` ayrıca bir yol verilmezse bunu kullanır. Arkadaşlarla yalnızca Steam'den oynanır (`steam.host()`);
## testler ve denemeler buraya EnetTransport koyar.
var transport: NetTransport = SoloTransport.new()
## Kopup dönen oyuncuyu host'un tanıması için; yalnızca host'a gönderilir.
var identity := NetIdentity.load_or_create()
var players: Dictionary[int, NetPlayer] = {}

var movement: MovementSync
var events: EventRelay
var items: ItemSync
var steam: SteamLink

var _api: SceneMultiplayer
var _link: NetTransport  # bu oturumun yolu
## Oturum bir paketin ya da sinyalin içinde kapatılabilir; motor bu nesneyi o sırada hâlâ kullanıyor, silinmesin.
var _closed_peer: MultiplayerPeer
var _my_name := ""
var _address := ""
## Bu oyun penceresinin numarası, yalnızca host'a gönderilir. randi() olmaz: Godot onu açılış saatinden başlatır, yakın
## anlarda açılan iki oyun aynı numarayı alabilir ve host ikinciyi birincinin yeniden bağlanması sanıp onu çıkarır.
var _window := Crypto.new().generate_random_bytes(8).decode_s64(0)
var _admitted: Dictionary[int, Array] = {}  # kabul edilmiş, bağlantısı tamamlanmamış: id -> [ad, kimlik]
var _seats: Dictionary[String, int] = {}    # host: kimlik -> o kişinin son peer_id'si
var _hats: Dictionary[int, int] = {}        # host: peer_id -> askıdan seçtiği şapka; çıkana da saklanır
var _windows: Dictionary[int, int] = {}     # host: oyun penceresi -> son bağlantısının peer_id'si
var _attempt := 0
var _waited := 0.0                          # sn, katılmak istenen andan ya da host'un son cevabından beri
var _answered := false                      # katılırken host bir kez olsun cevap verdi
var _unanswered := 0.0                      # sn, girerken host'tan gelen son haberden beri
var _patience := 0.0                        # sn, _unanswered bunu geçince baştan bağlanılır; 0 ise bağlanılmaz
var _hosting := false
var _in_join := false
var _since_note := 0.0

func _ready() -> void:
	_api = multiplayer as SceneMultiplayer
	_api.auth_callback = _on_auth_data
	# Motorun kendi sınırı, donarken de sayar: kısa olursa uyanan host kapıdakini atar. Vazgeçmeye _watch_join karar verir.
	_api.auth_timeout = NetConfig.FROZEN_LIMIT
	_api.peer_authenticating.connect(_on_peer_authenticating)
	_api.peer_authentication_failed.connect(_on_peer_authentication_failed)
	_api.peer_connected.connect(_on_peer_connected)
	_api.peer_disconnected.connect(_on_peer_disconnected)
	_api.connection_failed.connect(_end.bind(REASON_FAILED), CONNECT_DEFERRED)
	_api.server_disconnected.connect(_end.bind(REASON_HOST_LOST), CONNECT_DEFERRED)
	EventBus.hat_requested.connect(_on_hat_requested)
	movement = MovementSync.new()
	events = EventRelay.new()
	items = ItemSync.new()
	steam = SteamLink.new()
	# RPC yolları her makinede aynı olmalı, bu yüzden adlar sabit.
	for part: Array in [[movement, "Movement"], [events, "Events"], [items, "Items"], [steam, "Steam"]]:
		part[0].name = part[1]
		add_child(part[0])

# --- Oturumu kullananlar için ---

func host(player_name: String, via: NetTransport = transport) -> Error:
	if state != State.OFFLINE:
		return ERR_ALREADY_IN_USE
	var peer := via.create_host()
	if peer == null:
		NetLog.write("Oda kurulamadı, bağlantı noktası dolu olabilir")
		return ERR_CANT_CREATE
	NetLog.write("Oda kuruldu. " + _about_me())
	_link = via
	_api.multiplayer_peer = peer
	_hosting = true
	state = State.ONLINE
	_add_player(HOST_ID, player_name)
	EventBus.session_started.emit()
	return OK

## OK dönerse sonuç sonra gelir: girince session_started, giremeyince session_ended(neden).
func join(address: String, player_name: String, via: NetTransport = transport) -> Error:
	if state != State.OFFLINE:
		return ERR_ALREADY_IN_USE
	NetLog.write("Bağlanılıyor: %s. %s" % [address, _about_me()])
	_link = via
	_my_name = player_name
	_address = address
	_waited = 0.0
	_answered = false
	_patience = via.retry_after
	state = State.CONNECTING
	_attempt += 1
	_in_join = true
	_connect_to(address, _attempt)
	_in_join = false
	return ERR_CANT_CONNECT if state == State.OFFLINE else OK

func _connect_to(address: String, attempt: int) -> void:
	_unanswered = 0.0
	var peer: MultiplayerPeer = await _link.create_client(address)
	if state != State.CONNECTING or attempt != _attempt:
		if peer:
			peer.close()  # beklerken vazgeçilmiş
	elif peer:
		_api.multiplayer_peer = peer
		_unanswered = 0.0  # Steam lobisinin cevabını beklemek host'un susması değildir
	elif _in_join:
		state = State.OFFLINE  # hatayı join döndürür
	else:
		_end(_link.failure)

## ENet cevapsız her paketi öncekinin iki katı bekleyip yineler. Art arda birkaç kayıpta ya da sanal ağ henüz
## kurulurken sıradaki deneme saniyeler sonraya kalır; onu beklemek yerine bağlantı baştan kurulur.
## Süreler fizik adımlarıyla sayılır: kendi oyunumuz donarken gelen cevaplar gecikmiş görünmez.
func _watch_join(delta: float) -> void:
	_waited += delta
	_unanswered += delta
	var peer := _api.multiplayer_peer
	var limit := _link.give_up_after
	if _answered:
		# Kapıyı açtıktan sonra donan host, oda içinde donan gibi beklenir.
		var frozen := _link.is_frozen(peer, HOST_ID, NetConfig.SILENCE_LIMIT)
		limit = NetConfig.FROZEN_LIMIT if frozen else NetConfig.FIRST_RUN_LIMIT
	if _waited > limit:
		_end(REASON_FAILED)
	elif _patience > 0.0 and _unanswered > _patience and not peer is OfflineMultiplayerPeer \
			and not _link.is_frozen(peer, HOST_ID, NetConfig.SIGN_LATE):
		NetLog.write("Cevap gelmedi, yeniden bağlanılıyor")
		if _answered:
			_patience *= 2.0
		peer.close()
		_connect_to(_address, _attempt)

func leave(reason := REASON_LEFT) -> void:
	_end(reason)

func is_online() -> bool:
	return state == State.ONLINE

## Hareketi gelmeyen oyuncu çökmedi, oyunu donmuş: son `within` saniyede yaşadığını bildirdi.
func is_frozen(peer_id: int, within: float) -> bool:
	return is_online() and _link.is_frozen(_api.multiplayer_peer, peer_id, within)

## Kararları bu makine mi veriyor? Bağlantı yokken de doğrudur; sahneler tek başına denenebilir.
func is_host() -> bool:
	return state == State.OFFLINE or _hosting

func my_id() -> int:
	return multiplayer.get_unique_id()

## Host'un bildirdiği son boy. Değişimi izlemek için EventBus.height_changed.
func height_of(peer_id: int) -> float:
	return events.last(&"height", peer_id, [peer_id, Tuning.HEIGHT_BASE])[1]

func set_ready(ready: bool) -> void:
	if not is_online():
		return
	if is_host():
		_apply_ready(HOST_ID, ready)
	else:
		_request_ready.rpc_id(HOST_ID, ready)

func everyone_ready() -> bool:
	return not players.is_empty() and players.values().all(func(p: NetPlayer) -> bool: return p.ready)

## Yalnızca host.
func kick(peer_id: int) -> void:
	if not is_online() or not is_host() or peer_id == HOST_ID or not players.has(peer_id):
		return
	_kicked.rpc_id(peer_id)
	# Haber ulaşsın diye biraz bekle; istemci kendisi ayrılmadıysa bağlantıyı kes.
	await get_tree().create_timer(0.5).timeout
	if is_online() and players.has(peer_id):
		_drop(peer_id)

# --- Kabul ---

## Odaya yalnızca aynı paketi açan girer. Farklı paketlerin RPC'leri birbirini tutmaz: oyuncu girer ama eşya alamaz.
## tools/build_windows.sh her pakete ayrı sürüm yazar; kaynaktan çalışanda boştur.
static func _version() -> String:
	return ProjectSettings.get_setting("application/config/version", "")

static func _about_me() -> String:
	return "Sürüm: %s" % (_version() if _version() else "kaynaktan")

func _on_peer_authenticating(peer_id: int) -> void:
	if _api.is_server():
		NetLog.write("%d kapıda" % peer_id)
	else:
		NetLog.write("Odayı kuran cevap verdi")
		_answered = true
		if not _link.retry_when_open:
			_patience = 0.0
		_waited = 0.0
		_unanswered = 0.0
		_api.send_auth(peer_id, var_to_bytes([_version(), _my_name, identity, _window]))

func _on_auth_data(peer_id: int, data: PackedByteArray) -> void:
	if _api.is_server():
		_host_check(peer_id, bytes_to_var(data) if data.size() <= NetConfig.MAX_HELLO_BYTES else null)
		return
	var answer := data.get_string_from_utf8()
	if answer.is_empty():
		_waited = 0.0
		_unanswered = 0.0
		_patience *= 2.0  # yavaş bilgisayar bizi odaya eklerken donabilir
		_api.complete_auth(peer_id)
	else:
		# Çağrının içinde bağlantı kapatılmaz.
		_end.call_deferred(StringName(answer))

## Boş cevap kabul, dolu cevap ret nedenidir. Reddedilen kendisi ayrılır, ayrılmazsa süresi dolunca düşer.
func _host_check(peer_id: int, hello: Variant) -> void:
	if _admitted.has(peer_id):
		return
	var reason := &""
	if not (hello is Array and hello.size() == 4 and hello[0] is String and hello[1] is String and hello[2] is String
			and hello[3] is int):
		reason = REASON_VERSION
	elif hello[0] != _version():
		reason = REASON_VERSION
	else:
		_drop_earlier(hello[3])
		_drop_ghosts(hello[2])
	if not reason and players.size() + _admitted.size() >= Tuning.MAX_PLAYERS:
		reason = REASON_FULL
	_api.send_auth(peer_id, String(reason).to_utf8_buffer() if reason else PackedByteArray([0]))
	if reason:
		var theirs := str(hello[0]) if hello is Array and hello else "?"
		NetLog.write("%d alınmadı: %s, sürümü: %s" % [peer_id, reason, theirs.c_escape().left(40)])
	else:
		_admitted[peer_id] = [hello[1], hello[2]]
		_windows[hello[3]] = peer_id
		_api.complete_auth(peer_id)

## Baştan bağlananın önceki denemesi host'a girmiş olabilir. Hemen çıkarılır: yoksa aynı kişi odada iki kez görünür,
## beşinci gelense kendi eski yeri yüzünden "oda dolu" cevabı alır.
func _drop_earlier(window: int) -> void:
	var old: int = _windows.get(window, 0)
	if _admitted.erase(old):
		_api.disconnect_peer(old)
	elif players.has(old):
		NetLog.write("%s yeniden bağlandı" % players[old].name)
		_drop(old)

## Bağlantısı kopan oyuncu, host bunu fark etmeden geri gelebilir. Susan eski hâli hemen çıkarılır.
func _drop_ghosts(token: String) -> void:
	for key: String in _seats:
		var old := _seats[key]
		if key.get_slice("#", 0) == token and players.has(old) and movement.is_ghost(old):
			NetLog.write("%s kopmuştu, geri geldi" % players[old].name)
			_drop(old)

## Aynı bilgisayarda açılan ikinci oyun aynı kimliği taşır; ona "#2" diye ayrı yer verilir.
func _take_seat(peer_id: int, token: String) -> void:
	if token.is_empty():
		return
	var key := token
	var n := 2
	while _seats.has(key) and players.has(_seats[key]):
		key = "%s#%d" % [token, n]
		n += 1
	if _seats.has(key):
		if _hats.has(_seats[key]):
			_hats[peer_id] = _hats[_seats[key]]
		EventBus.player_rejoined.emit(_seats[key], peer_id)
	_seats[key] = peer_id

func _on_peer_authentication_failed(peer_id: int) -> void:
	_admitted.erase(peer_id)
	if state == State.CONNECTING:
		_end.call_deferred(REASON_FAILED)

func _on_peer_connected(peer_id: int) -> void:
	if _api.is_server():
		_link.configure_peer(_api.multiplayer_peer, peer_id)
		var hello: Array = _admitted[peer_id]
		_admitted.erase(peer_id)
		_take_seat(peer_id, hello[1])
		_add_player(peer_id, hello[0])
		movement.expect(peer_id)
		movement.send_all_to(peer_id)
		events.send_snapshot_to(peer_id)
		items.send_all_to(peer_id)
	elif peer_id == HOST_ID:
		_link.configure_peer(_api.multiplayer_peer, peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if _api.is_server() and players.has(peer_id):
		_remove_player(peer_id)
		_broadcast_players()

## disconnect_peer bağlantıyı biz kesince peer_disconnected yaymaz. O sinyali öteki sistemler de dinler
## (ai/, rules/); yayılmazsa giden oyuncuya veri göndermeyi sürdürürler. Listeyi de aynı sinyal günceller.
func _drop(peer_id: int) -> void:
	_api.disconnect_peer(peer_id)
	_api.peer_disconnected.emit(peer_id)

## Çökeni ve interneti kesileni ENet'in cevapsız paketlerinden değil, kesilen hareketinden anlarız.
func _physics_process(delta: float) -> void:
	if state == State.CONNECTING:
		_watch_join(delta)
	if state != State.ONLINE:
		return
	_note_quality(delta)
	if not _hosting:
		if movement.is_lost(HOST_ID):
			NetLog.write("Odayı kurandan haber gelmiyor")
			_end(REASON_HOST_LOST)
		return
	for id: int in players.keys():
		if movement.is_lost(id):
			NetLog.write("%s adlı oyuncudan haber gelmiyor" % players[id].name)
			_drop(id)

## "Oyun takılıyor" diyenin sorunu ağda mı, bilgisayarında mı, günlükteki bu satırlardan anlaşılır.
func _note_quality(delta: float) -> void:
	_since_note += delta
	if _since_note < NetConfig.NOTE_INTERVAL:
		return
	_since_note = 0.0
	var parts: Array[String] = ["%d kare/sn" % Engine.get_frames_per_second()]
	for id: int in players:
		var quality := _link.quality(_api.multiplayer_peer, id)
		if quality:
			parts.append("%s: %s" % [players[id].name, quality])
	if parts.size() > 1:
		NetLog.write(", ".join(parts))

func _end(reason: StringName) -> void:
	if state == State.OFFLINE:
		return
	NetLog.write("Oturum bitti: %s" % reason)
	var was_host := _hosting
	_hosting = false
	state = State.OFFLINE
	_closed_peer = _api.multiplayer_peer
	_closed_peer.close()
	_api.multiplayer_peer = OfflineMultiplayerPeer.new()
	_link.close()
	_admitted.clear()
	_seats.clear()
	_hats.clear()
	_windows.clear()
	for id: int in players.keys():
		_remove_player(id)
	movement.reset()
	items.reset()
	if not was_host:
		events.reset()
	EventBus.session_ended.emit(reason)

# --- Oyuncu listesi (karar host'ta) ---

func _add_player(peer_id: int, wanted_name: String) -> void:
	var slot := 0
	while players.values().any(func(p: NetPlayer) -> bool: return p.slot == slot):
		slot += 1
	var taken: Array = players.values().map(func(p: NetPlayer) -> String: return p.name)
	_insert_player(NetPlayer.new(peer_id, unique_name(wanted_name, taken, slot), slot, false, _hats.get(peer_id, slot)))
	_broadcast_players()

func _insert_player(player: NetPlayer) -> void:
	players[player.peer_id] = player
	NetLog.write("%s girdi (%d)" % [player.name, player.peer_id])
	EventBus.player_joined.emit(player.peer_id)

func _remove_player(peer_id: int) -> void:
	if state == State.ONLINE:
		NetLog.write("%s çıktı" % players[peer_id].name)
	players.erase(peer_id)
	movement.remove_player(peer_id)
	events.remove_player(peer_id)
	EventBus.player_left.emit(peer_id)

static func unique_name(wanted: String, taken: Array, slot: int) -> String:
	var base := wanted.strip_escapes().strip_edges().left(NetConfig.MAX_NAME_LENGTH)
	if base.is_empty():
		base = "P%d" % (slot + 1)
	var result := base
	var n := 2
	while result in taken:
		var suffix := " %d" % n
		result = base.left(NetConfig.MAX_NAME_LENGTH - suffix.length()) + suffix
		n += 1
	return result

func _broadcast_players() -> void:
	_sync_players.rpc(players.values().map(func(p: NetPlayer) -> Array: return p.to_array()))
	EventBus.lobby_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _sync_players(list: Array) -> void:
	var first := state == State.CONNECTING
	state = State.ONLINE
	var present: Array[int] = []
	for entry: Array in list:
		var player := NetPlayer.from_array(entry)
		present.append(player.peer_id)
		if players.has(player.peer_id):
			players[player.peer_id] = player
		else:
			_insert_player(player)
	for id: int in players.keys():
		if id not in present:
			_remove_player(id)
	if first:
		movement.expect(HOST_ID)
		EventBus.session_started.emit()
	EventBus.lobby_changed.emit()

@rpc("any_peer", "call_remote", "reliable")
func _request_ready(ready: bool) -> void:
	if is_host():
		_apply_ready(multiplayer.get_remote_sender_id(), ready)

func _apply_ready(peer_id: int, ready: bool) -> void:
	if players.has(peer_id) and players[peer_id].ready != ready:
		players[peer_id].ready = ready
		_broadcast_players()

## Aynı şapkayı birkaç kişi takabilir; oyuncuları kazağın rengi ayırır.
func _on_hat_requested(peer_id: int, hat: int) -> void:
	if is_host() and players.has(peer_id) and players[peer_id].hat != hat:
		_hats[peer_id] = hat
		players[peer_id].hat = hat
		_broadcast_players()

@rpc("authority", "call_remote", "reliable")
func _kicked() -> void:
	_end.call_deferred(REASON_KICKED)
