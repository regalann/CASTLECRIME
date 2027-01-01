extends TestCase
## Steam lobisinin akışı, sahte bir Steam ile. Gerçek bağlantı test_net_session.gd'de.

var steam: FakeSteam
var endings: Array[StringName] = []

func before_each() -> void:
	steam = FakeSteam.new("Ada", randi_range(40001, 50000))
	endings.clear()
	EventBus.session_ended.connect(_on_ended)

func after_each() -> void:
	Net.leave()
	Net.steam.stop()
	EventBus.session_ended.disconnect(_on_ended)

func _on_ended(reason: StringName) -> void:
	endings.append(reason)

func _start() -> void:
	Net.steam.start(steam, FakeSteamPeer.new)

## Cevaplar kare başında gelir. `frames` fizik adımı sayar, yavaş bir karede birkaçı birden geçer.
func _answers() -> void:
	for i in 2:
		await get_tree().process_frame

func test_without_steam() -> void:
	check("Steam yokken hazır değil", not Net.steam.is_ready() and not Net.steam.can_invite())
	equal("oda açılmaz", Net.steam.host(), ERR_UNAVAILABLE)
	equal("katılınmaz", Net.steam.join(5), ERR_UNAVAILABLE)
	steam.init_status = 2
	_start()
	check("Steam kapalıyken de hazır değil", not Net.steam.is_ready())
	equal("davetle açılış", SteamLink.invited_lobby(["x", "+connect_lobby", "109775240917738149"]), 109775240917738149)
	equal("davetsiz açılış", SteamLink.invited_lobby(["x", "+connect_lobby"]), 0)

func test_host() -> void:
	_start()
	equal("oda açılır", Net.steam.host(), OK)
	equal("Steam adıyla", Net.players[1].name, "Ada")
	await _answers()
	Net.steam.invite()
	equal("davet penceresi bu lobi için açılır", steam.invited_to, [steam._own_lobby])
	check("kendi lobimizden çıkılmaz", steam.left.is_empty())
	Net.leave()
	equal("oda kapanınca lobiden çıkılır", steam.left, [steam._own_lobby])
	check("artık davet edilemez", not Net.steam.can_invite())

func test_lobby_refused() -> void:
	_start()
	steam.create_result = 2
	Net.steam.host()
	await _answers()
	equal("lobi açılamazsa oda kapanır", [Net.state, endings], [Net.State.OFFLINE, [&"net_connect_failed"]])

func test_lobby_created_too_late() -> void:
	_start()
	steam.silent = true
	Net.steam.host()
	Net.leave()
	steam.silent = false
	await _answers()
	equal("cevabı beklerken kapatılan oda geride lobi bırakmaz", steam.left, [steam._own_lobby])

func test_full_lobby() -> void:
	_start()
	steam.enter_response = SteamLink.ENTER_FULL
	equal("katılma başlar", Net.steam.join(12), OK)
	equal("cevap bekleniyor", Net.state, Net.State.CONNECTING)
	await _answers()
	equal("dolu lobi", [Net.state, endings], [Net.State.OFFLINE, [&"net_full"]])

func test_cancelled_join() -> void:
	_start()
	steam.silent = true
	Net.steam.join(12)
	Net.leave()
	equal("vazgeçilir", [Net.state, endings], [Net.State.OFFLINE, [&"net_left"]])
	Net.steam.host()
	steam.silent = false
	await _answers()
	equal("geç gelen lobiden çıkılır", steam.left, [12])
	check("yeni oda yerinde", Net.is_online() and Net.steam.can_invite())

## Host'un oyunu donmuşken Steam bağlantıdan 10 saniyede vazgeçer, eklenti ise hep "bağlanıyor" der.
func test_frozen_host_is_knocked_again() -> void:
	_start()
	steam.silent = true
	Net.steam.join(12)
	Net._unanswered = NetConfig.STEAM_JOIN_RETRY + 1.0
	await _tick()
	equal("lobinin cevabı beklenirken yeniden denenmez", steam.entered, [12])
	equal("motor kendiliğinden vazgeçmez", (multiplayer as SceneMultiplayer).auth_timeout, NetConfig.FROZEN_LIMIT)
	steam.silent = false
	await _answers()
	var first := multiplayer.multiplayer_peer
	check("bağlanıyor", first is FakeSteamPeer)
	await _tick()
	check("hemen yenilenmez", multiplayer.multiplayer_peer == first)
	Net._unanswered = NetConfig.STEAM_JOIN_RETRY + 1.0
	await _tick()
	var second := multiplayer.multiplayer_peer
	check("bağlantı yenilenir", second is FakeSteamPeer and second != first)
	equal("lobiden çıkmadan", [steam.entered, steam.left], [[12], []])
	Net._waited = NetConfig.JOIN_TIMEOUT + 1.0
	await _tick()
	equal("hâlâ bekleniyor", [Net.state, endings], [Net.State.CONNECTING, []])
	steam.owners[12] = FakeSteam.MY_ID
	Net._unanswered = NetConfig.STEAM_JOIN_RETRY + 1.0
	await _tick()
	equal("odayı kuran gittiyse vazgeçilir", [Net.state, endings, steam.left], [Net.State.OFFLINE, [&"net_connect_failed"], [12]])

func _tick() -> void:
	for i in 2:
		await get_tree().physics_frame

func test_accepted_invite() -> void:
	_start()
	Net.steam.host()
	await _answers()
	steam.join_requested.emit(steam._own_lobby, 3)
	check("kendi odasına daveti yok sayar", Net.is_online() and endings.is_empty())
	steam.join_requested.emit(12, 3)
	equal("önceki odadan çıkar, yenisine bağlanır", [endings, Net.state], [[&"net_left"], Net.State.CONNECTING])
	equal("eski lobi bırakılır", steam.left, [steam._own_lobby])
	await _answers()
	equal("yeni lobide", Net.steam._lobby, 12)

## Bakışların arası beklenmesin.
func _look() -> void:
	Net.steam._wait = 0.0
	await _answers()

func test_friends_rooms() -> void:
	const OUR_APP := NetConfig.STEAM_TRIAL_APP_ID
	steam.friends = {
		21: ["Bora", OUR_APP, 500], 22: ["Cem", OUR_APP, 500], 23: ["Derya", OUR_APP, 600],
		24: ["Ece", 730, 700], 25: ["Ferit", OUR_APP, 0], 26: ["Gül", 0, 0]}
	steam.lobby_data = {500: {"game": "CASTLECRIME"}, 600: {"game": "başka"}, 700: {"game": "CASTLECRIME"}}
	var changes := [0]
	var count := func() -> void: changes[0] += 1
	Net.steam.rooms_changed.connect(count)
	_start()
	await _look()
	await _look()
	equal("yalnızca bizim oyunun odası, bir kez", Net.steam.rooms, {500: "Bora"} as Dictionary[int, String])
	await _look()
	equal("değişmeyince haber verilmez", changes[0], 1)
	steam.friends.erase(21)
	await _look()
	equal("ilk arkadaş çıkınca ötekinin adıyla", Net.steam.rooms, {500: "Cem"} as Dictionary[int, String])
	Net.steam.join(500)
	await _look()
	check("biz bir odaya girerken liste boş", Net.steam.rooms.is_empty())
	Net.steam.rooms_changed.disconnect(count)

func test_our_room_is_marked() -> void:
	_start()
	Net.steam.host()
	await _answers()
	equal("arkadaşların listesine girer", steam.lobby_data, {steam._own_lobby: {"game": "CASTLECRIME"}} as Dictionary[int, Dictionary])
	steam.overlay = false
	check("Steam penceresi açılamıyorsa davet önerilmez", not Net.steam.can_invite())

func test_steam_opened_after_the_game() -> void:
	steam.init_status = 2
	_start()
	check("kapalı olduğu bilinir", Net.steam.is_closed() and not Net.steam.is_ready())
	steam.init_status = 0
	await _look()
	check("açılınca bağlanır", Net.steam.is_ready() and not Net.steam.is_closed())
	equal("oda kurulur", Net.steam.host(), OK)

## Steam eklentisi bu ayar yokken 4 kanal açar ve fazlasını 0. kanala atar: kaybolabilen paketler güvenilirlerin sırasına girer.
func test_every_channel_exists_on_steam() -> void:
	var highest := 0
	for path in ProjectFiles.find(["gd"]):
		var calls: Dictionary = (load(path) as Script).get_rpc_config()
		for method: StringName in calls:
			highest = maxi(highest, calls[method].get("channel", 0))  # 0 yazılmaz
	check("kanallar bulundu", highest > NetConfig.CHANNEL_ITEM)
	var opened: int = ProjectSettings.get_setting("steam/multiplayer_peer/max_channels", 4)
	check("%d. kanal Steam'de açılmıyor, project.godot [steam] %d diyor" % [highest, opened], highest < opened)

## Menüden Steam'siz açılan oyun ağa hiç çıkmaz: güvenlik duvarı sormaz, dışarıdan kimse giremez.
func test_playing_alone() -> void:
	var game: Node = Net.get_script().new()
	var alone: NetTransport = game.transport
	game.free()
	check("başka yol seçilmedikçe tek başına oynanır", alone is SoloTransport)
	equal("oyun açılır", Net.host("Ada", alone), OK)
	check("ağ kapısı açılmaz", multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	check("kararları o verir", Net.is_online() and Net.is_host() and Net.my_id() == Net.HOST_ID and Net.players.size() == 1)
	Net.set_ready(true)
	check("hazır olur", Net.everyone_ready())
	Net.leave()
	equal("biter", endings, [Net.REASON_LEFT])
	equal("adresle katılınmaz", Net.join("127.0.0.1", "Ada", alone), ERR_CANT_CONNECT)

func test_app_number() -> void:
	equal("Steam'den açılan, Steam'in dediği numarayı kullanır", SteamLink.app_id("2345670"), 2345670)
	for unknown: String in ["", "0"]:
		equal("kayıtlı değilken deneme numarası: '%s'" % unknown, SteamLink.app_id(unknown), NetConfig.STEAM_TRIAL_APP_ID)
	ProjectSettings.set_setting("application/config/steam_app_id", 2345600)
	equal("elle açılan, paketin numarasını kullanır", SteamLink.app_id(""), 2345600)
	equal("Steam'inki önce gelir", SteamLink.app_id("2345670"), 2345670)
	ProjectSettings.set_setting("application/config/steam_app_id", null)
