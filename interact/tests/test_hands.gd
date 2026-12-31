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
		check("%.2f m: avucundadır, %.2f m" % [height, stage.hand_gap(1)], stage.hand_gap(1) < 0.03 * view.girth)
		items.put_down(1)
		check("%.2f m: koyar" % height, _drawn(&"put") and not _drawn(&"hold"))
		await _wait(0.2)
		check("%.2f m: konan eşya elde kalmaz" % height, i.state == GameItem.State.LOOSE and not _drawn(&"hold"))

## Avuca sığmayan yığın elde küçük durur, ama bir anda değil: rafta gerçek boyundadır, elle gelirken küçülür,
## bırakılınca düşerken büyür.
func test_wide_item_does_not_jump_in_size() -> void:
	var i := stage.find(func(item: GameItem) -> bool:
			return not item.large and not item.fragile and not HeistStage.is_high(item) and item.worn_length(1.0) > 0.0 \
					and maxf(item.size.x, item.size.z) > InteractTuning.PALM_WIDTH * 1.2)
	var worn := i.worn_length(view.girth) / i.size[i.size.max_axis_index()]
	items.take(1, i)
	for n in 2:
		await get_tree().process_frame
		near("%s rafta gerçek boyunda" % i.tag, i._model.scale.x, 1.0, 0.05)
	await _wait(SETTLE)
	near("elde küçük", i._model.scale.x, worn, 0.001)
	items.put_down(1)
	near("elden çıkınca birden büyümez", i._model.scale.x, worn, 0.05)
	await _wait(GameItem.GROW_TIME + 0.1)
	near("yerde gerçek boyunda", i._model.scale.x, 1.0, 0.001)
	items.take(1, i)
	items.put_down(1)
	items.take(1, i)
	await _wait(SETTLE)
	near("peş peşe alınıp bırakılınca da elde küçük", i._model.scale.x, worn, 0.001)
	# Yenisine uzanırken eski cebe dönülürse eldeki yığın yolda sayılmaz.
	var wide_slot := i.slot
	items.take(1, stage.find(func(item: GameItem) -> bool: return not item.large and item.size != i.size))
	await get_tree().process_frame
	await get_tree().process_frame
	check("yeni eşyaya uzanıyor", view._taking and not i.visible)
	items.select(1, wide_slot)
	await get_tree().process_frame
	check("eski cep açıldı", i.visible)
	near("eldeki yığın bir an bile büyümez", i._model.scale.x, worn, 0.001)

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
		var longest := i.size[i.size.max_axis_index()]
		check("%.2f m: ekranda aynı yerde" % height, (seen / near).distance_to(i.grip().seen(near).origin / near) < 0.05)
		near("%.2f m: ekranda aynı boyda" % height, i._model.scale.x * longest / near, minf(i.view_length(), longest / near), 0.001)
		check("%.2f m: eli eşyaya yetişir, %.2f m" % [height, stage.hand_gap(1)], stage.hand_gap(1) < 0.03 * view.girth + 0.01)

## Kendi gözünden de eski cebe dönülürse eldeki eşya, yenisine uzanılıyor diye büyümez.
func test_own_item_keeps_its_size_while_reaching_for_another() -> void:
	var rig: PlayerRig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	await frames(3)
	var i := stage.find(func(item: GameItem) -> bool: return not item.large and item.size[item.size.max_axis_index()] > item.view_length() * 1.2)
	items.take(1, i)
	await _wait(SETTLE)
	var held := i._model.scale.x
	check("%s elde küçük (%.2f)" % [i.tag, held], held < 0.9)
	var slot := i.slot
	items.take(1, stage.find(func(item: GameItem) -> bool: return not item.large and item != i and item.size != i.size))
	await get_tree().process_frame
	await get_tree().process_frame
	check("yeni eşyaya uzanıyor", view._taking and not i.visible)
	items.select(1, slot)
	await get_tree().process_frame
	check("eski cep açıldı", i.visible)
	near("eldeki eşya bir an bile büyümez", i._model.scale.x, held, 0.001)

## Kendi elindeki hiçbir küçük eşya ekranın altında kaybolmaz, ortasını da kapatmaz.
func test_own_items_stay_in_the_corner() -> void:
	var i := stage.low_item()
	for tag in _small_tags():
		i._show_model(ItemCatalog.make_model(tag, false))
		var size := ItemCatalog.bounds(i._model).size
		i.size = size
		i._grip = ItemGrips.of(tag, size)
		i.shrink_to(i.view_length())
		var seen := i.grip().seen(1.0) * AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5) * i._model.scale.x, size * i._model.scale.x)
		var low := seen.position.y / -seen.get_center().z
		var top := seen.end.y / -seen.get_center().z
		check("%s: altı %.0f derece aşağıda" % [tag, rad_to_deg(-atan(low))], rad_to_deg(-atan(low)) < 40.0)
		check("%s: üstü %.0f derecede" % [tag, rad_to_deg(atan(top))], rad_to_deg(atan(top)) < 14.0)
		check("%s: bakılan yeri kapatmaz" % tag, seen.position.x > 0.04)

## Sapından tutulan eşyanın sapı gerçekten yumruğun içindedir; modeli yeniden çizilince tablo da yenilensin.
func test_grip_table_matches_the_models() -> void:
	var tags := _small_tags()
	for tag: StringName in ItemGrips.TABLE:
		check("%s: oyunda var" % tag, tag in tags)
		var kind: int = ItemGrips.TABLE[tag][0]
		if kind not in [HandGrip.Kind.FIST, HandGrip.Kind.STEM] or tag == &"necklace":
			continue
		var model := ItemCatalog.make_model(tag, false)
		add_child(model)
		var grip := ItemGrips.of(tag, ItemCatalog.bounds(model).size)
		var found := _thickness(model, grip.at)
		model.queue_free()
		check("%s: tutulan yerde sap var" % tag, not found.is_empty())
		if found:
			var half := found[found.size() / 2]
			check("%s: sap %.3f m, tabloda %.3f m" % [tag, half, grip.radius], absf(half - grip.radius) < 0.004 + grip.radius * 0.2)

func _small_tags() -> Array[StringName]:
	var out: Array[StringName] = [&"key", OwnerKey.TAG]
	for list: Array in [LevelLayout.LOOT_VALUES.keys(), HideoutCatalog.TOOLS.keys(), HideoutCatalog.TREASURES.keys()]:
		for tag: StringName in list:
			if tag not in LevelLayout.LARGE and tag not in out:
				out.append(tag)
	return out

## Tutulan yerden sapa dik sekiz yönde modelin yüzeyine uzaklıklar, küçükten büyüğe.
func _thickness(model: Node3D, at: Transform3D) -> Array[float]:
	var faces := PackedVector3Array()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var place := model.global_transform.affine_inverse() * mesh.global_transform
		faces.append_array(place * mesh.mesh.get_faces())
	var out: Array[float] = []
	for k in 8:
		var way := at.basis * Vector3(cos(k * PI / 4.0), 0.0, sin(k * PI / 4.0))
		var least := INF
		for i in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(at.origin, way, faces[i], faces[i + 1], faces[i + 2])
			if hit != null:
				least = minf(least, at.origin.distance_to(hit))
		if least < 0.2:
			out.append(least)
	out.sort()
	return out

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
