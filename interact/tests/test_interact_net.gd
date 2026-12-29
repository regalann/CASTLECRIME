extends InteractNetCase
## Gerçek istemcilerle: eşya, envanter, saklanma, kapı ve zindan her makinede aynı mı?

func test_two_machines_agree() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	var body := stage.spawner.bodies[a]
	var item := stage.low_item()
	check("eşyanın yanında yer yok", await stage.stand_by(body, item.grab_point()))
	# Lobide hiçbir şey alınmaz.
	await link.ask(a, &"interact", [stage.key_of(item)])
	await _wait(0.2)
	equal("lobide alınmaz", item.state, GameItem.State.RESTING)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await link.ask(a, &"interact", [stage.key_of(item)])
	await _wait(0.3)
	equal("istemci aldı", [item.state, item.holder], [GameItem.State.HELD, a])
	await _same("alınca", a)
	var seen: Dictionary = await link.ask(a, &"report")
	equal("istemcinin envanteri", seen.inventory, [a, [item.tag, &"", &"", &"", &"", &""] as Array[StringName], 0])
	await _wait(0.7)  # el uzanır, eşya avucuna gelir
	await _in_hand("istemcinin eşyası", a, a)

	# Uzaktaki eşya istense de verilmez; yüksekteki boy ister.
	var far := stage.low_item()
	await link.ask(a, &"interact", [stage.key_of(far)])
	var high := stage.high_item()
	await stage.stand_by(body, high.grab_point())
	await link.ask(a, &"interact", [stage.key_of(high)])
	await _wait(0.3)
	equal("uzaktaki alınmaz", far.state, GameItem.State.RESTING)
	equal("yüksekteki alınmaz", high.state, GameItem.State.RESTING)

	# Kapı ve saklanma.
	var door_marker: LevelMarker = stage.level.markers(LevelMarker.Kind.DOOR).filter(
			func(m: LevelMarker) -> bool: return m.tag == &"door")[0]
	Net.movement.teleport(a, door_marker.global_position + door_marker.global_basis.z * 1.0)
	await _wait(0.3)
	await link.ask(a, &"interact", [StringName("door:%d" % door_marker.id)])
	await _wait(0.2)
	await _same("kapı açılınca", a)
	var spot := stage.spot(&"wardrobe")
	await stage.stand_by(body, spot.global_transform * Vector3(0, 0.5, 0.55), 0.4, 1.0)
	await link.ask(a, &"interact", [spot.key])
	await _wait(0.3)
	check("istemci saklandı", hub.hiding.is_hidden(a) and body.collision_layer == 0)
	var where: Vector3 = await link.ask(a, &"where")
	check("kendi makinesinde de dolabın içinde", where.distance_to(spot.inside_position()) < 0.05)
	await _same("saklanınca", a)
	for pose: int in [HideSpot.HOLDING, HideSpot.AJAR]:
		await link.ask(a, &"hide_pose", [pose])
		await _wait(0.3)
		equal("istemcinin isteği host'ta", spot.state, pose)
		equal("istemcide", await link.ask(a, &"state_of", [spot.key]), pose)
	await link.ask(a, &"hide_pose", [0])
	# Sahip kapağı açtıktan hemen sonra yola çıkmış olan tuş da sayılır.
	EventBus.hide_spot_checked.emit(spot.spot_id, HideSpot.HANDLE)
	await _wait(0.3)
	EventBus.hide_spot_checked.emit(spot.spot_id, HideSpot.OPENED)
	await link.ask(a, &"interact", [spot.key])
	await _wait(0.2)
	check("istemci kapağı çarpıp çıktı", not hub.hiding.is_hidden(a) and spot.state == HideSpot.SLAMMED)
	await _same("çarpınca", a)
	await _wait(1.0)
	await stage.stand_by(body, spot.global_transform * Vector3(0, 0.5, 0.55), 0.4, 1.0)
	await link.ask(a, &"interact", [spot.key])
	await _wait(0.3)
	check("yeniden saklandı", hub.hiding.is_hidden(a))

	# Soygunun ortasında katılan her şeyi son hâliyle görür.
	var mine := stage.low_item()
	hub.items.take(1, mine)
	hub.items.select(1, 2)
	var sold := stage.low_item()
	hub.items.secure(sold)
	var b := await _join("Bora")
	check("üçüncü girdi", b != 0)
	if b == 0:
		return
	await _same("sonradan katılan", b)

	# Yakalanınca eşya düşer, oyuncu kendi makinesinde de hücreye gider.
	EventBus.player_caught.emit(a)
	await _wait(1.5)
	where = await link.ask(a, &"where")
	var cell := stage.level.markers(LevelMarker.Kind.CELL)[0]
	check("hücrede: %s" % where, where.distance_to(cell.global_position) < 1.5)
	equal("eşyası düştü", item.state, GameItem.State.LOOSE)
	for id: int in [a, b]:
		await _same("yakalanınca %d" % id, id)
		var there: Vector3 = await link.ask(id, &"place_of", [item.item_id])
		check("%d düşen eşyayı aynı yerde görüyor (%.2f m)" % [id, there.distance_to(item.global_position)],
				there.distance_to(item.global_position) < 0.05)

	# İstemci alıp fırlatır, sonra oyundan düşer.
	Net.movement.teleport(b, item.global_position + Vector3(0.5, 0.0, 0.0))
	await _wait(0.4)
	await link.ask(b, &"interact", [stage.key_of(item)])
	await _wait(0.3)
	equal("öbür istemci yerden aldı", item.holder, b)
	await _wait(0.7)
	await _in_hand("öbür istemcinin eşyası", b, a)
	NetTestLink.settle(b)
	OS.kill(pids.pop_back())
	var end := Time.get_ticks_msec() + 25000
	while Net.players.has(b) and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	await _wait(0.5)
	equal("kopanın eşyası yere düşer", item.state, GameItem.State.LOOSE)
	await _same("kopunca", a)

## Eşya hem burada hem watcher'ın makinesinde, tutanın avucunda görünür.
func _in_hand(what: String, holder: int, watcher: int) -> void:
	var there: Variant = await link.ask(watcher, &"hand_gap", [holder])
	for gap: Variant in [stage.hand_gap(holder), there]:
		check("%s elinde değil: %s m" % [what, gap], gap is float and gap < 0.1)
