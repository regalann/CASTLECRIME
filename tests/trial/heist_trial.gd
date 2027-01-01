extends Node
## Beş oyunculu soygun denemesi; tests/trial.sh çalıştırır, seçenek verilmezse hiçbir şey yapmaz.
## Bu süreç odayı kurar, arkadaşlarını ayrı süreçlerde açar; hepsi oynar, sonunda gördükleri karşılaştırılır.

const HOST_NAME := "Ada"
const FRIENDS: Array[String] = ["Bora", "Cem", "Deniz", "Ece"]
const OPEN_LIMIT := 60.0      # sn, oyunların açılıp şatoyu kurması; --slow ile bir de donmaları beklenir
const FREEZES := 3            # odayı kuran donar, girenler art arda iki kez donabilir
const REST := 4.0             # sn, atılan eşyalar yere otursun
const FILM_LIMIT := 15.0      # sn, soygunun sonundaki sahne
const TRIES := 20             # paketler yoldayken fark görülebilir; bu kadar sorulduktan sonra da sürüyorsa hatadır
const SAME_PLACE := 0.5       # m
const OUT_OF_REACH := 2.0     # m, yürünebilen yerden bu kadar uzaktaki şeye ulaşılamaz
const LEFTOVERS := 20         # düğüm; o an çalan sesler yüzünden sayı biraz oynar
const STUCK := 1.0            # m, bütün gece bundan az yürüyen yerine çakılmıştır
const MOVES_IN := 5.0         # sn, serbest kalan bu kadar sürede yola çıkmış olmalıdır
const HIDEOUT_TIME := 25.0    # sn, üste gezip alışveriş ettikleri ve kâğıt oynadıkları süre
const SAVINGS := 3000         # üssün kasasında, her şeyden biraz alınsın diye
const NAMES: Dictionary[StringName, String] = {
	&"item_picked_up": "eşya alma", &"item_secured": "arabaya koyma", &"hide_entered": "saklanma",
	&"hide_held": "kapağı tutma ve bırakma", &"height_flow_started": "boy verme",
	&"player_caught": "yakalanma", &"player_freed": "kurtarma",
	&"player_grabbed": "taklit sandığa kapılma", &"player_stunned": "sersemleme", &"player_shoved": "itilme",
	&"owner_dazed": "sahibin sersemlemesi", &"obstacle_state_changed": "engel hareketi",
}

var _options: Dictionary[String, String] = {}
var _player: HeistPlayer
var _link: NetTestLink
var _network: BadNetwork
var _errors := ErrorCatcher.new()
var _friends: Dictionary[int, String] = {}   # kimlik -> ad
var _newcomers: Array[int] = []              # bu gece sonradan girenler; önceki olayları görmediler
var _pids: Dictionary[String, int] = {}      # ad -> süreç
var _join_port := 0
var _drawn: Array[int] = []                  # yalnızca --slow ile: bu makinenin daha önce çizdiği yerler
var _drawing := false                        # şimdi yenisini çiziyor
var _save := ""
var _problems: Array[String] = []
var _traffic: Array[Vector2] = []            # host'un bu gece her saniye yolladığı ve aldığı, Mbit
var _node_counts: Dictionary[Vector2i, int] = {}   # (gün, oyuncu) -> o şatoya ilk gelişinde lobideki düğüm sayısı

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		_options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if not (_options.has("--join") or _options.has("--day")):
		return
	OS.add_logger(_errors)
	_link = NetTestLink.open(get_tree(), self)
	await get_tree().process_frame
	_player = HeistPlayer.open(get_tree())
	if _options.has("--slow"):
		EventBus.castle_ready.connect(_draw_new_place)
	if _options.has("--join"):
		_be_a_friend()
	else:
		_hold_trial()

func _exit_tree() -> void:
	if _link:
		OS.remove_logger(_errors)

func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

# --- Arkadaş: host'un sorularını cevaplar ---

func _be_a_friend() -> void:
	EventBus.session_ended.connect(func(_reason: StringName) -> void: get_tree().quit())
	Net.transport = EnetTransport.new(_options["--join"].to_int())
	Net.identity = "%s-%s" % [_options["--name"], _options["--join"]]
	Net.join(_options.get("--address", "127.0.0.1"), _options["--name"])

## Oyunu ilk kez açan yavaş bilgisayar, üssü ya da yeni bir şatoyu perdenin arkasında ilk kez çizerken donar.
func _draw_new_place(day: int) -> void:
	if day in _drawn:
		return
	_drawn.append(day)
	_drawing = true
	await get_tree().process_frame
	OS.delay_msec(roundi(_options["--slow"].to_float() * 1000.0))
	_drawing = false

func _open_limit() -> float:
	return OPEN_LIMIT + FREEZES * _options.get("--slow", "0").to_float()

func is_in_hideout() -> bool:
	return not _drawing and _player.is_in_castle() and _player.phase == EventBus.Phase.LOBBY

func is_at_results() -> bool:
	return _player.phase in [EventBus.Phase.RESULTS, EventBus.Phase.GAME_OVER, EventBus.Phase.VICTORY]

func is_heist_open() -> bool:
	return _player.is_heist_open()

func is_resting() -> bool:
	return not _player.playing

func forget_events() -> void:
	_player.forget_events()

## Beklemeden döner; bitip bitmediği is_resting ile sorulur.
func play(seconds: float, giant: int, tall: int, mischief: float, talks: bool, robs := false) -> void:
	_player.play(seconds, giant, tall, mischief, talks, robs)

func call_out() -> void:
	await _player.call_out()

func heard() -> Array:
	return _player.heard()

func report() -> Dictionary:
	return _player.report()

func leftovers() -> Array[String]:
	return _player.leftovers()

func stuck_bodies() -> Array[String]:
	return _player.stuck_bodies()

## Hatıra duvarı her geçilen şatoyla dolar, sayılmaz. Cepteki eşyaların resimleri de bir kez çizilip saklanır.
func node_count() -> int:
	var count := get_tree().get_node_count() + int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for kind: String in ["Trophies", "ItemIcon"]:
		for node in get_tree().root.find_children("*", kind, true, false):
			count -= 1 + node.find_children("*", "", true, false).size()
	return count

func summary() -> Dictionary:
	var out := _player.summary()
	out["errors"] = _errors.take()
	return out

# --- Host ---

func _hold_trial() -> void:
	var nights: int = _options.get("--nights", "1").to_int()
	var ready := await _open_room(_options["--day"].to_int())
	for night in nights:
		var wins := night % 2 == 0 or _options.has("--wins")
		if not ready or not await _play(_options.get("--time", "60").to_float(), wins, night):
			break
		await _compare()
		_check_rules(report())
		if _options.has("--talk"):
			await _roll_call()
		_tell(await _summaries())
		if night < nights - 1:
			ready = await _go_to_next_night(wins)
	await _close_room()
	for problem in _problems:
		print("HATA: ", problem)
	get_tree().quit(1 if _problems else 0)

func _open_room(day: int) -> bool:
	_player.day = day
	var port := NetTestLink.free_port()
	_save = "user://heist_trial_%d.json" % port
	SaveStore.new(_save).write({ "day": day, "run_total": 0, "best_day": day, "hideout": _savings(day) })
	_player.main.save_path = _save
	var crew := FRIENDS.slice(0, _options.get("--players", "5").to_int() - 1)
	Net.transport = EnetTransport.new(port) if crew else SoloTransport.new()  # yalnızsa menünün "Tek başına"sı
	if Net.host(HOST_NAME) != OK:
		return _fail("oda açılamadı")
	_join_port = port
	if _options.has("--bad-net") or _options.has("--outage"):
		_network = BadNetwork.new()
		_network.own_thread = true  # --slow bu oyunu dondurur, interneti değil
		if not _options.has("--bad-net"):
			_network.delay_ms = 5.0
			_network.jitter_ms = 5.0
			_network.loss = 0.0
		elif _options["--bad-net"]:
			_network.delay_ms = _options["--bad-net"].to_float()
		add_child(_network)
		_join_port = NetTestLink.free_port()
		_network.start(_join_port, port)
	for friend: String in crew:
		_start_game(friend)
	if not await _until(func() -> bool: return Net.players.size() == crew.size() + 1, _open_limit()):
		return _fail("odaya %d kişiden yalnızca %d kişi girebildi" % [crew.size() + 1, Net.players.size()])
	for id: int in Net.players:
		if id != Net.my_id():
			_friends[id] = Net.players[id].name
	return await _everyone(&"is_in_hideout", _open_limit()) or _fail("üs herkeste kurulmadı")

## O güne kadar gelmiş bir ekibin üssü: kasada para, geçtiği şatolardan getirdiği ve kapıların istediği her şey.
static func _savings(day: int) -> Dictionary:
	var chains := {}
	for door in HideoutCatalog.ENTRY:
		for tag: StringName in HideoutCatalog.ENTRY[door]:
			if door <= day and HideoutCatalog.UPGRADES.has(tag):
				chains[tag] = 1
	return { "money": SAVINGS, "upgrades": chains,
			"treasures": HideoutCatalog.TREASURES.keys().filter(func(tag: StringName) -> bool: return HideoutCatalog.TREASURES[tag] < day) }

func _start_game(friend: String) -> void:
	var command: Array[String] = [OS.get_executable_path(), "--headless", "--max-fps", "60", "--path",
			ProjectSettings.globalize_path("res://"), scene_file_path, "--",
			"--join=%d" % _join_port, "--name=" + friend]
	if _options.has("--slow"):
		command.append("--slow=" + _options["--slow"])
	if _options.has("--homes"):
		command.append("--address=" + OS.get_environment("HOST_ADDRESS"))
		command = (["ip", "netns", "exec", "ev%d" % (FRIENDS.find(friend) + 2)] as Array[String]) + command
	_pids[friend] = OS.create_process(command[0], command.slice(1))

## Son arkadaşın oyunu birden kapanır, yeniden açıp döner. Odada yer varsa arkasından hiç gelmemiş biri de girer.
func _crash_and_return(seconds: float, mischief: float) -> void:
	var id: int = _friends.keys().back()
	var friend := _friends[id]
	_friends.erase(id)
	OS.kill(_pids[friend])
	await _wait(1.0)
	await _let_in(friend, seconds, mischief)
	if _pids.size() < FRIENDS.size():
		await _let_in(FRIENDS[_pids.size()], seconds, mischief)

## Bir oyun daha açılır. Odaya girince numarasını döndürür, giremezse 0.
func _join_late(friend: String) -> int:
	var before := Net.players.keys()
	_start_game(friend)
	var arrived := func() -> Array: return Net.players.keys().filter(func(id: int) -> bool: return id not in before)
	if not await _until(func() -> bool: return not arrived.call().is_empty(), _open_limit()):
		_fail("%s sonradan odaya giremedi" % friend)
		return 0
	var id: int = arrived.call()[0]
	_friends[id] = friend
	_newcomers.append(id)
	return id

## Soygun sürerken odaya girer, herkesle aynı şeyi görüyorsa oynamaya başlar.
func _let_in(friend: String, seconds: float, mischief: float) -> void:
	var id := await _join_late(friend)
	if id == 0:
		return
	if not await _everyone(&"is_heist_open", _open_limit()):
		if is_heist_open():  # yoksa o dönene kadar kalanların hepsi yakalanmış, gece bitmiştir
			_fail("%s girdi ama soygunu açılmadı" % friend)
		return
	await _compare_with(id, "girdiğinde ")
	_link.ask(id, &"play", [seconds, 0, 0, mischief, _options.has("--talk")])

## Kazanılan gece hedef tutar ve gün biter, sıradaki şato açılır; kaybedilende süre dolar, aynı şato kalır. İkisinde
## de üsse dönülür. Herkes oraya geceden bir şey taşımadan varmalıdır.
func _go_to_next_night(won: bool) -> bool:
	var director := _director()
	if director.state.phase == EventBus.Phase.HEIST:
		if won:
			for item in _player._hub().items.all():  # sonraki şatoların kapısı bunları ister
				if item.is_treasure():
					EventBus.hideout_treasure_secured.emit(item.tag)
			director.state.total = director.state.quota()
			EventBus.phase_advance_requested.emit()
		else:
			director.state.total = 0
			director.state.time_left = 0.01
	if not await _everyone(&"is_at_results", 15.0):
		return _fail("sonuç ekranı herkeste açılmadı")
	if _options.has("--rejoin") and _pids.size() < FRIENDS.size():
		await _join_late(FRIENDS[_pids.size()])  # tam gece biterken giren de üsse varmalı
		if _options.has("--slow"):
			await _wait(3.0)  # önce biten şatoyu, hemen ardından üssü çizsin: art arda iki kez donar
	else:
		# Kazanılan gecenin son sahnesi sonuna kadar izlenir, kaybedileninki yarıda kalır.
		await _until(func() -> bool: return not won or _player.main.ui.results.visible, FILM_LIMIT)
		await _wait(1.0)
	EventBus.phase_advance_requested.emit()
	if _options.has("--outage"):
		await _wait(0.05 if _player.day % 2 else 0.4)  # haber yoldayken ya da üs kurulurken
		await _cut_network()
	if not await _everyone(&"is_in_hideout", _open_limit()):
		return _fail("gece bitince herkes üsse dönemedi")
	await _forget_everywhere()
	await _compare()
	await _check_fresh_start(report())
	return true

func _cut_network() -> void:
	var usual := _network.loss
	_network.loss = 1.0
	await _wait(_options["--outage"].to_float())
	_network.loss = usual

func _forget_everywhere() -> void:
	for id in _friends:
		await _link.ask(id, &"forget_events")
	forget_events()
	_newcomers.clear()

func _check_fresh_start(start: Dictionary) -> void:
	for id: int in start["oyuncu"]:
		var player: Dictionary = start["oyuncu"][id]
		if player["saklı"] or player["tutsak"] or absf(player["boy"] - Tuning.HEIGHT_BASE) > 0.001:
			_fail("%s yeni geceye temiz başlamadı: %s" % [Net.players[id].name, player])
		var nodes: int = node_count() if id == Net.my_id() else await _link.ask(id, &"node_count")
		var first: int = _node_counts.get_or_add(Vector2i(start["gün"], id), nodes)
		if nodes - first > LEFTOVERS:
			_fail("%s: aynı şatoya dönünce sahnede %d düğüm fazla" % [Net.players[id].name, nodes - first])
		var left: Array = leftovers() if id == Net.my_id() else await _link.ask(id, &"leftovers")
		for what: String in left:
			_fail("önceki geceden kalmış, %s böyle görüyor: %s" % [Net.players[id].name, what])
	if start["eşya"] or start["kapı ve kol"]:
		_fail("yeni gece temiz başlamadı: %s %s" % [start["eşya"], start["kapı ve kol"]])

## Üste boy verenler, masada oturanlar da soyguna herkes gibi başlar.
func _check_arrival() -> void:
	for id: int in [Net.my_id()] + _friends.keys():
		if absf(Net.height_of(id) - Tuning.HEIGHT_BASE) > 0.001:
			_fail("%s soyguna %.2f m boyla başladı" % [Net.players[id].name, Net.height_of(id)])
		var stuck: Array = stuck_bodies() if id == Net.my_id() else await _link.ask(id, &"stuck_bodies")
		for what: String in stuck:
			_fail("soygun başlarken %s böyle görüyor: %s" % [Net.players[id].name, what])

func _fail(what: String) -> bool:
	_problems.append("%d. gün: %s" % [_player.day, what])
	return false

## Sorunun cevabı her makinede doğru olana kadar bekler.
func _everyone(question: StringName, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		var yes: bool = call(question)
		for id in _friends:
			yes = yes and await _link.ask(id, question) == true
		if yes:
			return true
		await _wait(0.2)
	return false

## Üste gezer, haritaya, tezgâha, rafa dokunur, kâğıt oynarlar; sonra gecenin şatosu seçilir.
func _tour_hideout(day: int) -> void:
	for id in _friends:
		_link.ask(id, &"play", [HIDEOUT_TIME, 0, 0, 0.3, _options.has("--talk")])
	play(HIDEOUT_TIME, 0, 0, 0.3, _options.has("--talk"))
	if not await _everyone(&"is_resting", HIDEOUT_TIME + 60.0):
		_fail("üste oyuncular durmadı")
	EventBus.hideout_castle_requested.emit(day)
	await _wait(REST)
	await _compare()
	_check_rules(report())
	var state := _player._hub().stations.state
	print("ÜS: %s. Kasada %d, geliştirmeler %s, aletler %s, gecenin şatosu %d." % [_list_used(await _summaries()),
			state.money, state.upgrades, state.tools, state.castle])

## Özel eşyalar önceki gecelerden geldi; sıradaki şatonun kapısı başka bir şey istiyorsa tezgâhtan alınır.
func _unlock_castle() -> void:
	var state := _director().state
	var missing := state.needs()
	if missing:
		for tag: StringName in missing:
			EventBus.hideout_upgrade_requested.emit(tag)
		EventBus.hideout_castle_requested.emit(state.best_day)

func _director() -> GameDirector:
	return _player.main.world.get_node(^"Director")

func _play(seconds: float, wins: bool, night: int) -> bool:
	if _options.has("--hideout"):
		await _tour_hideout(_player.day)
	_unlock_castle()
	await _forget_everywhere()
	EventBus.phase_advance_requested.emit()
	if _options.has("--rejoin") and night > 0 and _pids.size() < FRIENDS.size():
		await _join_late(FRIENDS[_pids.size()])  # yolda ya da varış sahnesi sürerken giren
	if _options.has("--outage") and night > 0:
		await _wait(0.05 if night % 2 else 0.4)  # haber yoldayken ya da şato kurulurken
		await _cut_network()
	if not await _everyone(&"is_heist_open", _open_limit()):
		return _fail("soygun herkeste başlamadı")
	await _check_arrival()
	await _forget_everywhere()  # şatoyu geç kuran, canlıların son hâlini bir kez daha duyar
	var robs := _options.has("--safe")
	var giant := Net.my_id() if robs or _options.has("--giant") else 0
	var tall: int = _friends.keys()[0] if _friends else 0
	var mischief := 0.8 if _options.has("--pranks") else 0.15
	for id in _friends:
		_link.ask(id, &"play", [seconds, giant, tall, mischief, _options.has("--talk"), robs])
	play(seconds, giant, tall, mischief, _options.has("--talk"), robs)
	_watch_traffic()
	if _options.has("--dawn"):
		var state := _director().state
		state.time_left = seconds * 0.6
		if wins:
			state.total = state.quota()
	if _options.has("--outage"):
		await _wait(seconds / 3.0)
		await _cut_network()
	if _options.has("--rejoin"):
		await _wait(seconds / 3.0)
		await _crash_and_return(seconds / 3.0, mischief)
	if not await _everyone(&"is_resting", seconds + 60.0):
		_fail("oyuncular durmadı")
	await _wait(REST)
	for id: int in _friends.keys():
		if not Net.players.has(id):
			_fail("%s oyundan düştü" % _friends[id])
			_friends.erase(id)
	return true

## Herkes mikrofonunu kapatıp açar ve birden bağırır; sesi en çok VoiceRules.MAX_RANGE uzağa gider, o kadar yakındaki
## herkes bağıranı duymalıdır.
func _roll_call() -> void:
	for id in _friends:
		_link.ask(id, &"call_out")
	await call_out()
	for id: int in [Net.my_id()] + _friends.keys():
		var known: Array = heard() if id == Net.my_id() else await _link.ask(id, &"heard")
		for other: int in Net.players:
			if other == id or other in known:
				continue
			var problem := "%s, mikrofonunu kapatıp açan %s adlı arkadaşını duymuyor, araları %.0f m" % [Net.players[id].name, Net.players[other].name, _apart(id, other)]
			if _apart(id, other) < VoiceRules.MAX_RANGE:
				_fail(problem)
			else:
				print("  Ses yetişmedi: ", problem)

func _apart(one: int, other: int) -> float:
	var bodies: Dictionary = _player.main.world.players.bodies
	return bodies[one].global_position.distance_to(bodies[other].global_position)

func _watch_traffic() -> void:
	_traffic.clear()
	_pop_traffic()
	while not is_resting():
		await _wait(1.0)
		_traffic.append(_pop_traffic())

## Son sorulduğundan beri yolladığı ve aldığı, Mbit; her paketin 28 baytlık UDP ve IP başlığıyla. Yalnızken sıfır.
func _pop_traffic() -> Vector2:
	var peer := multiplayer.multiplayer_peer as EnetPeer
	if peer == null:
		return Vector2.ZERO
	var socket := peer._socket
	return Vector2(
			socket.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) + 28 * socket.pop_statistic(ENetConnection.HOST_TOTAL_SENT_PACKETS),
			socket.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA) + 28 * socket.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_PACKETS)) * 8.0 / 1e6

## Yürüyen canlı iki makinede ancak durunca aynı yerde görünür. Sonra sürdürülür: gece biterken tuttuğunu bıraksın.
func _compare() -> void:
	var creatures: Creatures = _player.main.world.get_node(^"Creatures")
	var awake := creatures.active
	creatures.active = false
	for id in _friends:
		await _compare_with(id)
	creatures.active = awake

func _compare_with(id: int, when := "") -> void:
	var found: Array[String] = []
	for i in TRIES * 3 if when else TRIES:  # soygun sürerken ötekiler koşar ve konuşur, denk gelmesi uzun sürer
		var here := report()
		var there: Variant = await _link.ask(id, &"report")
		if id in _newcomers:
			here.erase("olay sayısı")
			if there is Dictionary:
				there.erase("olay sayısı")
		if there is Dictionary:
			# Uzakta konuşanın sesi ona yollanmaz, host ise herkesi duyar.
			for seen: Dictionary in [here, there]:
				seen["konuşan"] = seen.get("konuşan", []).filter(func(talker: int) -> bool: return _apart(id, talker) < VoiceRules.MIN_RANGE)
		found = _differences(here, there)
		if found.is_empty():
			break
		await _wait(0.25)
	for difference in found:
		_fail("%s %sfarklı görüyor, %s" % [_friends[id], when, difference])

## Host'ta da olmaması gerekenler: kaybolan boy, duvarın içinde kalan oyuncu, kimsenin gidemeyeceği yere düşen eşya.
func _check_rules(here: Dictionary) -> void:
	var total := 0.0
	for id: int in here["oyuncu"]:
		var body: PlayerBody = _player.main.world.players.bodies[id]
		total += here["oyuncu"][id]["boy"]
		if not here["oyuncu"][id]["saklı"] and not here["oyuncu"][id]["oturuyor"] and _is_inside_wall(body):
			_fail("%s duvarın içinde kaldı: %s" % [Net.players[id].name, body.global_position])
		if _way_out(body.global_position) > OUT_OF_REACH:
			_fail("%s şatonun dışına çıktı: %s" % [Net.players[id].name, body.global_position])
	if absf(total - Net.players.size() * Tuning.HEIGHT_BASE) > 0.01:
		_fail("toplam boy değişti: %.3f" % total)
	if here["soygun sürüyor"] and here["film"]:
		_fail("soygun sürerken film ekranı kapatıyor")
	for id: int in here["eşya"]:
		if here["eşya"][id].has("yer") and _way_out(here["eşya"][id]["yer"]) > OUT_OF_REACH:
			_fail("%d numaralı eşya gidilemeyen yere düştü: %s" % [id, here["eşya"][id]["yer"]])

## Gövdenin ortası boş olmalı; çevresi duvara değebilir.
func _is_inside_wall(body: PlayerBody) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var core := CylinderShape3D.new()
	core.radius = InteractRules.radius_of(body) * 0.5
	core.height = body.body_height * 0.5
	query.shape = core
	query.transform.origin = body.global_position + Vector3.UP * body.body_height * 0.5
	query.collision_mask = BodyTuning.LAYER_WORLD | BodyTuning.LAYER_DOOR
	return not body.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

## Yürünebilen en yakın noktaya yatay uzaklık (m); şatonun altına düşen için sonsuz.
func _way_out(at: Vector3) -> float:
	var map := _player.main.world.get_world_3d().navigation_map
	var nearest := NavigationServer3D.map_get_closest_point(map, at)
	return INF if at.y < nearest.y - OUT_OF_REACH else InteractRules.flat_distance(at, nearest)

func _differences(here: Variant, there: Variant, what := "") -> Array[String]:
	var out: Array[String] = []
	if here is Dictionary and there is Dictionary:
		var keys: Array = here.keys()
		keys.append_array(there.keys().filter(func(key: Variant) -> bool: return not here.has(key)))
		for key: Variant in keys:
			out.append_array(_differences(here.get(key), there.get(key), ("%s %s" % [what, key]).strip_edges()))
	elif here is Vector3 and there is Vector3:
		if here.distance_to(there) > SAME_PLACE:
			out.append("%s: host'ta %s, onda %s" % [what, here.snappedf(0.01), there.snappedf(0.01)])
	elif here is float and there is float:
		if absf(here - there) > 0.01:
			out.append("%s: host'ta %.2f, onda %.2f" % [what, here, there])
	elif typeof(here) != typeof(there) or here != there:
		out.append("%s: host'ta %s, onda %s" % [what, here, there])
	return out

func _summaries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in [Net.my_id()] + _friends.keys():
		var one: Variant = summary() if id == Net.my_id() else await _link.ask(id, &"summary")
		if one is not Dictionary:
			continue
		out.append(one)
		if one.walked < STUCK and one.idle > MOVES_IN:
			_fail("%s yürüyebildiği %.0f saniyede yerinden kıpırdamadı" % [Net.players[id].name, one.idle])
		for error: String in one.errors:
			_fail("motor hatası: " + error)
	return out

func _close_room() -> void:
	Net.leave()
	await _until(func() -> bool: return not _pids.values().any(OS.is_process_running), 5.0)
	for pid: int in _pids.values():
		if OS.is_process_running(pid):
			OS.kill(pid)
	DirAccess.remove_absolute(_save)

static func _list_used(summaries: Array[Dictionary]) -> String:
	var used := {}
	for one in summaries:
		for thing: StringName in one.used:
			used[thing] = used.get(thing, 0) + one.used[thing]
	return ", ".join(used.keys().map(func(thing: StringName) -> String: return "%s %d" % [thing, used[thing]]))

func _tell(summaries: Array[Dictionary]) -> void:
	var day := _player.day
	var frames := [0.0, 0.0]
	for one in summaries:
		for i in 2:
			frames[i] = maxf(frames[i], one.frames[i])
	var events: Array[String] = []
	for event in NAMES:
		if _player.seen(event):
			events.append("%s %d" % [NAMES[event], _player.seen(event)])
	print("DENEME %d. gün (%s): %s. En uzun kare %.0f ms, %%99'u %.0f ms'nin altında." % [day,
			Castles.for_day(day).id, ", ".join(events), frames[0], frames[1]])
	print("  Gece: ", report()["gece"])
	print("  Kullanılanlar: ", _list_used(summaries))
	var most := _traffic.reduce(func(a: Vector2, b: Vector2) -> Vector2: return a.max(b), Vector2.ZERO) as Vector2
	var mean := (_traffic.reduce(func(a: Vector2, b: Vector2) -> Vector2: return a + b, Vector2.ZERO) as Vector2) / maxi(_traffic.size(), 1)
	print("  Odayı kuranın interneti: %.2f Mbit/sn yükler, %.2f indirir; en yoğun saniyede %.2f ve %.2f." % [mean.x, mean.y, most.x, most.y])
