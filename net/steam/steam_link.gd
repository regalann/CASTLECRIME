class_name SteamLink
extends Node
## Steam istemcisi: oda (lobi), arkadaş daveti ve oyuncunun Steam adı. `Net.steam` olarak durur.
## GodotSteam eklentisi kurulu değilse veya Steam kapalıysa `is_ready()` yanlıştır;
## oyun doğrudan adresle çalışmayı sürdürür.

## host_id: lobi sahibinin Steam kimliği, girilemediyse 0.
signal _lobby_answered(host_id: int)

# Steamworks'ün sabitleri. Eklenti kurulu olmadan da derlensin diye `Steam.` ile yazılmadı.
const INIT_OK := 0
const RESULT_OK := 1
const LOBBY_FRIENDS_ONLY := 1
const ENTER_OK := 1
const ENTER_FULL := 4

## Son lobiye girme denemesinde Steam'in cevabı.
var last_answer := 0

var _steam: Object
var _new_peer: Callable
var _lobby := 0      # içinde olduğumuz
var _opening := false
var _entering := 0   # cevabı beklenen

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_process(false)
	# Testler ve sunucusuz araçlar geliştiricinin Steam'inde "oynuyor" görünmesin.
	if Engine.has_singleton(&"Steam") and DisplayServer.get_name() != "headless":
		start(Engine.get_singleton(&"Steam"), ClassDB.instantiate.bind(&"SteamMultiplayerPeer"))

func start(steam: Object, new_peer: Callable) -> void:
	var answer: Dictionary = steam.steamInitEx(NetConfig.STEAM_APP_ID, false)
	if answer["status"] != INIT_OK:
		push_warning("Steam bağlantısı yok: %s" % answer["verbal"])
		return
	_steam = steam
	_new_peer = new_peer
	_steam.lobby_created.connect(_on_lobby_created)
	_steam.lobby_joined.connect(_on_lobby_joined)
	_steam.join_requested.connect(_on_join_requested)
	set_process(true)
	var invited := invited_lobby(OS.get_cmdline_args())
	if invited:
		# Oyun davetle açıldı; ana sahne kurulsun.
		join.call_deferred(invited)

## Testler için: Steam hiç yokmuş gibi.
func stop() -> void:
	set_process(false)
	_steam = null

## Steam, daveti kabul edenin oyununu `+connect_lobby <lobi>` ile açar.
static func invited_lobby(args: PackedStringArray) -> int:
	var i := args.find("+connect_lobby")
	return args[i + 1].to_int() if i >= 0 and i + 1 < args.size() else 0

func _process(_delta: float) -> void:
	_steam.run_callbacks()

# --- Arayüz için ---

func is_ready() -> bool:
	return _steam != null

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

func can_invite() -> bool:
	return _lobby != 0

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

## Lobiye girer, sahibinin Steam kimliğini döndürür. Girilemezse veya vazgeçilirse 0.
func enter_lobby(lobby_id: int) -> int:
	if lobby_id <= 0:
		return 0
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
