extends TestCase
## Üs: kasa, geliştirmeler, geceye alınan aletler, kaydı ve host'un duyurusu.

const Phase := EventBus.Phase

## Süreç numarası adda durur: yan yana çalışan iki test takımı aynı kaydı kullanmasın.
var save_path := "user://test_hideout_save_%d.json" % OS.get_process_id()

var states: Array[Dictionary] = []


func before_each() -> void:
	_clean()
	EventBus.hideout_changed.connect(func(state: Dictionary) -> void: states.append(state))


func after_each() -> void:
	_clean()


func test_upgrades() -> void:
	var h := Hideout.new()
	check("parasız alınmaz", not h.buy_upgrade(&"felt_soles") and h.upgrades.is_empty())
	for id in HideoutCatalog.UPGRADES:
		var paid := 0
		for price: int in HideoutCatalog.UPGRADES[id]:
			check("%s: her basamak öncekinden pahalı" % id, price > paid)
			paid = price
			h.money = price - 1
			check("%s: 1 eksikle alınmaz" % id, not h.buy_upgrade(id) and h.money == price - 1)
			h.money = price
			check("%s: tam parayla alınır" % id, h.buy_upgrade(id) and h.money == 0)
		h.money = 99999
		check("%s: son basamaktan sonra alınmaz" % id, not h.buy_upgrade(id) and h.money == 99999)
		equal("%s basamağı" % id, h.level(id), HideoutCatalog.max_level(id))
	check("olmayan geliştirme alınmaz", not h.buy_upgrade(&"ladder"))
	equal("her raf basamağının yeri var", HideoutCatalog.TOOL_SLOTS.size(), HideoutCatalog.max_level(&"tool_rack") + 1)
	equal("her taban basamağının etkisi var", HideoutCatalog.SOLES_STEP_NOISE.size(), HideoutCatalog.max_level(&"felt_soles") + 1)
	equal("her kayış basamağının etkisi var", HideoutCatalog.STRAP_SLOWDOWN.size(), HideoutCatalog.max_level(&"carry_strap") + 1)


func test_tools() -> void:
	var h := Hideout.new()
	h.money = 1000
	check("satılmayan alınmaz", not h.take_tool(&"key"))
	var price: int = HideoutCatalog.TOOLS[&"milk"]
	check("aynısından iki tane alınır", h.take_tool(&"milk") and h.take_tool(&"milk"))
	check("rafta yer kalmayınca alınmaz", not h.take_tool(&"corn") and h.money == 1000 - 2 * price)
	check("geri konunca para geri gelir", h.return_tool(&"milk") and h.money == 1000 - price and h.tools == [&"milk"])
	check("alınmamış alet geri konmaz", not h.return_tool(&"corn") and h.money == 1000 - price)
	h.buy_upgrade(&"tool_rack")
	check("raf büyüyünce yer açılır", h.take_tool(&"corn") and h.take_tool(&"fish") and not h.take_tool(&"corn"))
	check("kullanılan biter, parası gelmez", h.spend_tool(&"corn") and h.tools == [&"milk", &"fish"])
	h.money = 100
	h.win_night(250)
	check("kazanınca fazlası kasaya, kalan aletler durur", h.money == 350 and h.tools.size() == 2)
	h.lose_night()
	equal("kaybedince kefalet gider", h.money, 350 - int(350 * HideoutCatalog.BAIL_SHARE))
	check("kaybedince aletler gider, geliştirme kalır", h.tools.is_empty() and h.level(&"tool_rack") == 1)
	h.money = 0
	h.lose_night()
	equal("boş kasa eksiye düşmez", h.money, 0)


func test_night_pays_the_hideout() -> void:
	var s := RunState.new()
	s.set_player_count(2)
	s.advance()
	s.secure_item(1, s.quota() + 130)
	s.advance()
	equal("yalnızca hedefi aşan girer", s.hideout.money, 130)
	s.advance()
	s.advance()
	s.secure_item(1, 500)
	s.tick(Tuning.HEIST_TIME)
	equal("tutmayan hedefin ganimeti girmez", s.hideout.money, 130 - int(130 * HideoutCatalog.BAIL_SHARE))


func _win(s: RunState) -> void:
	s.secure_item(1, s.quota())
	s.advance()
	s.advance()


func test_every_door_can_be_opened() -> void:
	var asked: Array[StringName] = []
	for day in HideoutCatalog.ENTRY:
		for tag: StringName in HideoutCatalog.ENTRY[day]:
			if HideoutCatalog.UPGRADES.has(tag):
				continue
			asked.append(tag)
			check("%s, istendiği şatodan önce bulunur" % tag, HideoutCatalog.TREASURES[tag] < day)
	asked.sort()
	var treasures := HideoutCatalog.TREASURES.keys()
	treasures.sort()
	equal("her özel eşyanın bir kapısı var", asked, treasures)


func test_treasure_opens_the_next_castle() -> void:
	var s := RunState.from_save({ "day": 2, "run_total": 0, "best_day": 2 }, true)
	s.advance()
	check("başka şatonun eşyası burada bulunmaz", not s.find_treasure(&"pirate_map"))
	check("bir kez bulunur", s.find_treasure(&"invitation") and not s.find_treasure(&"invitation"))
	s.tick(Tuning.HEIST_TIME)
	equal("hedef tutmazsa eşya da gider", s.hideout.treasures, [] as Array[StringName])
	s.advance()
	s.advance()
	_win(s)
	equal("eşyasız da sıradaki şatoya geçilir", s.day, 3)
	s.advance()
	_win(s)
	equal("kapı kilitliyse eksik eşyanın şatosu seçili gelir", [s.last_open(), s.needs(), s.day], [4, [&"invitation"], 2])
	check("kilitli şato seçilmez, geçilmiş olan seçilir", not s.choose_castle(4) and s.choose_castle(3) and s.choose_castle(2))
	s.advance()
	s.find_treasure(&"invitation")
	_win(s)
	equal("eşya gelince kapı açılır ve o şato seçili gelir", [s.needs(), s.day, s.hideout.treasures],
			[[], 4, [&"invitation"] as Array[StringName]])
	s.hideout.lose_night()
	check("kaybedince özel eşya kalır", s.hideout.owns(&"invitation"))


func test_snow_chain_is_bought() -> void:
	var s := RunState.from_save({ "day": 6, "run_total": 0, "best_day": 6, "hideout": { "treasures": ["pirate_map"] } }, true)
	s.advance()
	_win(s)
	equal("zincirsiz Buz Şatosu'na gidilmez", [s.needs(), s.day], [[&"snow_chain"], 6])
	s.hideout.money = HideoutCatalog.UPGRADES[&"snow_chain"][0]
	check("tezgâhtan alınınca yol açılır", s.hideout.buy_upgrade(&"snow_chain") and s.choose_castle(7))


func test_old_saves_with_locked_doors() -> void:
	var save := { "day": 6, "run_total": 0, "best_day": 6 }
	equal("eşyalar açılmadan önceki kayıt olduğu yerden sürer", RunState.from_save(save).day, 6)
	var s := RunState.from_save(save, true)
	check("kilitli şatoda kalan kayıt eksik eşyanın şatosuna gider", s.day == 4 and s.needs() == [&"pirate_map"])
	check("geçilmiş şatoların kapısı açıktır", s.choose_castle(5) and not s.choose_castle(6))
	s = RunState.from_save({ "day": 1, "run_total": 0, "best_day": 11 }, true)
	check("bütün şatoları geçene kapı kapanmaz", s.needs().is_empty() and s.choose_castle(10))


func test_save() -> void:
	var store := SaveStore.new(save_path)
	var s := RunState.from_save({ "day": 2, "run_total": 700, "best_day": 5 })
	s.hideout.money = 5000
	s.hideout.buy_upgrade(&"felt_soles")
	s.hideout.take_tool(&"milk")
	store.write(s.to_save())
	var loaded := RunState.from_save(store.read())
	equal("üs kayıttan aynen gelir", loaded.hideout.to_dict(), s.hideout.to_dict())
	check("seçili şato ve açık şatolar kalır", loaded.day == 2 and loaded.best_day == 5 and loaded.run_total == 700)
	store.write({ "day": 4, "run_total": 0, "best_day": 4 })
	loaded = RunState.from_save(store.read())
	check("üs yokken yazılmış kayıt açılır", loaded.day == 4 and loaded.hideout.to_dict() == Hideout.new().to_dict())
	store.write({ "day": 4, "run_total": 0, "best_day": 4, "hideout": { "money": -5, "upgrades": { "ladder": 2,
			"felt_soles": 99, "tool_rack": "iki" }, "tools": ["milk", 7, "jetpack", "corn", "fish"],
			"treasures": ["crown", "pirate_map", 3, "pirate_map"] } })
	loaded = RunState.from_save(store.read())
	equal("bozuk üs günü götürmez", loaded.day, 4)
	equal("bozuk alanlar atlanır", loaded.hideout.to_dict(), { "money": 0,
			"upgrades": { &"felt_soles": HideoutCatalog.max_level(&"felt_soles") }, "tools": [&"milk", &"corn"],
			"treasures": [&"pirate_map"] })


func _director() -> GameDirector:
	var d := GameDirector.new()
	d.save_path = save_path
	add_child(d)
	d.set_physics_process(false)
	return d


func test_director() -> void:
	SaveStore.new(save_path).write({ "day": 3, "run_total": 0, "best_day": 3, "hideout": { "money": 1000 } })
	var d := _director()
	d._physics_process(0.1)
	equal("açılışta duyurulur", states, [{ "money": 1000, "upgrades": {}, "tools": [], "treasures": [], "castle": 3, "open": 3,
			"passed": 2, "needs": [], "next": 3 }])
	EventBus.hideout_upgrade_requested.emit(&"felt_soles")
	EventBus.hideout_tool_requested.emit(&"milk", true)
	EventBus.hideout_castle_requested.emit(1)
	var money: int = 1000 - HideoutCatalog.UPGRADES[&"felt_soles"][0] - HideoutCatalog.TOOLS[&"milk"]
	equal("alınanlar ve seçilen şato duyurulur", states.back(),
			{ "money": money, "upgrades": { &"felt_soles": 1 }, "tools": [&"milk"], "treasures": [],
			"castle": 1, "open": 3, "passed": 2, "needs": [], "next": 1 })
	var count := states.size()
	EventBus.hideout_castle_requested.emit(4)
	EventBus.hideout_upgrade_requested.emit(&"ladder")
	equal("reddedilen istek duyurulmaz", states.size(), count)
	d.free()
	d = _director()
	d._physics_process(0.1)
	equal("üste alınan hemen kaydedilir", states.back(),
			{ "money": money, "upgrades": { &"felt_soles": 1 }, "tools": [&"milk"], "treasures": [],
			"castle": 1, "open": 3, "passed": 2, "needs": [], "next": 1 })
	var sleeps: Array[int] = []
	EventBus.owner_sleep_changed.connect(func(wakings: int) -> void: sleeps.append(wakings))
	EventBus.phase_advance_requested.emit()
	check("soyulmuş şatonun sahibi hafif uyur", sleeps == [1] and d.meter.wakings == 1)
	EventBus.hideout_upgrade_requested.emit(&"tool_rack")
	EventBus.hideout_tool_requested.emit(&"milk", false)
	check("soygunda alışveriş yok", states.back().tools == [&"milk"] and states.back().money == money)
	var toasts: Array[StringName] = []
	EventBus.toast_requested.connect(func(key: StringName) -> void: toasts.append(key))
	EventBus.hideout_treasure_secured.emit(&"invitation")
	equal("bu şatonun olmayan özel eşya sayılmaz", toasts, [] as Array[StringName])
	EventBus.hideout_tool_spent.emit(&"milk")
	check("kullanılan alet düşer", states.back().tools == [])
	EventBus.item_secured.emit(1, d.state.quota())
	EventBus.phase_advance_requested.emit()
	equal("sonuçta sıradaki şato söylenir", states.back().next, 3)
	d.free()


func _clean() -> void:
	for suffix: String in ["", ".tmp", ".bad"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(save_path + suffix)
