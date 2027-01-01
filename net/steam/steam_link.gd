class_name SteamLink
extends Node
## Steam istemcisi: oda (lobi), arkadaş daveti ve oyuncunun Steam adı. `Net.steam` olarak durur.
## Arkadaşlarla oynamanın tek yoludur. GodotSteam eklentisi kurulu değilse veya Steam kapalıysa `is_ready()` yanlıştır,
## yalnızca tek başına oynanır.

## host_id: lobi sahibinin Steam kimliği, girilemediyse 0.
signal _lobby_answered(host_id: int)
## `rooms` değişti.
signal rooms_changed()

# Steamworks'ün sabitleri. Eklenti kurulu olmadan da derlensin diye `Steam.` ile yazılmadı.
const INIT_OK := 0
const FRIENDS := 4   # yalnızca karşılıklı arkadaşlar
const RESULT_OK := 1
const LOBBY_FRIENDS_ONLY := 1
const ENTER_OK := 1
const ENTER_FULL := 4

const LOOK_EVERY := 2.0    # sn, arkadaşların odalarına bu arayla bakılır
const RETRY_EVERY := 5.0   # sn, Steam oyundan sonra açılmış olabilir
# Lobinin üstündeki işaret: 480 numarasını deneyen başka oyunların odaları listeye girmesin.
const MARK := "game"
const OURS := "CASTLECRIME"

## Arkadaşların girilebilecek odaları: lobi kimliği -> içindeki arkadaşın adı. Biz bir odadayken boştur.
var rooms: Dictionary[int, String] = {}
## Son lobiye girme denemesinde Steam'in cevabı.
var last_answer := 0

var _steam: Object
var _closed: Object  # eklenti var ama Steam'e bağlanılamadı
var _new_peer: Callable
var _lobby := 0      # içinde olduğumuz
var _opening := false
var _entering := 0   # cevabı beklenen
var _wait := 0.0     # sonraki bakışa veya denemeye

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	# Testler ve sunucusuz araçlar geliştiricinin Steam'inde "oynuyor" görünmesin.
	if Engine.has_singleton(&"Steam") and DisplayServer.get_name() != "headless":
		start(Engine.get_singleton(&"Steam"), ClassDB.instantiate.bind(&"SteamMultiplayerPeer"))

## Steam kapalıysa açılana kadar arada bir yeniden dener.
func start(steam: Object, new_peer: Callable) -> void:
	_new_peer = new_peer
	var answer := _connect_to(steam)
	if answer != "":
		push_warning("Steam bağlantısı yok: %s" % answer)
		_closed = steam
		_wait = RETRY_EVERY
		set_process(true)

## Olmadıysa nedenini döndürür.
func _connect_to(steam: Object) -> String:
	var answer: Dictionary = steam.steamInitEx(app_id(), false)
	if answer["status"] != INIT_OK:
		return answer["verbal"]
	_closed = null
	_steam = steam
	_wait = 0.0
	_steam.lobby_created.connect(_on_lobby_created)
	_steam.lobby_joined.connect(_on_lobby_joined)
	_steam.join_requested.connect(_on_join_requested)
	set_process(true)
	var invited := invited_lobby(OS.get_cmdline_args())
	if invited:
		# Oyun davetle açıldı; ana sahne kurulsun.
		join.call_deferred(invited)
	return ""

## Testler için: Steam hiç yokmuş gibi.
func stop() -> void:
	set_process(false)
	_steam = null
	_closed = null
	rooms = {}

## Steam, açtığı oyuna numarasını söyler; aynı paket hem Playtest'te hem asıl oyunda çalışır. Steam'in dışından açılan
## oyun, paketin project.godot'una yazılan numarayı kullanır. Steam, kütüphaneye elle eklenen oyuna 0 der.
static func app_id(from_steam := OS.get_environment("SteamAppId")) -> int:
	if from_steam.to_int() > 0:
		return from_steam.to_int()
	return ProjectSettings.get_setting("application/config/steam_app_id", NetConfig.STEAM_TRIAL_APP_ID)

## Steam, daveti kabul edenin oyununu `+connect_lobby <lobi>` ile açar.
static func invited_lobby(args: PackedStringArray) -> int:
	var i := args.find("+connect_lobby")
	return args[i + 1].to_int() if i >= 0 and i + 1 < args.size() else 0

func _process(delta: float) -> void:
	_wait -= delta
	if _steam:
		_steam.run_callbacks()
	if _wait > 0.0:
		return
	if _steam:
		_wait = LOOK_EVERY
		_show(_friends_rooms())
	elif Net.state == Net.State.OFFLINE:
		_wait = RETRY_EVERY
		_connect_to(_closed)

func _show(found: Dictionary[int, String]) -> void:
	if found != rooms:
		rooms = found
		rooms_changed.emit()

func _friends_rooms() -> Dictionary[int, String]:
	var found: Dictionary[int, String] = {}
	if Net.state != Net.State.OFFLINE:
		return found
	for i: int in _steam.getFriendCount(FRIENDS):
		var friend: int = _steam.getFriendByIndex(i, FRIENDS)
		var game: Dictionary = _steam.getFriendGamePlayed(friend)
		var lobby: int = game.get("lobby", 0)
		if game.get("id", 0) != app_id() or lobby == 0 or lobby in found:
			continue
		match _steam.getLobbyData(lobby, MARK):
			OURS:
				found[lobby] = _steam.getFriendPersonaName(friend)
			"":
				_steam.requestLobbyData(lobby)  # girmediğimiz lobinin bilgisi istenince gelir, sonraki bakışta görülür
	return found

# --- Arayüz için ---

func is_ready() -> bool:
	return _steam != null

## Eklenti var ama Steam kapalı: oyuncuya Steam'i açması söylenebilir. Açınca `is_ready()` kendiliğinden doğru olur.
func is_closed() -> bool:
	return _closed != null

func player_name() -> String:
	return _steam.getPersonaName()

## Yalnızca arkadaşların girebildiği oda. Sonrası Net.host ile aynıdır.
func host() -> Error:
	if not is_ready():
		return ERR_UNAVAILABLE
	return Net.host(player_name(), SteamTransport.new(self))

## Başka bir odadaysak önce ondan çıkar. Sonuç Net.join gibi sinyalle gelir.
func join(lobby_id: int) -> Error:
	if not is_ready():
		return ERR_UNAVAILABLE
	Net.leave()
	return Net.join(str(lobby_id), player_name(), SteamTransport.new(self))

## Pencere her bilgisayarda açılamaz: oyun Steam'in içinden başlatılmadıysa Steam üstüne çizemeyebilir. Arkadaş odayı
## `rooms`tan da görür.
func can_invite() -> bool:
	return _lobby != 0 and _steam.isOverlayEnabled()

## Steam'in arkadaş davet penceresini açar.
func invite() -> void:
	if can_invite():
		_steam.activateGameOverlayInviteDialog(_lobby)

# --- SteamTransport için ---

## SteamMultiplayerPeer; sınıf eklentiyle geldiği için türü yazılamaz.
func new_peer() -> Variant:
	var peer: Variant = _new_peer.call()
	# İstemciler birbirine host üzerinden ulaşsın; sesli sohbet buna dayanır.
	if &"server_relay" in peer:
		peer.server_relay = true
	return peer

func open_lobby() -> void:
	_opening = true
	_steam.createLobby(LOBBY_FRIENDS_ONLY, Tuning.MAX_PLAYERS)

## Lobiye girer, sahibinin Steam kimliğini döndürür. Girilemezse veya vazgeçilirse 0. İçindeysek hemen döner.
func enter_lobby(lobby_id: int) -> int:
	if lobby_id <= 0:
		return 0
	if lobby_id == _lobby:
		return _steam.getLobbyOwner(lobby_id)
	_entering = lobby_id
	last_answer = 0
	_steam.joinLobby(lobby_id)
	return await _lobby_answered

func leave_lobby() -> void:
	if _lobby:
		_steam.leaveLobby(_lobby)
	_lobby = 0
	_opening = false
	if _entering:
		_entering = 0
		_lobby_answered.emit(0)

# --- Steam'in cevapları ---

func _on_lobby_created(result: int, lobby_id: int) -> void:
	if result != RESULT_OK:
		if _opening:
			# Kimsenin giremeyeceği odada bekletmeyelim.
			Net.leave(Net.REASON_FAILED)
	elif _opening:
		_opening = false
		_lobby = lobby_id
		_steam.setLobbyData(lobby_id, MARK, OURS)
	else:
		_steam.leaveLobby(lobby_id)  # cevap gelmeden oda kapatılmış

## Lobiyi kurana da gelir.
func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if lobby_id == _entering:
		_entering = 0
		last_answer = response
		if response == ENTER_OK:
			_lobby = lobby_id
		_lobby_answered.emit(_steam.getLobbyOwner(lobby_id) if response == ENTER_OK else 0)
	elif response == ENTER_OK and lobby_id != _lobby and _steam.getLobbyOwner(lobby_id) != _steam.getSteamID():
		_steam.leaveLobby(lobby_id)  # cevap gelmeden vazgeçilmiş

## Oyuncu Steam'de daveti kabul etti veya arkadaşının adından "Oyuna katıl" dedi.
func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	if lobby_id != _lobby:
		join(lobby_id)
