extends InteractNetCase
## Üs, gerçek istemcilerle ve gerçek kurallarla: harcamak, seçmek, alet almak, yola çıkmak, getirileni kullanmak.

func before_each() -> void:
	save_path = "user://test_interact_hideout_%d.json" % OS.get_process_id()
	SaveStore.new(save_path).write({ "day": 3, "run_total": 0, "best_day": 3, "hideout": { "money": 1000, "treasures": ["invitation"] } })
	await super()

func after_each() -> void:
	super()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func _agree(when: String, id: int, expected: Array) -> void:
	equal("%s: host" % when, InteractBot.hideout_of(stage), expected)
	equal("%s: istemci" % when, await link.ask(id, &"hideout"), expected)

## İstemci, yanına konduğu şeye E ile dokunur.
func _touch(id: int, key: StringName) -> void:
	var thing := hub.thing(key)
	check("%s yanında yer yok" % key, await stage.stand_by(stage.spawner.bodies[id], thing.global_position + Vector3.UP * (0.6 if thing is SeatPiece else 0.15), 0.5, 1.6))
	await link.ask(id, &"interact", [key])
	await _wait(0.2)

## Atış çizgisinin arkasında, ortaya bakar.
func _throw_from() -> Vector3:
	var board := hub.darts.global_transform
	return Vector3(0.0, 0.08, 0.0) + (board * Vector3(0.0, 0.0, 2.6)) * Vector3(1.0, 0.0, 1.0)

func test_from_the_hideout_to_the_castle() -> void:
	var ahead := -hub.darts.global_basis.z
	stage.spawner.bodies[1].teleport(_throw_from())
	await _wait(0.2)
	hub.request_interact(1, &"dart")
	hub.request_use(1, ahead)
	var a := await _join("Ada")
	check("istemci üsse girdi", a != 0)
	if a == 0:
		return
	var first := InteractBot.darts_in(stage)
	check("host attı: %s" % [first], first[0] == 1 and first[1] > 0 and first[3].size() == 1)
	equal("gelen duvardaki oku görür", await link.ask(a, &"darts"), first)
	await _agree("girince", a, [0, 1000, 3, {}, [&"", &"", &"", &"", &""]])
	await _touch(a, &"map:1")
	await _touch(a, &"map:5")   # daha açılmadı
	await _touch(a, &"bench:1")
	for key: StringName in [&"rack:1", &"rack:4", &"rack:2"]:   # iki yer var
		await _touch(a, key)
	await _agree("istemci seçip alınca", a, [0, 600, 1, { &"felt_soles": 1 }, [&"milk", &"cloth", &"", &"", &""]])
	await _touch(a, &"packed:1")
	await _agree("geri koyunca", a, [0, 660, 1, { &"felt_soles": 1 }, [&"milk", &"", &"", &"", &""]])
	await _touch(a, &"rack:2")

	# Masada: ikisi de oturur, istemci kalkar, host otururken yola çıkılır.
	await _touch(a, &"seat:1")
	hub.seats.sit(1, 3)
	await _wait(0.4)
	for id: int in [a, 1]:
		var seen := [1 if id == a else 3, true]
		equal("%d oturuyor: host" % id, InteractBot.seat_in(stage, id), seen)
		equal("%d oturuyor: istemci" % id, await link.ask(a, &"seat_of", [id]), seen)
	await link.ask(a, &"interact", [&"seat:1"])
	await _wait(0.4)
	equal("istemci kalktı", [InteractBot.seat_in(stage, a), await link.ask(a, &"seat_of", [a])], [[-1, false], [-1, false]])

	# Dart: istemci atar, ok iki makinede de aynı yere saplanır.
	Net.movement.teleport(a, _throw_from())
	await _wait(0.4)
	await link.ask(a, &"interact", [&"dart"])
	await _wait(0.2)
	await link.ask(a, &"use", [ahead])
	await _wait(0.8)
	var thrown := InteractBot.darts_in(stage)
	check("istemci attı: %s" % [thrown], thrown[0] == a and thrown[1] > 0 and thrown[3].size() == 1)
	equal("ok aynı yerde", await link.ask(a, &"darts"), thrown)

	var door := hub.thing(&"van_door")
	Net.movement.teleport(a, door.global_transform * Vector3(0.0, 0.05, 0.9))
	await _wait(0.4)
	await link.ask(a, &"interact", [&"van_door"])
	var end := Time.get_ticks_msec() + 20000
	while stage.rules.state.phase != EventBus.Phase.HEIST and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	equal("herkes yolda, sonra şatoda", stage.rules.state.phase, EventBus.Phase.HEIST)
	await _wait(0.5)
	equal("oturan da kalktı", [InteractBot.seat_in(stage, 1), await link.ask(a, &"seat_of", [1])], [[-1, false], [-1, false]])
	await _agree("şatoda", a, [1, 620, 1, { &"felt_soles": 1 }, [&"milk", &"corn"]])

	# Davetiye zaten bizde, harita daha değil: ikisi de iki makinede aynı.
	equal("davetiye şatoda yok", stage.treasure(&"invitation").state, GameItem.State.USED)
	var map := stage.treasure(&"pirate_map")
	var found: Array[StringName] = []
	EventBus.hideout_treasure_secured.connect(func(tag: StringName) -> void: found.append(tag))
	Net.movement.teleport(a, map.grab_point() + Vector3(0.0, 0.05 - map.grab_point().y, 0.7))
	await _wait(0.4)
	await link.ask(a, &"interact", [stage.key_of(map)])
	await _wait(0.2)
	equal("istemci haritayı aldı", [map.state, map.holder], [GameItem.State.HELD, a])
	Net.movement.teleport(a, hub.thing(&"van_door").global_transform * Vector3(0.0, 0.05, 0.9))
	await _wait(0.4)
	await link.ask(a, &"interact", [&"van_door"])
	await _wait(0.2)
	equal("istemci arabaya koydu", [map.state, found], [GameItem.State.SECURED, [&"pirate_map"] as Array[StringName]])
	await _same("özel eşyalar", a)

	var milk := hub.items.item(ItemWorld.PACKED)
	Net.movement.teleport(a, door_side(milk))
	await _wait(0.4)
	await link.ask(a, &"interact", [stage.key_of(milk)])
	await _wait(0.2)
	equal("istemci sütü aldı", [milk.state, milk.holder], [GameItem.State.HELD, a])
	await link.ask(a, &"use", [Vector3.FORWARD])
	await _wait(0.2)
	equal("koyunca üsten gitti", stage.rules.state.hideout.tools, [&"corn"] as Array[StringName])

	# Süt kullanıldıktan sonra gelen de mısırı aynı numarayla görür.
	var b := await _join("Bora")
	check("üçüncü girdi", b != 0)
	if b == 0:
		return
	await _agree("sonradan gelen", b, [1, 620, 1, { &"felt_soles": 1 }, [&"milk", &"corn"]])
	await _same("sonradan gelen", b)

## Kamyonetin yanında, eşyanın önünde.
func door_side(item: GameItem) -> Vector3:
	var door := get_tree().get_first_node_in_group(&"level_driver_door") as Node3D
	var at := door.to_local(item.global_position)
	return door.global_transform * Vector3(at.x, 0.05, at.z + 0.8)
