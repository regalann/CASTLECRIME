extends TestCase
## Bazı şatoların kapısını açan özel eşyalar: şatoda bulunur, değeri yoktur, arabaya konunca üssün olur.

const ACTIONS: Array[StringName] = [&"item_secured", &"hideout_treasure_secured"]

var stage: HeistStage
var hub: Interaction
var me: PlayerBody
var log: Array = []
var _records: Dictionary[StringName, Callable] = {}

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	hub = stage.interaction
	log.clear()
	for name in ACTIONS:
		_records[name] = func(...args: Array) -> void: log.append([name] + args)
		EventBus.connect(name, _records[name])

func after_each() -> void:
	for name in ACTIONS:
		EventBus.disconnect(name, _records[name])
	EventBus.hideout_changed.emit(HeistStage.hideout_state())

## Şato, bizde olan özel eşyalarla kurulur; davetiye ve harita doğma yerinin önündedir.
func _travel(owned: Array[StringName] = []) -> void:
	var spawn := Vector3(15.0, 0.0, 30.0)
	stage.treasures = { &"invitation": spawn + Vector3(0.0, 1.0, 0.0), &"pirate_map": spawn + Vector3(1.5, 1.0, 0.0) }
	await stage.travel(HeistStage.hideout_state({ "treasures": owned }))
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(5)

func _take(tag: StringName) -> GameItem:
	var i := stage.treasure(tag)
	check("%s yanında yer var" % tag, await stage.stand_by(me, i.grab_point(), 0.5, 1.2, 0.0))
	hub.request_interact(1, stage.key_of(i))
	return i

func _beside_the_van() -> Vector3:
	var zone := (get_tree().get_first_node_in_group(&"level_extraction") as Node3D).get_child(0) as Node3D
	return Vector3(zone.global_position.x, 0.1, zone.global_position.z)

func test_into_the_van_and_not_into_the_quota() -> void:
	await _travel()
	var invitation := await _take(&"invitation")
	equal("cebe girer", [invitation.state, invitation.slot, hub.items.loot_value(1)], [GameItem.State.HELD, 0, 0])
	check("arabadan uzakta yüklenmez", stage.offer_for(me, &"van:0") == null)
	me.teleport(_beside_the_van())
	await frames(3)
	var o := stage.offer_for(me, &"van:0")
	equal("arabaya konur", [o.action, o.value, o.blocker], [InteractOffer.LOAD, 0, &""])
	hub.request_interact(1, &"van:0")
	equal("üsse haber verilir, ganimet sayılmaz", log, [[&"hideout_treasure_secured", &"invitation"]])
	equal("elden çıktı", [invitation.state, stage.seen(&"item_dropped").back()[0]], [GameItem.State.SECURED, invitation.item_id])

func test_thrown_into_the_van() -> void:
	await _travel()
	var map := await _take(&"pirate_map")
	me.teleport(_beside_the_van())
	await frames(3)
	hub.items.throw(1, Vector3.DOWN)
	await frames(60)
	equal("düşünce sayılır", [map.state, log], [GameItem.State.SECURED, [[&"hideout_treasure_secured", &"pirate_map"]]])

func test_the_drivers_door_does_not_forget_it() -> void:
	await _travel()
	await _take(&"invitation")
	var door := hub.thing(&"van_door")
	EventBus.loot_total_changed.emit(100, 100)
	me.teleport(door.global_transform * Vector3(0.0, 0.05, 0.9))
	await frames(3)
	equal("gün bitmeden yüklenir", stage.offer_for(me, &"van_door").action, InteractOffer.LOAD)
	hub.request_interact(1, &"van_door")
	equal("yüklendi", log, [[&"hideout_treasure_secured", &"invitation"]])
	equal("sonra gün biter", stage.offer_for(me, &"van_door").action, InteractOffer.END_DAY)

func test_what_we_own_is_not_there_again() -> void:
	await _travel([&"invitation"])
	var invitation := stage.treasure(&"invitation")
	check("davetiye bizde, şatoda yok", not invitation.is_free() and not invitation.visible and invitation.collision_layer == 0)
	check("parlamaz", not invitation.is_in_group(GameItem.GROUP))
	var map := await _take(&"pirate_map")
	equal("harita yerinde", map.state, GameItem.State.HELD)
	equal("haber yok", log, [])

## Plandaki noktalar: her eşya kendi şatosunda alınabilir durur, üste olunca durmaz.
func test_every_castle_holds_its_own() -> void:
	for tag in HideoutCatalog.TREASURES:
		var day := HideoutCatalog.TREASURES[tag]
		for owned: Array in [[], [tag]]:
			await stage.travel(HeistStage.hideout_state({ "treasures": owned }), CastleList.PATHS[day - 1], day)
			var there := hub.items.all().filter(func(i: GameItem) -> bool: return i.is_treasure() and i.is_free())
			equal("%d. şato, üste %s" % [day, owned], there.map(func(i: GameItem) -> StringName: return i.tag), [] if owned else [tag])
