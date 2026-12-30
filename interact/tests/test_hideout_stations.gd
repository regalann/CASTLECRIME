extends TestCase
## Üs: harita masası, tezgâh, alet rafı, kamyonetin yanındaki aletler ve yola çıkmak.

const ACTIONS: Array[StringName] = [&"hideout_castle_requested", &"hideout_upgrade_requested", &"hideout_tool_requested",
		&"phase_advance_requested", &"hat_requested"]

var stage: HeistStage
var hub: Interaction
var me: PlayerBody
var asked: Array = []
var _records: Dictionary[StringName, Callable] = {}

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	hub = stage.interaction
	asked.clear()
	for name in ACTIONS:
		_records[name] = _record.bind(name)
		EventBus.connect(name, _records[name])

func after_each() -> void:
	for name in ACTIONS:
		EventBus.disconnect(name, _records[name])
	EventBus.hideout_changed.emit(HeistStage.hideout_state())

func _record(...args: Array) -> void:
	asked.append([args.pop_back()] + args)

func _open(over := {}) -> void:
	await stage.open_hideout(HeistStage.hideout_state(over))
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(3)

func _tell(over: Dictionary) -> void:
	EventBus.hideout_changed.emit(HeistStage.hideout_state(over))

func _middle(key: StringName) -> Vector3:
	var piece := hub.thing(key) as StationPiece
	return piece.to_global(Vector3(0.0, piece._middle, 0.0))

## Şeyin yanına gidip bakar; önerilen [anahtar, eylem, değer, engel].
func _look(key: StringName) -> Array:
	var at := _middle(key)
	if not await stage.stand_by(me, at, 0.5, 1.75):
		return ["YER YOK"]
	var eye := me.global_position + Vector3.UP * me.eye_height()
	var best := hub.input.best_offer(me, eye, eye.direction_to(at))
	var o: InteractOffer = best[1]
	return [best[0], o.action, o.value, o.blocker] if o else ["ÖNERİ YOK"]

func _press(key: StringName) -> Array:
	asked.clear()
	hub.request_interact(1, key)
	return asked.duplicate(true)

func test_open_in_the_hideout_only() -> void:
	await _open({ "castle": 2, "open": 2 })
	check("üste açık", hub.is_open and hub.in_hideout())
	check("engeller kurulmaz", hub.thing(&"rescue") == null)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 2)
	check("yolda kapalı, üstekiler kalktı", not hub.is_open and hub.thing(&"map:1") == null and hub.day == Interaction.NOTHING)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	EventBus.castle_ready.emit(1)
	check("üs yokken lobide kurulan şato soygunu bekler", not hub.is_open)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	check("soygunda açık", hub.is_open)

func test_every_size_reaches_everything() -> void:
	await _open({ "tools": [&"milk", &"milk", &"milk", &"milk", &"milk"], "upgrades": { &"tool_rack": 3 } })
	var keys: Array[StringName] = []
	for row: Array in [["map", Castles.LIST.size()], ["bench", HideoutCatalog.UPGRADES.size()], ["rack", HideoutCatalog.TOOLS.size()], ["packed", 5], ["hats", 5]]:
		for i: int in row[1]:
			keys.append(StringName("%s:%d" % [row[0], i + (0 if row[0] == "packed" else 1)]))
	for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, HeightRules.tallest_possible(Tuning.MAX_PLAYERS)]:
		stage.set_height(me, height)
		await frames(5)
		for key in keys:
			var seen := await _look(key)
			equal("%.2f m, %s: bakılan önerilir" % [height, key], seen[0], key)
	me.teleport(_middle(&"map:3") + Vector3(0.0, 3.6, 1.0))
	check("üst kattan önerilmez", stage.offer_for(me, &"map:3") == null)

func test_map_chooses_the_castle() -> void:
	await _open({ "castle": 3, "open": 3 })
	var names: Array[StringName] = []
	for day in range(1, 11):
		var o := hub.thing(StringName("map:%d" % day)).call(&"_offer") as InteractOffer
		names.append(o.subject)
		equal("%d. şato" % day, o.blocker, InteractOffer.CASTLE_LOCKED if day > 3 else InteractOffer.CASTLE_CHOSEN if day == 3 else &"")
	equal("adları sırayla", names[9], &"CASTLE_DRAGON_CASTLE")
	equal("seçilebilir", await _look(&"map:1"), [&"map:1", InteractOffer.CHOOSE_CASTLE, 0, &""])
	equal("dokununca istenir", _press(&"map:1"), [[&"hideout_castle_requested", 1]])
	await stage.stand_by(me, _middle(&"map:4"), 0.5, 1.75)
	equal("kapalı olan istenmez", _press(&"map:4"), [])
	var flags := func() -> Array: return range(1, 11).filter(func(day: int) -> bool: return hub.thing(StringName("map:%d" % day))._flag.visible)
	equal("bayrak seçilende", flags.call(), [3])
	_tell({ "castle": 1, "open": 3 })
	equal("bayrak taşındı", flags.call(), [1])

## Kapısı eşya isteyen şato, eşyanın nerede olduğunu söyler; geçilmiş olanlara eşyasız da dönülür.
func test_a_castle_asks_for_its_entry_item() -> void:
	await _open({ "castle": 4, "open": 6, "needs": [&"pirate_map"] })
	equal("eksiği yazar", await _look(&"map:6"), [&"map:6", InteractOffer.CHOOSE_CASTLE, 0, &"BLOCK_NEEDS_PIRATE_MAP"])
	equal("istenmez", _press(&"map:6"), [])
	equal("geçilmiş olan açık", await _look(&"map:5"), [&"map:5", InteractOffer.CHOOSE_CASTLE, 0, &""])
	_tell({ "castle": 4, "open": 6, "treasures": [&"pirate_map"] })
	await _look(&"map:6")
	equal("eşya gelince açılır", _press(&"map:6"), [[&"hideout_castle_requested", 6]])

func test_bench_sells_the_next_step() -> void:
	await _open({ "money": 350 })
	equal("sıra katalogdaki gibi", [hub.thing(&"bench:1").id, hub.thing(&"bench:3").id], [&"felt_soles", &"carry_strap"])
	equal("yetiyor", await _look(&"bench:1"), [&"bench:1", InteractOffer.BUY, 300, &""])
	check("basılı tutulur", stage.offer_for(me, &"bench:1").hold_time > 0.5)
	equal("istenir", _press(&"bench:1"), [[&"hideout_upgrade_requested", &"felt_soles"]])
	_tell({ "money": 50, "upgrades": { &"felt_soles": 1 } })
	equal("sıradaki basamağa para yetmez, fiyatı yazar", await _look(&"bench:1"), [&"bench:1", InteractOffer.BUY, 900, InteractOffer.TOO_EXPENSIVE])
	equal("istenmez", _press(&"bench:1"), [])
	_tell({ "money": 9000, "upgrades": { &"felt_soles": 3 } })
	equal("basamağı kalmadı", await _look(&"bench:1"), [&"bench:1", InteractOffer.BUY, 0, InteractOffer.MAXED])

func test_rack_fills_the_van() -> void:
	await _open({ "money": 100 })
	equal("yetiyor", await _look(&"rack:1"), [&"rack:1", InteractOffer.PACK, 40, &""])
	equal("istenir", _press(&"rack:1"), [[&"hideout_tool_requested", &"milk", true]])
	check("kamyonette daha yok", hub.thing(&"packed:0").call(&"_offer") == null)
	_tell({ "money": 60, "tools": [&"milk"] })
	equal("kamyonetin yanında belirir, geri konunca parası döner", await _look(&"packed:0"), [&"packed:0", InteractOffer.PUT_BACK, 40, &""])
	equal("geri konur", _press(&"packed:0"), [[&"hideout_tool_requested", &"milk", false]])
	equal("pahalı olan", (await _look(&"rack:5")).slice(2), [80, InteractOffer.TOO_EXPENSIVE])
	_tell({ "money": 500, "tools": [&"milk", &"corn"] })
	equal("iki yer doldu", (await _look(&"rack:5")).back(), InteractOffer.TOOLS_FULL)
	_tell({ "money": 500, "tools": [&"milk", &"corn"], "upgrades": { &"tool_rack": 1 } })
	equal("raf büyüyünce yer açılır", (await _look(&"rack:5")).back(), &"")
	_tell({ "money": 540, "tools": [&"corn"], "upgrades": { &"tool_rack": 1 } })
	equal("öteki öne kayar", [hub.thing(&"packed:0").tag, hub.thing(&"packed:1").tag], [&"corn", &""])

func test_hats_from_the_rack() -> void:
	Net.transport = EnetTransport.new(NetTestLink.free_port())
	Net.host("Host")
	await _open()
	equal("kendi şapkası önerilmez", [Net.players[1].hat, stage.offer_for(me, &"hats:1")], [0, null])
	equal("ötekiler askıda", await _look(&"hats:3"), [&"hats:3", InteractOffer.WEAR, 0, &""])
	equal("istenir", _press(&"hats:3"), [[&"hat_requested", 1, 2]])
	equal("takıldı", Net.players[1].hat, 2)
	check("artık önerilmez", stage.offer_for(me, &"hats:3") == null)
	check("askı eksilmez", (hub.thing(&"hats:3") as Node3D).is_visible_in_tree())
	equal("eskisi yine takılır", await _look(&"hats:1"), [&"hats:1", InteractOffer.WEAR, 0, &""])
	Net.leave()
	Net.transport = EnetTransport.new()

func test_drivers_door_leaves() -> void:
	await _open()
	var door := hub.thing(&"van_door")
	me.teleport(door.global_transform * Vector3(0.0, 0.05, 0.9))
	await frames(5)
	var o := stage.offer_for(me, &"van_door")
	equal("yola çıkarır", [o.action, o.subject, o.blocker], [InteractOffer.DEPART, &"VAN_DOOR", &""])
	check("basılı tutulur", o.hold_time > 1.0)
	equal("istenir", _press(&"van_door"), [[&"phase_advance_requested"]])
	await process_frames()
	check("lambası üste hep yanar", (door.find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D).visible)

func test_texts_are_in_both_languages() -> void:
	for code: String in UiSettings.LANGUAGES:
		var texts := load("res://ui/lang/%s.po" % code) as Translation
		for id in HideoutCatalog.UPGRADES:
			var key := "UPGRADE_" + String(id).to_upper()
			check("%s.po içinde %s yok" % [code, key], texts.get_message_list().has(key))
		for hat in ThiefView.HATS:
			check("%s.po içinde %s yok" % [code, hat], texts.get_message_list().has(hat.to_upper()))
		for day in HideoutCatalog.ENTRY:
			for tag: StringName in HideoutCatalog.ENTRY[day]:
				var needs := "BLOCK_NEEDS_" + String(tag).to_upper()
				check("%s.po içinde %s yok" % [code, needs], texts.get_message_list().has(needs))
