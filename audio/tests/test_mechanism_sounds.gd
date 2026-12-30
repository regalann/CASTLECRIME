extends TestCase
## Gerçek düzenekler (interact/): kollar, kilitli kapılar, guguklu saat, vitrin, örtü ve sis. Kullanılınca
## doğru ses, doğru yerden çalıyor mu?

var stage: HeistStage
var creatures: Creatures
var me: PlayerBody
var sfx: Sfx
var heard: Array[Array] = []        # [ses, yer]

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	var audio: GameAudio = preload("res://audio/game_audio.tscn").instantiate()
	add_child(audio)
	sfx = audio.get_node("%Sfx")
	sfx.played.connect(func(cue: StringName, at: Vector3, _volume: float, _pitch: float) -> void: heard.append([cue, at]))

func after_each() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	for child in get_children():
		child.queue_free()
	await frames(3)

func _first_day(tag: StringName) -> int:
	return range(1, 11).filter(func(day: int) -> bool: return tag in Castles.obstacles(day))[0]

## Canlılar kurulur ama karar vermez.
func _open(day: int) -> void:
	await stage.open(CastleList.scene_for_day(day), day)
	creatures = Creatures.new()
	stage.add_child(creatures)
	creatures.set_physics_process(false)
	creatures.setup(stage.level)
	creatures.active = true
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	me.add_child((load("res://gameplay/player_rig.tscn") as PackedScene).instantiate())
	await frames(5)
	heard.clear()

func _hazards(tag: StringName) -> Array[LevelMarker]:
	return stage.level.tagged(LevelMarker.Kind.HAZARD, tag)

func _part(tag: StringName) -> HighSwitch:
	return stage.interaction.thing(StringName("switch:%d" % stage.level.tagged(LevelMarker.Kind.SWITCH, tag)[0].id)) as HighSwitch

func _locked(tag: StringName) -> LockedDoor:
	for m in stage.level.markers(LevelMarker.Kind.DOOR):
		var door := stage.interaction.thing(StringName("door:%d" % m.id)) as LockedDoor
		if door and door.lock.tag == tag:
			return door
	return null

func _heard(cue: StringName, at: Vector3, within := 2.5) -> bool:
	return heard.any(func(h: Array) -> bool: return h[0] == cue and h[1].distance_to(at) < within)

func _count(cue: StringName) -> int:
	return heard.filter(func(h: Array) -> bool: return h[0] == cue).size()

func _loop(cue: StringName) -> SoundLoop:
	for node in sfx.get_children():
		if node is SoundLoop and node.cue == cue and not node.is_ending():
			return node
	return null

func _stand(node: Node3D, at: Vector3) -> void:
	me.teleport(node.global_transform * at)
	await frames(5)
	await process_frames()   # kapı parolayı _process içinde sorar

func _speak(height: float, seconds: float) -> void:
	stage.set_height(me, height)
	for i in ceili(seconds * 4.0):
		EventBus.noise_made.emit(me.global_position, 3.0, EventBus.NoiseKind.VOICE, me.peer_id)
		await frames(15)

func test_every_lever_clanks_when_pulled() -> void:
	for tag: StringName in [&"geese", &"ghost", &"fog", &"soldiers"]:
		await _open(_first_day(tag))
		var part := _part(tag)
		heard.clear()
		part.perform(1)
		await frames(2)
		check("%s: kol sesi" % tag, _heard(&"obstacle/lever", part.global_position))
		equal("%s: bir kez" % tag, _count(&"obstacle/lever"), 1)
		me.free()
		creatures.free()

func test_cuckoo_clock_whirrs_calls_and_can_be_held_shut() -> void:
	await _open(3)
	var clock := _part(&"cuckoo") as Cuckoo
	clock.become(Cuckoo.WARNING)
	check("kurulur", _heard(&"cuckoo/whirr", clock.global_position))
	clock._left = 0.0
	await process_frames(2)
	check("öter", _heard(&"cuckoo/call", clock.global_position))
	clock.perform(1)
	check("kapağı kapanır", _heard(&"cuckoo/shut", clock.global_position))
	clock.release(1)

func test_voice_door_asks_refuses_and_opens() -> void:
	await _open(5)
	var door := _locked(&"voice_door")
	await _stand(door, Vector3(0.0, 0.05, 1.1))
	check("parolayı sorar", _heard(&"voice_door/ask", door.global_position))
	await _speak(Tuning.HEIGHT_BASE, 3.0)
	check("yanlış sesi geri çevirir", _heard(&"voice_door/refuse", door.global_position))
	check("daha açılmadı", _count(&"voice_door/open") == 0)
	await _speak(CastleTuning.DEEP_VOICE, 3.5)
	check("doğru sese açılır", _heard(&"voice_door/open", door.global_position))
	equal("bir kez açılır", _count(&"voice_door/open"), 1)
	equal("bir kez sorar", _count(&"voice_door/ask"), 1)

func test_height_gate_speaks_while_measuring() -> void:
	await _open(8)
	var gate := _locked(&"height_gate") as HeightGate
	await _stand(gate, Vector3(0.0, 0.05, 1.1))
	await frames(80)
	check("ölçer", _heard(&"height_gate/measure", gate.global_position))
	check("yanlış boy", _heard(&"height_gate/wrong", gate.global_position))
	stage.set_height(me, gate.wanted)
	await frames(120)
	check("doğru boy", _heard(&"height_gate/right", gate.global_position))
	var said := heard.filter(func(h: Array) -> bool: return h[0].begins_with("height_gate/")).size()
	check("3 saniyede %d söz" % said, said <= 6)

func test_glass_rings_then_cracks() -> void:
	await _open(5)
	var marker := _hazards(&"glass")[0]
	var glass := stage.interaction.thing(StringName("glass:%d" % marker.id)) as GlassCase
	await stage.stand_by(me, glass.global_transform * Vector3(0, 0.3, 0.5), 0.3, 0.8)
	await _speak(CastleTuning.THIN_VOICE, 1.0)
	check("çınlar", _loop(&"glass/ring") != null)
	await _speak(CastleTuning.THIN_VOICE, 2.0)
	check("çatlar", _heard(&"glass/crack", glass.global_position))
	await process_frames(2)
	equal("çınlama biter", _loop(&"glass/ring"), null)

func test_cloth_rustles_over_portrait_and_parrot() -> void:
	for tag: StringName in [&"portrait", &"parrot"]:
		await _open(_first_day(tag))
		var cover: HighSwitch = _part(tag) if tag == &"parrot" \
				else stage.interaction.thing(StringName("cover:%d" % _hazards(tag)[0].id))
		stage.interaction.items.take(1, stage.tool(&"cloth"))
		heard.clear()
		cover.perform(1)
		await frames(5)
		check("%s: örtü hışırdar" % tag, _heard(&"hide/curtain", cover.global_position, 4.0))
		heard.clear()
		cover.perform(1)
		await frames(3)
		equal("%s: geri alınca eşya sesi" % tag, _count(&"item/pick_soft"), 1)
		me.free()
		creatures.free()

func test_fog_stops_hissing_while_it_is_cleared() -> void:
	await _open(9)
	var fogs := _hazards(&"fog")
	me.teleport(fogs[0].global_position)
	await process_frames(2)
	check("sis tıslar", _loop(&"fog/hiss") != null)
	for fog in fogs:
		EventBus.obstacle_state_changed.emit(fog.id, &"fog", 1)
	await process_frames(2)
	equal("dağılınca susar", _loop(&"fog/hiss"), null)
	EventBus.obstacle_state_changed.emit(fogs[0].id, &"fog", 0)
	await process_frames(2)
	check("dönünce yine tıslar", _loop(&"fog/hiss") != null)

## Yan yana duran engellerde de gürültü, onu çıkaranın sesiyle duyulur. On şatonun hepsi denenir.
func test_noises_in_every_castle_come_from_their_own_obstacle() -> void:
	for day in range(1, 11):
		await _open(day)
		for node: Node3D in get_tree().get_nodes_in_group(ObstacleSounds.GROUP) + get_tree().get_nodes_in_group(&"level_hazard"):
			var tag: StringName = node.get(&"tag") if node.get(&"tag") else &""
			if not ObstacleSounds.NOISES.has(tag) or not tag in Castles.obstacles(day):
				continue
			if node is LevelMarker and tag not in [&"cuckoo", &"glass", &"fog"]:
				continue   # gürültüyü canlısı çıkarır
			(sfx.get_node(^"../Obstacles") as ObstacleSounds)._quiet.clear()
			heard.clear()
			EventBus.noise_made.emit(node.global_position, 3.0, EventBus.NoiseKind.OBSTACLE, 1 if tag == &"fog" else 0)
			var cues := heard.map(func(h: Array) -> StringName: return h[0])
			check("%d. gün %s: %s" % [day, tag, cues], ObstacleSounds.NOISES[tag] in cues)
		me.free()
		creatures.free()
