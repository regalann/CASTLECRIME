extends TestCase
## 4-10. şatoların düzenekleri. Canlıların yerine basit düğümler geçer.

class FakeCreature:
	extends Node3D
	var obstacle_id := 5
	var member_id := 2
	func can_pull_key(at: Vector3) -> bool:
		return at.distance_to(global_position) < 1.5

var stage: HeistStage
var me: PlayerBody
var friend: PlayerBody
var _log: Array = []

func before_each() -> void:
	_log.clear()
	stage = HeistStage.new()
	add_child(stage)
	for name: StringName in [&"switch_changed", &"obstacle_state_changed", &"castle_cycle_hold_requested", &"key_pulled", &"player_released"]:
		EventBus.connect(name, _record.bind(name))

func after_each() -> void:
	for name: StringName in [&"switch_changed", &"obstacle_state_changed", &"castle_cycle_hold_requested", &"key_pulled", &"player_released"]:
		EventBus.disconnect(name, _record)

func _record(...args: Array) -> void:
	_log.append([args.pop_back()] + args)

func _seen(name: StringName) -> Array:
	return _log.filter(func(e: Array) -> bool: return e[0] == name).map(func(e: Array) -> Array: return e.slice(1))

func _open(day: int) -> void:
	await stage.open("res://levels/castles/castle_%02d.tscn" % day, day)
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await frames(5)

func _thing(kind: String, marker: LevelMarker) -> Interactable:
	return stage.interaction.thing(StringName("%s:%d" % [kind, marker.id]))

func _switches(tag: StringName) -> Array[LevelMarker]:
	return stage.level.tagged(LevelMarker.Kind.SWITCH, tag)

func _hazards(tag: StringName) -> Array[LevelMarker]:
	return stage.level.tagged(LevelMarker.Kind.HAZARD, tag)

func _tall(body: PlayerBody, height := CastleTuning.TALL) -> void:
	stage.set_height(body, height)
	await frames(60)

func _use(body: PlayerBody, part: Interactable) -> void:
	stage.interaction.request_interact(body.peer_id, part.key)
	await frames(2)

func _speak(body: PlayerBody, seconds: float, loudness := 3.0) -> void:
	for i in ceili(seconds * 4.0):
		EventBus.noise_made.emit(body.global_position, loudness, EventBus.NoiseKind.VOICE, body.peer_id)
		await frames(15)

func _locked(tag: StringName, index := 0) -> LockedDoor:
	var hazard := _hazards(tag)[index]
	for m in stage.level.markers(LevelMarker.Kind.DOOR):
		var door := _thing("door", m) as LockedDoor
		if door and door.lock == hazard:
			return door
	return null

func _before(door: Door, body: PlayerBody, at := Vector3(0.0, 0.05, 1.1)) -> void:
	body.teleport(door.global_transform * at)
	body.rotation.y = door.global_rotation.y if at.z > 0.0 else door.global_rotation.y + PI
	await frames(5)

func _obstacle_noise() -> Array:
	return stage.seen(&"noise_made").filter(func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.OBSTACLE)

## Bütün şatolardaki her kol, örtü ve vitrin kurulur; altında durulur, uzun birine açıktır.
func test_every_mechanism_can_be_reached() -> void:
	for day in range(4, 11):
		await _open(day)
		await _tall(me)
		var parts: Array = []
		for m in stage.level.markers(LevelMarker.Kind.SWITCH):
			parts.append([_thing("switch", m), m])
		for m in _hazards(&"portrait"):
			parts.append([_thing("cover", m), m])
		for p: Array in parts:
			var name := "%d. şato %s (%s)" % [day, p[1].tag, p[1].room]
			var part := p[0] as HighSwitch
			check(name + " kurulmadı", part != null)
			if part == null:
				continue
			check(name + " altında yer yok", await stage.stand_by(me, part.grip(), 0.3, 1.2))
			var o := part.offer(me)
			check("%s: %s" % [name, o.blocker if o else &"öneri yok"], o != null and o.blocker in [&"", InteractOffer.NEEDS_CLOTH])
		for m in _hazards(&"voice_door") + _hazards(&"height_gate"):
			check("%d. şato %s kapısı yok" % [day, m.room], range(4).any(
					func(i: int) -> bool: return i < _hazards(m.tag).size() and _locked(m.tag, i) != null))
		me.free()
		friend.free()

## Odanın köşesindeki kapının kanadı, açılınca yan duvara paralel durur; içine girmez.
func test_open_leaves_stay_out_of_the_walls() -> void:
	for day: int in [6, 7]:
		await _open(day)
		var space := stage.get_world_3d().direct_space_state
		var query := PhysicsPointQueryParameters3D.new()
		query.collision_mask = BodyTuning.LAYER_WORLD
		for marker in stage.level.markers(LevelMarker.Kind.DOOR):
			var door := _thing("door", marker) as Door
			if door == null:
				continue
			door.start_open()
			for hinge in door._hinges:
				var width: float = door.opening.x / door._leaf_count() * hinge.get_meta(&"side")
				for part: float in [0.5, 0.7, 0.95]:
					query.position = hinge.global_transform * Vector3(width * part, 1.5, 0.0)
					check("%d. şato, %s: kanat duvarın içinde" % [day, door.name], space.intersect_point(query, 1).is_empty())

func test_chandelier_burns_for_a_while() -> void:
	await _open(4)
	await _tall(me)
	var lamp := _thing("switch", _switches(&"ghost")[0]) as ChandelierSwitch
	check("avizenin ışığı yok", lamp.lamp_marker != null and lamp._flames != null)
	check("sönük başlar", not lamp._flames.visible)
	await stage.stand_by(me, lamp.grip(), 0.3, 1.2)
	await _use(me, lamp)
	equal("yandı", _seen(&"switch_changed"), [[lamp.hazard_id, &"ghost", true, lamp.marker.id]])
	check("alev göründü", lamp._flames.visible)
	near("süre", lamp._left, CastleTuning.GHOST_LIGHT_TIME, 0.2)
	lamp._left = 0.05
	await frames(10)
	equal("söndü", _seen(&"switch_changed").back(), [lamp.hazard_id, &"ghost", false, lamp.marker.id])
	check("alev gitti", not lamp._flames.visible)

func test_cloth_covers_the_portrait_and_comes_back() -> void:
	await _open(4)
	var portrait := _hazards(&"portrait")[0]
	var cover := _thing("cover", portrait) as Cover
	await _tall(me)
	await stage.stand_by(me, cover.grip(), 0.3, 1.2)
	equal("örtüsüz olmaz", cover.offer(me).blocker, InteractOffer.NEEDS_CLOTH)
	var cloth := stage.tool(&"cloth")
	stage.interaction.items.take(1, cloth)
	await _use(me, cover)
	equal("örtüldü", _seen(&"switch_changed"), [[portrait.id, &"portrait", true, -1]])
	check("örtü görünür", cover._cloth.visible)
	near("örtü tablonun önünde", cover._cloth.global_position.y, portrait.floor_y, 0.01)
	equal("envanterden çıktı", stage.hold_check(me).size(), 0)
	await _use(me, cover)
	equal("geri alındı", stage.hold_check(me), [cloth])
	equal("haber", _seen(&"switch_changed").back(), [portrait.id, &"portrait", false, -1])

func test_ghost_snatches_and_returns() -> void:
	await _open(4)
	var ghost := FakeCreature.new()
	ghost.add_to_group(&"obstacles")
	stage.add_child(ghost)
	ghost.global_position = me.global_position + Vector3(3, 0, 0)
	EventBus.item_snatched.emit(1, 5)
	var loot := stage.fragile_item()
	stage.interaction.items.take(1, loot)
	EventBus.item_snatched.emit(1, 5)
	await frames(3)
	for i in 2:  # eşya çizim karesinde taşınır; yavaş makinede üç fizik karesi tek çizime sığar
		await get_tree().process_frame
	equal("kapıldı", loot.state, GameItem.State.SNATCHED)
	equal("elinden çıktı", stage.hold_check(me).size(), 0)
	check("hayaletin elinde görünür", loot.visible and loot.global_position.distance_to(ghost.global_position) < 1.2)
	equal("bırakma haberi daha yok", stage.seen(&"item_dropped").size(), 0)
	stage.log.clear()
	EventBus.snatch_ended.emit(5, me.global_position + Vector3(0, 0, -1.5))
	await frames(60)
	equal("yere kondu", loot.state, GameItem.State.LOOSE)
	equal("kırılmadı", loot.value, loot.first_value)
	equal("şimdi haber verildi", stage.seen(&"item_dropped").size(), 1)

func test_voice_door_wants_a_deep_voice() -> void:
	await _open(5)
	var door := _locked(&"voice_door")
	equal("kalın ister", door.lock.settings.voice, &"deep")
	await _before(door, me)
	var o := door.offer(me)
	equal("ne istediğini söyler", o.blocker, InteractOffer.NEEDS_DEEP_VOICE)
	near("gereken boy", o.needed_height, CastleTuning.DEEP_VOICE)
	await _speak(me, 3.0)
	check("normal sese açılmaz", not door.is_passable())
	await _tall(me, CastleTuning.DEEP_VOICE)
	await _speak(me, 1.0)
	equal("dinliyor", door.state, LockedDoor.LISTENING)
	await _speak(me, 1.5, 0.3)
	check("fısıltıya açılmaz", not door.is_passable())
	await _speak(me, 3.0)
	equal("açıldı", door.state, LockedDoor.UNLOCKED)
	await frames(200)
	check("açık kalır", door.is_passable())

func test_voice_door_keeps_people_off_its_nose() -> void:
	await _open(5)
	var door := _locked(&"voice_door")
	await _before(door, me)
	for i in 60:
		me.move_and_collide(door.global_basis.z * -0.02)
	var closest := door.to_local(me.global_position).z
	check("burnunun dibine giriliyor: %.2f m" % closest, closest > VoiceDoor.FACE + 0.25)
	check("önünde durulamıyor: %.2f m" % closest, closest < VoiceDoor.FACE + 0.4)
	var lord := Node3D.new()
	lord.add_to_group(&"creatures")
	stage.add_child(lord)
	lord.global_position = door.global_position
	await frames(5)
	check("sahibe açılır", door.is_passable())
	await _before(door, me, Vector3(0.0, 0.05, closest - 0.1))
	lord.global_position = door.global_position + Vector3(0, 0, 30)
	await frames(10)
	check("dibinde durana kapanmaz", door.is_passable())
	near("duran itilmez", door.to_local(me.global_position).z, closest - 0.1, 0.02)
	await _before(door, me, Vector3(0.0, 0.05, closest + 0.1))
	check("çekilince kapanır", not door.is_passable())

func test_locked_door_opens_from_inside_and_shuts_behind_the_owner() -> void:
	await _open(5)
	var door := _locked(&"voice_door")
	var lord := Node3D.new()
	lord.add_to_group(&"creatures")
	stage.add_child(lord)
	lord.global_position = door.global_position
	await frames(3)
	check("sahibe açılır", door.is_passable())
	lord.global_position = door.global_position + Vector3(0, 0, 30)
	await frames(3)
	check("arkasından kapanır", not door.is_passable())
	await _before(door, me, Vector3(0.0, 0.05, -1.1))
	equal("içeriden açılır", door.offer(me).blocker, &"")
	await _use(me, door)
	equal("açık kalır", door.state, LockedDoor.UNLOCKED)

func test_thin_voice_cracks_the_glass() -> void:
	await _open(5)
	var glass := _thing("glass", _hazards(&"glass")[0]) as GlassCase
	var gems := glass.contents()
	check("vitrin boş", not gems.is_empty())
	check("önünde yer yok", await stage.stand_by(me, glass.global_transform * Vector3(0, 0.3, 0.5), 0.3, 0.8))
	for gem in gems:
		equal("camın ardındaki alınmaz", stage.offer_for(me, stage.key_of(gem)), null)
	var o := glass.offer(me)
	equal("ne istediğini söyler", o.blocker if o else &"", InteractOffer.NEEDS_THIN_VOICE)
	await _tall(me, CastleTuning.THIN_VOICE)
	await _speak(me, 1.0)
	equal("titriyor", glass.state, GlassCase.RINGING)
	await _speak(me, 2.0)
	equal("çatladı", glass.state, GlassCase.BROKEN)
	equal("gürültüsüz", _obstacle_noise().size(), 0)
	equal("değer aynı", gems[0].value, gems[0].first_value)
	await _tall(me, Tuning.HEIGHT_BASE)
	equal("artık alınır", await stage.grab(me, gems[0]), &"")

func test_throwing_breaks_the_glass_loudly() -> void:
	await _open(5)
	var glass := _thing("glass", _hazards(&"glass")[0]) as GlassCase
	var gem := glass.contents()[0]
	var stone := stage.low_item()
	stage.interaction.items.take(1, stone)
	await stage.stand_by(me, glass.global_position, 1.4, 2.2)
	stage.interaction.request_use(1, glass.global_position + Vector3.UP * 0.2 - me.global_position - Vector3.UP * me.eye_height())
	await frames(60)
	equal("kırıldı", glass.state, GlassCase.BROKEN)
	near("çok gürültülü", _obstacle_noise()[0][1] if _obstacle_noise() else 0.0, CastleTuning.GLASS_BREAK_NOISE)
	near("değeri yarıya indi", gem.value, gem.first_value * 0.5, 1.0)

func test_tide_rises_and_falls() -> void:
	await _open(6)
	var tide := _hazards(&"tide")[0]
	var water := stage.interaction.obstacles._tides[0]
	near("alanı", water.size.x, tide.zone.size.x)
	EventBus.castle_cycle_changed.emit(&"tide", true)
	near("yükselir", water.target_depth, CastleTuning.TIDE_DEPTH)
	EventBus.castle_cycle_changed.emit(&"tide", false)
	near("çekilir", water.target_depth, 0.0)

func test_wind_blows_toward_the_marker() -> void:
	await _open(7)
	var marker := _hazards(&"wind")[0]
	var gust := stage.interaction.obstacles._winds[0]
	check("yönü", gust.direction().distance_to(marker.global_basis.z.normalized()) < 0.01)
	check("başta durgun", not gust.active)
	EventBus.castle_cycle_changed.emit(&"wind", true)
	check("eser", gust.active)
	stage.set_height(me, 1.4)
	me.teleport(stage.level.to_global(marker.zone.get_center() * Vector3(1, 0, 1)) + Vector3.UP * (marker.floor_y + 0.05))
	await frames(5)
	check("içindekini iter", gust.covers(me) and me.zones.has(gust))

func test_music_crank_and_soldier_key() -> void:
	await _open(8)
	var crank := _thing("switch", _switches(&"soldiers")[0]) as MusicCrank
	await _tall(me)
	await stage.stand_by(me, crank.grip(), 0.3, 1.2)
	await _use(me, crank)
	equal("müzik sürer", _seen(&"castle_cycle_hold_requested"), [[&"soldiers", true]])
	stage.interaction.request_release(1, crank.key)
	equal("bırakınca biter", _seen(&"castle_cycle_hold_requested").back(), [&"soldiers", false])
	var soldier := FakeCreature.new()
	soldier.add_to_group(&"obstacles")
	stage.add_child(soldier)
	soldier.global_position = friend.global_position + Vector3(0.9, 0, 0)
	await _use(friend, stage.interaction.thing(&"soldier_key"))
	equal("anahtar çekildi", _seen(&"key_pulled"), [[5, 2]])

func test_height_gate_measures() -> void:
	await _open(8)
	var gate := _locked(&"height_gate") as HeightGate
	near("istenen boy", gate.wanted, 1.60)
	await _before(gate, me)
	equal("boyu söyler", [gate.offer(me).blocker, gate.offer(me).needed_height], [InteractOffer.WRONG_HEIGHT, gate.wanted])
	await frames(60)
	check("yanlış boya kapalı", not gate.is_passable())
	await _tall(me, gate.wanted + 0.04)
	check("doğru boya açılır", gate.is_passable())
	gate.hub.set_state(gate.key, Door.CLOSED)
	equal("ölçü tutuyor", gate.offer(me).blocker, &"")
	await _use(me, gate)
	check("E ile kalıcı açılmaz", gate.state != LockedDoor.UNLOCKED)
	await frames(60)
	await _before(gate, friend, Vector3(0.5, 0.05, 1.3))
	await frames(5)
	check("yanındaki yanlış boyluysa kapanır", not gate.is_passable())
	friend.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[1].global_position)
	await frames(60)
	check("yeniden açılır", gate.is_passable())
	await _before(gate, me, Vector3(0.0, 0.05, -1.5))
	await frames(5)
	check("geçince kapanır", not gate.is_passable())
	var key := stage.tool(&"key")
	stage.interaction.items.take(2, key)
	await _before(gate, friend)
	equal("anahtarla", gate.offer(friend).action, InteractOffer.UNLOCK)
	await _use(friend, gate)
	equal("açık kalır", gate.state, LockedDoor.UNLOCKED)

func test_fog_makes_short_heads_cough() -> void:
	await _open(9)
	var fog := _hazards(&"fog")[0]
	var spot := stage.level.to_global(fog.zone.get_center() * Vector3(1, 0, 1)) + Vector3.UP * (fog.floor_y + 0.02)
	me.teleport(spot)
	await frames(200)
	equal("başı üstte olan öksürmez", _obstacle_noise().size(), 0)
	stage.set_height(me, 1.3)
	await frames(260)
	equal("kısa olan öksürür", _obstacle_noise().map(func(n: Array) -> int: return n[3]), [1])
	near("öksürüğün şiddeti", _obstacle_noise()[0][1], CastleTuning.COUGH_NOISE)
	var vent := _thing("switch", _switches(&"fog")[0]) as VentLever
	vent.perform(2)
	equal("sis dağıldı", _seen(&"obstacle_state_changed"), [[fog.id, &"fog", 1]])
	await frames(200)
	equal("dağılınca öksürmez", _obstacle_noise().size(), 1)
	vent._left = 0.0
	await frames(3)
	equal("sis döndü", _seen(&"obstacle_state_changed").back(), [fog.id, &"fog", 0])
	stage.interaction.items.take(1, stage.tool(&"wet_rag"))
	await frames(200)
	equal("ıslak bezle öksürmez", _obstacle_noise().size(), 1)

func test_wet_rag_goes_from_the_hand_to_the_face_in_the_fog() -> void:
	await _open(9)
	var hub := stage.interaction
	var rag := stage.tool(&"wet_rag")
	hub.items.take(2, rag)
	await _tall(friend, 1.3)
	check("sisin dışında takılmaz", not hub.wears_rag(2) and rag.visible)
	var fog := _hazards(&"fog")[0]
	var spot := stage.level.to_global(fog.zone.get_center() * Vector3(1, 0, 1)) + Vector3.UP * (fog.floor_y + 0.02)
	friend.teleport(spot)
	me.teleport(spot + Vector3.RIGHT)
	await frames(3)
	check("siste yüzünde, elinde değil", hub.wears_rag(2) and not rag.visible)
	check("bezi olmayanda yok", not hub.wears_rag(1))
	await _tall(friend, 1.9)
	await frames(60)
	check("başı sisin üstüne çıkınca eline döner", not hub.wears_rag(2) and rag.visible)
	await _tall(friend, 1.3)
	check("yeniden yüzünde", hub.wears_rag(2))
	hub.items.drop_all(2)
	await frames(3)
	check("bırakınca yerde görünür", not hub.wears_rag(2) and rag.visible)

func test_friend_pulls_you_out_of_the_mimic() -> void:
	await _open(9)
	friend.teleport(me.global_position + Vector3(1.0, 0, 0))
	await frames(5)
	EventBus.player_grabbed.emit(1, 7)
	var rescue := stage.interaction.thing(&"rescue")
	equal("kendini kurtaramaz", rescue.offer(me), null)
	near("çekme süresi", rescue.offer(friend).hold_time, CastleTuning.MIMIC_PULL_TIME)
	stage.set_height(friend, CastleTuning.TALL)
	near("uzun daha çabuk", rescue.offer(friend).hold_time, CastleTuning.MIMIC_PULL_TIME_TALL)
	await _use(friend, rescue)
	equal("kurtuldu", _seen(&"player_released"), [[1]])
	equal("tutulan yoksa öneri yok", rescue.offer(friend), null)
