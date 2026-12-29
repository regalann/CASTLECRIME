extends TestCase
## Üsten getirilen aletler: gecede kamyonetin yanında durur, işe yarayınca biter. Taşıma kayışı.

const FOG_CASTLE := "res://levels/castles/castle_09.tscn"

var stage: HeistStage
var hub: Interaction
var me: PlayerBody
var spent: Array[StringName] = []

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	hub = stage.interaction
	spent.clear()
	EventBus.hideout_tool_spent.connect(_on_spent)

func after_each() -> void:
	EventBus.hideout_tool_spent.disconnect(_on_spent)
	EventBus.hideout_changed.emit(HeistStage.hideout_state())

func _on_spent(tag: StringName) -> void:
	spent.append(tag)

func _travel(tools: Array, scene := HeistStage.CASTLE, day := 1) -> void:
	await stage.travel(HeistStage.hideout_state({ "tools": tools, "upgrades": { &"tool_rack": 3 } }), scene, day)
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(5)

func _packed(i: int) -> GameItem:
	return hub.items.item(ItemWorld.PACKED + i)

func test_dwarf_takes_them_from_the_van() -> void:
	await _travel([&"milk", &"corn", &"biscuit", &"cloth", &"fish"])
	stage.set_height(me, Tuning.HEIGHT_MIN)
	await frames(5)
	for i in 5:
		var item := _packed(i)
		check("%d. alet kuruldu" % i, item != null and item.is_free())
		check("%s yanında yer var" % item.tag, await stage.stand_by(me, item.grab_point(), 0.4, 1.2, 0.0))
		equal("%s cüceye açık" % item.tag, stage.offer_for(me, stage.key_of(item)).blocker, &"")
		hub.request_interact(1, stage.key_of(item))
		equal("%s alındı" % item.tag, item.state, GameItem.State.HELD)
	equal("cepler dolu", hub.items.all_held(1).size(), 5)
	equal("değeri yok, arabaya ganimet diye konmaz", hub.items.loot_value(1), 0)
	hub.items.drop_all(1)
	await frames(60)
	equal("düşen alet harcanmış sayılmaz", spent, [] as Array[StringName])
	equal("arabanın yanında kalan sayılmaz", stage.seen(&"item_secured"), [])

func test_nothing_packed_leaves_the_van_bare() -> void:
	await _travel([])
	check("alet yok", _packed(0) == null)
	equal("raf da yok", hub.stations._van.get_child_count(), 0)

func test_bait_is_spent_when_placed() -> void:
	await _travel([&"milk"])
	hub.items.take(1, _packed(0))
	hub.items.place_bait(1)
	equal("konan süt gitti", spent, [&"milk"] as Array[StringName])
	var own := stage.tool(&"milk")
	hub.items.take(1, own)
	hub.items.place_bait(1)
	equal("şatonun kendi sütü de kondu", own.state, GameItem.State.PLACED)
	equal("ama üsten gitmez", spent.size(), 1)

func test_cloth_is_spent_once() -> void:
	await _travel([&"cloth"])
	var cloth := _packed(0)
	for i in 2:
		hub.items.take(1, cloth)
		hub.items.use_up(cloth)
	equal("aynı örtü iki kez asıldı, bir kez gitti", spent, [&"cloth"] as Array[StringName])

func test_wet_rag_is_spent_in_the_fog() -> void:
	await _travel([&"wet_rag", &"wet_rag"], FOG_CASTLE, 9)
	hub.items.take(1, _packed(0))
	await frames(10)
	equal("sisin dışında gitmez", spent, [] as Array[StringName])
	var fog := stage.level.tagged(LevelMarker.Kind.HAZARD, &"fog")[0]
	stage.set_height(me, Tuning.HEIGHT_MIN)
	me.teleport(stage.level.to_global(fog.zone.get_center() * Vector3(1, 0, 1)) + Vector3.UP * (fog.floor_y + 0.02))
	await frames(10)
	equal("siste bir kez gider", spent, [&"wet_rag"] as Array[StringName])
	equal("bu gece elinde kalır", _packed(0).state, GameItem.State.HELD)

func test_strap_lightens_big_loot() -> void:
	await _travel([])
	var big := stage.large_item()
	hub.items.take(1, big)
	await frames(2)
	near("kayışsız", me.carried_mass, big.mass)
	for step in [1, 2]:
		EventBus.hideout_changed.emit(HeistStage.hideout_state({ "upgrades": { &"carry_strap": step } }))
		await frames(2)
		var lost := (1.0 - MovementRules.carry_mult(me.carried_mass)) / (1.0 - MovementRules.carry_mult(big.mass))
		near("%d. basamakta yavaşlatmadan kalan" % step, lost, HideoutCatalog.STRAP_SLOWDOWN[step])
	near("en ağırın da payı azalır", MovementRules.carry_mult(InteractRules.felt_mass(80.0, 2)), 1.0 - (1.0 - BodyTuning.CARRY_MULT_MIN) * 0.5)
