extends TestCase
## Cüceler (0,50 m) ve dev (7,25 m): uzanma, nişan, bırakma, kapı, zindan, saklanma. Kişi sayısıyla yer değiştiren raflar.

var stage: HeistStage
var me: PlayerBody
var friend: PlayerBody

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await frames(5)

func _grow(body: PlayerBody, height: float) -> void:
	stage.set_height(body, height)
	await _until(func() -> bool: return absf(body.body_height - height) < 0.01)

func _until(done: Callable, limit := 240) -> bool:
	for i in limit:
		if done.call():
			return true
		await frames(1)
	return done.call()

## Açık havada, önümdeki boş yer.
func _ahead(distance: float) -> Vector3:
	return me.global_position + InteractRules.forward(me) * distance

func _best(body: PlayerBody, at: Vector3) -> Array:
	var eye := body.global_position + Vector3.UP * body.eye_height()
	return stage.interaction.input.best_offer(body, eye, at - eye)

func test_giant_lifts_things_off_the_ground() -> void:
	var loot := stage.low_item()
	stage.interaction.items.take(1, loot)
	await frames(2)
	stage.interaction.request_drop(1)
	await frames(30)
	await _grow(me, Tuning.HEIGHT_MAX)
	near("dev açık havada tam boyunda", me.body_height, Tuning.HEIGHT_MAX, 0.02)
	var best := _best(me, loot.global_position)
	equal("yerdeki eşya nişanda", best[0], stage.key_of(loot))
	equal("engel yok", (best[1] as InteractOffer).blocker, &"")
	best = _best(me, loot.global_position + Vector3(0.65, 0.0, 0.0))
	equal("tepeden biraz ıskalasa da nişanda", best[0], stage.key_of(loot))
	stage.interaction.request_interact(1, stage.key_of(loot))
	await frames(2)
	equal("aldı", loot.holder, 1)

func test_giant_hands_a_fragile_thing_down() -> void:
	var loot := stage.fragile_item()
	stage.interaction.items.take(1, loot)
	await _grow(me, Tuning.HEIGHT_MAX)
	var before := loot.value
	stage.interaction.request_drop(1)
	await frames(60)
	equal("usulca bırakınca kırılmaz", loot.value, before)
	check("yerde: %.2f" % loot.global_position.y, loot.global_position.y < me.global_position.y + 0.3)
	await _grow(friend, Tuning.HEIGHT_MIN)
	equal("cüce yerden alır", await stage.grab(friend, loot), &"")
	equal("cücede", loot.holder, 2)

func test_giant_puts_it_down_onto_a_waiting_dwarf() -> void:
	var loot := stage.fragile_item()
	stage.interaction.items.take(1, loot)
	await _grow(friend, Tuning.HEIGHT_MIN)
	await _grow(me, Tuning.HEIGHT_MAX)
	friend.teleport(_ahead(0.38 + loot.half_width() + 0.1))
	await frames(5)
	var before := loot.value
	stage.interaction.request_drop(1)
	await frames(60)
	equal("önünde bekleyen cüce varken de kırılmaz", loot.value, before)
	check("eşya uzağa fırlamadı", InteractRules.flat_distance(loot.global_position, me.global_position) < 2.5)

func test_dropping_from_a_giants_hand_breaks_it() -> void:
	var loot := stage.fragile_item()
	stage.interaction.items.take(1, loot)
	await _grow(me, Tuning.HEIGHT_MAX)
	var before := loot.value
	EventBus.drop_forced.emit(1)
	check("yüksekten düşen kırılır", await _until(func() -> bool: return loot.value < before))

func test_dwarf_throws_from_above_the_floor() -> void:
	await _grow(me, Tuning.HEIGHT_MIN)
	for loot: GameItem in [stage.low_item(), stage.large_item()]:
		stage.interaction.items.take(1, loot)
		await frames(2)
		stage.interaction.request_use(1, InteractRules.forward(me))
		await frames(60)
		check("%s yerin üstünde kaldı: %.2f" % [loot.tag, loot.global_position.y], loot.global_position.y > me.global_position.y - 0.1)

func test_dwarf_is_told_how_much_is_missing() -> void:
	await _grow(me, Tuning.HEIGHT_MIN)
	var loot := stage.find(func(i: GameItem) -> bool: return i.value > 0 and i.marker.needed_height() > 0.6 and i.marker.needed_height() < 1.5)
	check("yanında yer var", await stage.stand_by(me, loot.grab_point()))
	var o := stage.offer_for(me, stage.key_of(loot))
	equal("uzanamaz", o.blocker, InteractOffer.TOO_HIGH)
	near("gereken boy", o.needed_height, loot.marker.needed_height(), 0.06)

func test_dwarf_opens_doors_and_frees_a_friend() -> void:
	await _grow(me, Tuning.HEIGHT_MIN)
	var door := _plain_door()
	me.teleport(door.global_transform * Vector3(0.0, 0.05, 1.0))
	await frames(3)
	var best := _best(me, door.global_position + Vector3.UP * 1.2)
	equal("kapı nişanda", best[0], door.key)
	stage.interaction.request_interact(1, door.key)
	await frames(2)
	equal("kapı açıldı", door.state, Door.OPEN)
	EventBus.player_caught.emit(2)
	await frames(5)
	var cell := stage.interaction.jail.door
	me.teleport(cell.global_transform * Vector3(0.0, 0.05, 1.0))
	if me.global_position.distance_to(friend.global_position) < 1.5:
		me.teleport(cell.global_transform * Vector3(0.0, 0.05, -1.0))
	await frames(3)
	equal("zindan kapısı nişanda", _best(me, cell.global_position + Vector3.UP * 1.2)[0], cell.key)
	stage.interaction.request_interact(1, cell.key)
	await frames(2)
	check("arkadaşı kurtuldu", not stage.interaction.jail.has(2))

func _plain_door() -> Door:
	for m in stage.level.markers(LevelMarker.Kind.DOOR):
		var door := stage.interaction.thing(StringName("door:%d" % m.id)) as Door
		if door and not door is CellDoor and not door is LockedDoor and door.by_hand:
			return door
	return null

func test_dwarf_fits_every_hiding_place() -> void:
	await _grow(me, Tuning.HEIGHT_MIN)
	for tag: StringName in [&"chest", &"bed", &"wardrobe", &"curtain"]:
		var spot := stage.spot(tag)
		if spot == null:
			continue
		var depth: float = spot.style().depth
		check("%s önünde yer var" % tag, await stage.stand_by(me, spot.global_transform * Vector3(0.0, 0.5, depth + 0.1), 0.3, 1.0))
		var was := me.global_position
		equal("%s nişanda" % tag, _best(me, spot.global_transform * Vector3(0.0, spot.style().aim, depth * 0.5))[0], spot.key)
		stage.interaction.request_interact(1, spot.key)
		await frames(2)
		check("%s içinde" % tag, stage.interaction.hiding.is_hidden(1))
		stage.interaction.request_interact(1, spot.key)
		await frames(5)
		check("%s içinden çıktı" % tag, not stage.interaction.hiding.is_hidden(1) and me.global_position.distance_to(was) < 0.3)

func test_giant_leaves_the_curtain_unharmed() -> void:
	var spot := stage.spot(&"curtain")
	check("önünde yer var", await stage.stand_by(me, spot.global_transform * Vector3(0.0, 0.5, 0.28), 0.4, 1.0))
	stage.set_height(me, Tuning.HEIGHT_MAX)
	await frames(120)
	check("dev oldu: %.2f" % me.body_height, me.body_height > 3.0)
	equal("nişanda", _best(me, spot.global_transform * Vector3(0.0, 1.3, 0.1))[0], spot.key)
	stage.interaction.request_interact(1, spot.key)
	await frames(2)
	check("perdenin arkasında", stage.interaction.hiding.is_hidden(1))
	stage.interaction.request_interact(1, spot.key)
	await frames(120)
	check("çıktı ve yerde: %s" % me.global_position, me.is_on_floor() and me.global_position.y < 0.3)

func test_untouched_loot_follows_its_shelf() -> void:
	var items := stage.interaction.items.all().filter(func(i: GameItem) -> bool: return i.value > 0)
	# En yüksekteki iki eşya: biri alınır, biri alınıp bırakılır.
	items.sort_custom(func(a: GameItem, b: GameItem) -> bool: return a.marker.needed_height() > b.marker.needed_height())
	var taken: GameItem = items[0]
	var dropped: GameItem = items[1]
	var high: GameItem = items[2]
	var was := high.marker.needed_height()
	check("en az üç eşya boy ister", was > Tuning.HEIGHT_BASE)
	stage.interaction.items.take(1, taken)
	stage.interaction.items.take(2, dropped)
	await frames(2)
	stage.interaction.request_drop(2)
	await frames(60)
	var lay := dropped.global_position
	EventBus.crew_size_changed.emit(5)
	await frames(10)
	check("beş kişide raf yükseldi: %.2f, önce %.2f" % [high.marker.needed_height(), was], high.marker.needed_height() > was + 0.5)
	for i: GameItem in items.slice(2):
		check("%s noktasında" % i.name, i.grab_point().distance_to(i.marker.global_position) < 0.01)
		equal("%s yerinde duruyor" % i.name, i.state, GameItem.State.RESTING)
	equal("alınan elde kalır", taken.state, GameItem.State.HELD)
	check("bırakılan yerinden oynamaz", dropped.global_position.distance_to(lay) < 0.05)
	check("yanında yer var", await stage.stand_by(me, high.grab_point(), 0.6, 1.3, high.marker.floor_y))
	var o := stage.offer_for(me, stage.key_of(high))
	equal("normal boy yetmez", o.blocker, InteractOffer.TOO_HIGH)
	near("ipucu yeni boyu söyler", o.needed_height, high.marker.needed_height(), 0.06)
	EventBus.crew_size_changed.emit(2)
	await frames(10)
	near("iki kişide eski yerine iner", high.marker.needed_height(), was, 0.01)
	check("eşya da iner", high.grab_point().distance_to(high.marker.global_position) < 0.01)
