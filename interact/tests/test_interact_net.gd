extends TestCase
## Gerçek istemcilerle: eşya, envanter, saklanma, kapı ve zindan her makinede aynı mı?

const BOT := "res://interact/tests/interact_bot.tscn"

var port := 0
var pids: Array[int] = []
var link: NetTestLink
var stage: HeistStage
var hub: Interaction

func before_each() -> void:
	port = randi_range(40001, 60000)
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())
	stage = HeistStage.new()
	stage.name = "Stage"
	get_tree().root.add_child(stage)
	hub = stage.interaction
	Net.host("Host")
	await stage.go_online(true)

func after_each() -> void:
	Net.leave()
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	link.queue_free()
	stage.free()
	Net.transport = EnetTransport.new()
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

## Yeni istemciyi açar, şatosunu kurmasını bekler.
func _join(bot_name: String) -> int:
	var before := Net.players.keys()
	pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			BOT, "--", "--address=127.0.0.1:%d" % port, "--name=" + bot_name]))
	var end := Time.get_ticks_msec() + 20000
	while Net.players.size() == before.size() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	if Net.players.size() == before.size():
		return 0
	var id: int = Net.players.keys().back()
	while Time.get_ticks_msec() < end:
		if await link.ask(id, &"is_ready", [], 2.0):
			await _wait(0.3)
			return id
	return 0

func _same(when: String, id: int) -> void:
	var there: Variant = await link.ask(id, &"report")
	var here := InteractBot.snapshot(stage)
	for part: String in ["items", "doors", "hidden", "jailed", "active"]:
		equal("%s: %s aynı" % [when, part], there[part] if there else null, here[part])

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
	equal("istemcinin envanteri", seen.inventory, [a, [item.tag, &"", &"", &""] as Array[StringName], 0])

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
	check("istemci saklandı", hub.hiding.is_hidden(a) and not body.visible)
	var where: Vector3 = await link.ask(a, &"where")
	check("kendi makinesinde de dolabın içinde", where.distance_to(spot.inside_position()) < 0.05)
	await _same("saklanınca", a)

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
	OS.kill(pids.pop_back())
	var end := Time.get_ticks_msec() + 25000
	while Net.players.has(b) and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	await _wait(0.5)
	equal("kopanın eşyası yere düşer", item.state, GameItem.State.LOOSE)
	await _same("kopunca", a)
