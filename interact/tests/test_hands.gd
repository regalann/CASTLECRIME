extends TestCase
## Eşya elde nasıl görünür: oyundaki hareketli modelle, cüceden deve. Hareketlerin kendisi animation/ testlerindedir.

const HEIGHTS: Array[float] = [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, Tuning.HEIGHT_MAX]
const SETTLE := 1.0   # sn, uzanma ve elin yerine gelmesi biter

var stage: HeistStage
var items: ItemWorld
var me: PlayerBody
var view: ThiefView

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	items = stage.interaction.items
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position, HeistStage.THIEF)
	view = items.view_of(1)
	await frames(3)

## Oyunda boy bir anda değişmez, model de saniyede bir metre izler; burada ikisi birden yerine konur ve
## gözün yükselmesi beklenir.
func _tall(height: float) -> void:
	stage.set_height(me, height)
	view._shown_height = height
	for i in 120:
		await frames(1)
		if absf(me.eye_height() - (height - BodyTuning.EYE_BELOW_TOP)) < 0.01:
			break
	await _wait(0.1)

## Yavaş makinede de en az dört çizim karesi geçer; el, bırakınca birkaç kare sonra iner.
func _wait(seconds: float) -> void:
	var clock := 0.0
	var drawn := 0
	while clock < seconds or drawn < 4:
		await get_tree().process_frame
		clock += get_process_delta_time()
		drawn += 1

func _drawn(clip: StringName) -> bool:
	return view.clips.is_playing(clip)

## Başkasının gözünden: durum hemen değişir, görüntü rafta elin gelmesini bekler.
func test_item_waits_on_the_shelf_for_the_hand() -> void:
	for height in HEIGHTS:
		await _tall(height)
		var i := stage.low_item()
		var shelf := i.global_position
		items.take(1, i)
		equal("%.2f m: hemen onundur" % height, i.holder, 1)
		await get_tree().process_frame
		check("%.2f m: rafta bekler" % height, i.visible and i.global_position.distance_to(shelf) < 0.05)
		await _wait(SETTLE)
		check("%.2f m: avucundadır, %.2f m" % [height, stage.hand_gap(1)], absf(stage.hand_gap(1)) < 0.1 * view.girth)
		items.put_down(1)
		check("%.2f m: koyar" % height, _drawn(&"put") and not _drawn(&"hold"))
		await _wait(0.2)
		check("%.2f m: konan eşya elde kalmaz" % height, i.state == GameItem.State.LOOSE and not _drawn(&"hold"))

func test_large_item_is_hugged() -> void:
	var i := stage.large_item()
	for height in HEIGHTS:
		await _tall(height)
		items.take(1, i)
		await _wait(SETTLE)
		var middle := i.global_position + Vector3.UP * i.size.y * 0.5
		check("%.2f m: kucağındadır" % height, _drawn(&"carry") and middle.distance_to(view.carry_anchor.global_position) < 0.05)
		check("%.2f m: yere batmaz" % height, i.global_position.y > me.global_position.y)
		items.throw(1, InteractRules.forward(me))
		check("%.2f m: fırlatır" % height, _drawn(&"throw") and not _drawn(&"carry"))
		await frames(5)

func test_forced_drop_is_not_a_throw() -> void:
	items.take(1, stage.low_item())
	await _wait(SETTLE)
	items.drop_forced(1)
	await _wait(0.2)
	check("eli boşaldı", not _drawn(&"hold"))
	check("koymuş ya da fırlatmış gibi yapmaz", not _drawn(&"put") and not _drawn(&"throw"))

func test_pocketed_item_leaves_the_hand() -> void:
	var i := stage.low_item()
	items.take(1, i)
	await _wait(SETTLE)
	items.select(1, 1)
	await _wait(0.2)
	check("cepteki görünmez, el iner", not i.visible and not _drawn(&"hold"))
	items.select(1, 0)
	await _wait(0.2)
	check("yine elinde", i.visible and stage.hand_gap(1) < 0.1)

## Sonradan katılan, eşyayı elde bulur; alınışını izlemez.
func test_latecomer_sees_no_old_reach() -> void:
	var i := stage.low_item()
	items._sync_item(stage.interaction.day, i.item_id, [GameItem.State.HELD, 1, 0, i.value, i.global_transform, &""], true)
	await _wait(0.1)
	check("uzanmaz ama tutar", not _drawn(&"reach") and _drawn(&"hold"))

func test_own_item_is_as_big_on_screen_at_every_height() -> void:
	var rig: PlayerRig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	var i := stage.low_item()
	items.take(1, i)
	for height in HEIGHTS:
		await _tall(height)
		await _wait(SETTLE)
		var seen := rig.camera.global_transform.affine_inverse() * i.global_position
		var near := view.view_scale()
		check("%.2f m: ekranda aynı yerde" % height, (seen / near).distance_to(Vector3(0.36, -0.42, -0.62)) < 0.05)
		near("%.2f m: ekranda aynı boyda" % height, i._model.scale.x * i.size[i.size.max_axis_index()] / near,
				minf(InteractTuning.VIEW_SIZE, i.size[i.size.max_axis_index()] / near), 0.001)
		check("%.2f m: eli eşyaya yetişir, %.2f m" % [height, stage.hand_gap(1)], stage.hand_gap(1) < 0.2 * view.girth + 0.1)

## Kucağındaki eşyanın üstü ekranın altında kaybolmaz, önünü de kapatmaz.
func test_own_large_item_stays_in_sight() -> void:
	var rig: PlayerRig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	var i := stage.large_item()
	items.take(1, i)
	for height in HEIGHTS:
		await _tall(height)
		await _wait(SETTLE)
		var top := rig.camera.global_transform.affine_inverse() * (i.global_position + Vector3.UP * i.size.y)
		var down := rad_to_deg(atan2(-top.y, -top.z))
		check("%.2f m: üstü gözün %.0f derece altında" % [height, down], down > 5.0 and down < rig.camera.fov * 0.5 - 5.0)

## Kapıya, kola, arabaya: el oyuncunun önündeki bir yere uzanır.
func test_hand_reaches_for_doors_and_the_van() -> void:
	var door: Door
	for marker in stage.level.markers(LevelMarker.Kind.DOOR):
		door = door if door else stage.interaction.thing(StringName("door:%d" % marker.id)) as Door
	me.teleport(door.global_transform * Vector3(0.0, 0.05, 1.0))
	await frames(3)
	stage.interaction.request_interact(1, door.key)
	check("kapıya uzanır", _drawn(&"reach") and view._reach_to.distance_to(door.global_position) < 1.5)
	await _wait(SETTLE)
	items.take(1, stage.low_item())
	await _wait(SETTLE)
	var zone := get_tree().get_first_node_in_group(&"level_extraction") as Node3D
	me.teleport(Vector3((zone.get_child(0) as Node3D).global_position.x, 0.1, (zone.get_child(0) as Node3D).global_position.z))
	await frames(3)
	stage.interaction.request_interact(1, &"van:0")
	equal("arabaya yüklendi", stage.hold_check(me).size(), 0)
	check("arabaya yüklerken önüne uzanır", _drawn(&"reach") and view._reach_to.distance_to(me.global_position) < 2.0)
