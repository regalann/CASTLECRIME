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
