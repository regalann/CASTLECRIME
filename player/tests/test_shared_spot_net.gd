extends InteractNetCase
## Çalıştırma: tests/run.sh test_shared_spot_net
## Gerçek istemciyle: dolaptan arkadaşının durduğu yere çıkan oyuncuyu host geri çekiyor mu?

var corrections: Array[int] = []

func test_stepping_out_onto_a_friend() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	Net.movement.teleported.connect(func(id: int, _at: Vector3) -> void: corrections.append(id))
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	var s := stage.spot(&"wardrobe")
	for inside: int in [a, 1]:
		var outside: int = 1 if inside == a else a
		var who := "istemci" if inside == a else "host"
		await _put(outside, s.global_transform * Vector3(0.0, 0.05, 3.0))
		var spot := s.doorstep(InteractRules.radius_of(stage.spawner.bodies[inside]))
		await _put(inside, spot)
		await _hide(inside, a, s.key)
		check("%s saklandı" % who, hub.hiding.is_hidden(inside))
		await _put(outside, spot)
		corrections.clear()
		await _hide(inside, a, s.key)
		check("%s çıktı" % who, not hub.hiding.is_hidden(inside))
		await _wait(1.5)
		equal("%s çıkınca host yalnızca onu yerine koydu, kimseyi geri çekmedi" % who, corrections, [inside])
		var bodies := stage.spawner.bodies
		var gap := InteractRules.flat_distance(bodies[1].global_position, bodies[a].global_position)
		check("%s çıkınca ayrıldılar: %.2f m" % [who, gap], gap > 0.58 and gap < 1.0)
		var there: Vector3 = await link.ask(a, &"where")
		check("iki makinede aynı yerde", there.distance_to(bodies[a].global_position) < 0.1)

func _put(peer_id: int, at: Vector3) -> void:
	Net.movement.teleport(peer_id, at)
	await _wait(0.5)

func _hide(peer_id: int, client: int, key: StringName) -> void:
	if peer_id == client:
		await link.ask(client, &"interact", [key])
	else:
		hub.request_interact(peer_id, key)
	await _wait(0.4)
