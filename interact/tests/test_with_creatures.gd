extends TestCase
## Gerçek kedi ve şato sahibiyle: süt, düşen eşya, saklanma, yakalanma.

const FAST := 8   # canlılar her karede bu kadar adım atar

var stage: HeistStage
var creatures: Creatures
var cat: CastleCat
var lord: CastleOwner
var me: PlayerBody
var _finished := 0
var _caught: Array[int] = []

func before_each() -> void:
	_finished = 0
	_caught.clear()
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(5)
	creatures = Creatures.new()
	stage.add_child(creatures)
	creatures.set_physics_process(false)
	creatures.setup(stage.level)
	creatures.active = true
	cat = creatures.cats[0]
	lord = creatures.castle_owner
	lord.use_random_seed(7)
	EventBus.bait_finished.connect(_on_bait_finished)
	EventBus.player_caught.connect(_on_caught)

func after_each() -> void:
	EventBus.bait_finished.disconnect(_on_bait_finished)
	EventBus.player_caught.disconnect(_on_caught)

func _on_bait_finished(_id: int) -> void:
	_finished += 1

func _on_caught(id: int) -> void:
	_caught.append(id)

func _run(seconds: float, until := Callable()) -> bool:
	for f in ceili(seconds * 60.0 / FAST):
		for n in FAST:
			creatures.tick(1.0 / 60.0)
		await frames(1)
		if until and until.call():
			return true
	return false

func _in_cell() -> bool:
	return me.global_position.distance_to(stage.level.markers(LevelMarker.Kind.CELL)[0].global_position) < 1.0

func test_cat_drinks_the_placed_milk() -> void:
	var milk := stage.bait()
	equal("süt alınır", await stage.grab(me, milk), &"")
	check("kedinin yanında yer var", await stage.stand_by(me, cat.global_position, 2.0, 3.0))
	stage.interaction.request_use(1, InteractRules.forward(me))
	check("kedi içiyor", await _run(10.0, func() -> bool: return cat.state == EventBus.CatState.DRINKING))
	check("kedi sütün başında: %.2f m" % cat.global_position.distance_to(milk.global_position), await _run(10.0,
			func() -> bool: return cat.global_position.distance_to(milk.global_position) < 0.9))
	equal("daha bitmedi", milk.state, GameItem.State.PLACED)
	await _run(60.0, func() -> bool: return _finished > 0)
	equal("bir kez bitirdi", _finished, 1)
	equal("kap boş", milk.state, GameItem.State.EMPTY)

func test_cat_makes_the_thief_drop_the_loot() -> void:
	var loot := stage.low_item()
	equal("eşya alınır", await stage.grab(me, loot), &"")
	check("kedinin yanında yer var", await stage.stand_by(me, cat.global_position, 1.5, 2.5))
	EventBus.noise_made.emit(cat.global_position, 30.0, EventBus.NoiseKind.ITEM, 1)
	check("elindeki düştü", await _run(20.0, func() -> bool: return loot.state == GameItem.State.LOOSE))
	equal("yakalanmış sayılmaz", _caught.size(), 0)

## Usulca bırakılan ve yanından geçen eşya uyandırmaz, üstüne atılan uyandırır.
func test_thrown_item_wakes_the_owner() -> void:
	var loot := stage.low_item()
	equal("eşya alınır", await stage.grab(me, loot), &"")
	var bed := stage.level.markers(LevelMarker.Kind.OWNER_BED)[0].model
	var on_bed := bed.global_transform * Vector3(0.0, 0.7, 0.3)
	me.teleport(bed.global_transform * Vector3(0.0, 0.05, 2.6))
	me.rotation.y = atan2(me.global_position.x - on_bed.x, me.global_position.z - on_bed.z)
	await frames(5)
	stage.interaction.request_drop(1)
	await _run(1.0)
	equal("yanına bırakınca", lord.state, EventBus.OwnerState.SLEEPING)
	var eye := me.global_position + Vector3.UP * me.eye_height()
	for row: Array in [["duvara atınca", bed.global_transform * Vector3(-4.0, 1.6, 1.0), EventBus.OwnerState.SLEEPING],
			["üstüne atınca", on_bed, EventBus.OwnerState.SEARCHING]]:
		stage.interaction.items.take(1, loot)
		stage.interaction.request_use(1, row[1] - eye)
		await _run(2.0, func() -> bool: return lord.state == EventBus.OwnerState.SEARCHING)
		equal(row[0], lord.state, row[2])

func test_quiet_thief_in_the_wardrobe_is_not_found() -> void:
	var spot := stage.spot(&"wardrobe")
	check("dolabın önünde yer var", await stage.stand_by(me, spot.global_transform * Vector3(0, 0.5, 0.52), 0.4, 1.0))
	stage.interaction.request_interact(1, spot.key)
	await frames(2)
	check("saklandı", stage.interaction.hiding.is_hidden(1))
	lord.wake()
	check("sahip yatağına döndü", await _run(170.0, func() -> bool:
		var near := lord.global_position.distance_to(me.global_position) < 3.5
		stage.interaction.request_hide_pose(1, HideSpot.HOLDING if near else 0)
		return lord.state == EventBus.OwnerState.SLEEPING))
	equal("bulunmadı", _caught.size(), 0)
	check("hâlâ dolapta", stage.interaction.hiding.is_hidden(1))

## Kulpu tutan sahibe kapağı çarpan kurtulur: sahip sersemken yakalayamaz.
func test_thief_slams_the_door_and_escapes() -> void:
	var spot := stage.spot(&"wardrobe")
	check("dolabın önünde yer var", await stage.stand_by(me, spot.global_transform * Vector3(0, 0.5, 0.52), 0.4, 1.0))
	stage.interaction.request_interact(1, spot.key)
	await frames(2)
	lord.wake()
	lord.global_position = spot.global_transform * Vector3(0, 0, 3.0)
	lord._go_to_spot(spot.spot_id, true)
	check("kapağı tuttu", await _run(10.0, func() -> bool: return spot.state & HideSpot.HANDLE != 0))
	stage.interaction.request_interact(1, spot.key)
	await frames(2)
	check("fırladı", not stage.interaction.hiding.is_hidden(1) and spot.state == HideSpot.SLAMMED)
	var before := lord.global_position
	await _run(1.0)
	check("sahip geri sendeledi: %.1f m" % before.distance_to(lord.global_position), before.distance_to(lord.global_position) > 0.6)
	equal("yakalanmadı", _caught.size(), 0)

## Hiçbir şey yapmayanı sahip çekip çıkarır.
func test_thief_who_does_nothing_is_dragged_out() -> void:
	var spot := stage.spot(&"wardrobe")
	check("dolabın önünde yer var", await stage.stand_by(me, spot.global_transform * Vector3(0, 0.5, 0.52), 0.4, 1.0))
	stage.interaction.request_interact(1, spot.key)
	await frames(2)
	lord.wake()
	lord.global_position = spot.global_transform * Vector3(0, 0, 3.0)
	lord._go_to_spot(spot.spot_id, true)
	check("kapağı açtı", await _run(10.0, func() -> bool: return spot.state & HideSpot.OPENED != 0))
	check("yakaladı", await _run(5.0, func() -> bool: return not _caught.is_empty()))
	await frames(5)
	check("zindanda", not stage.interaction.hiding.is_hidden(1) and _in_cell())
	equal("dolap boş", [spot.occupant, spot.state], [0, 0])

func test_owner_drags_the_thief_out_of_the_curtain() -> void:
	var loot := stage.low_item()
	equal("eşya alınır", await stage.grab(me, loot), &"")
	var spot := stage.spot(&"curtain")
	check("perdenin önünde yer var", await stage.stand_by(me, spot.global_transform * Vector3(0, 0.5, 0.28), 0.4, 1.0))
	stage.interaction.request_interact(1, spot.key)
	await frames(2)
	check("saklandı", stage.interaction.hiding.is_hidden(1))
	EventBus.noise_made.emit(spot.global_position, 30.0, EventBus.NoiseKind.ITEM, 1)
	lord.wake()
	check("yakalandı", await _run(100.0, func() -> bool: return not _caught.is_empty()))
	await frames(5)
	check("perdeden çıktı", not stage.interaction.hiding.is_hidden(1) and me.visible)
	equal("eşyası düştü", loot.state, GameItem.State.LOOSE)
	check("hücrede: %s" % me.global_position, _in_cell())
	equal("bir kez yakalandı", _caught, [1] as Array[int])
