extends TestCase
## Tuştan harekete: T'ye basılı tutup seçmek, kısa dokunuş, büyük eşya uyarısı, twerkte dışarı çıkan kamera.

const Player := preload("res://player/player.tscn")
const Rig := preload("res://gameplay/player_rig.tscn")
const TWERK := &"twerk"

var me: PlayerBody
var rig: PlayerRig
var asked: Array[StringName] = []
var warned: Array[StringName] = []
var wheel: Array = []

func before_each() -> void:
	asked.clear()
	warned.clear()
	wheel.clear()
	EventBus.emote_requested.connect(_on_asked)
	EventBus.own_toast_requested.connect(_on_warned)
	EventBus.emote_wheel_changed.connect(_on_wheel)
	add_child(Emoting.new())
	_box(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	me = Player.instantiate()
	me.peer_id = 1
	add_child(me)
	rig = Rig.instantiate()
	me.add_child(rig)
	await seen()

func after_each() -> void:
	for action: StringName in [Controls.EMOTE, Controls.MOVE_FORWARD, Controls.JUMP, Controls.USE_ITEM]:
		press(action, false)
	right_stick(Vector2.ZERO)
	EventBus.emote_requested.disconnect(_on_asked)
	EventBus.own_toast_requested.disconnect(_on_warned)
	EventBus.emote_wheel_changed.disconnect(_on_wheel)
	await frames(2)

func _on_asked(_id: int, emote: StringName) -> void:
	asked.append(emote)

func _on_warned(key: StringName) -> void:
	warned.append(key)

func _on_wheel(open: bool, pick: int) -> void:
	wheel.append([open, pick])

func press(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)

func right_stick(to: Vector2) -> void:
	for axis: Array in [[JOY_AXIS_RIGHT_X, to.x], [JOY_AXIS_RIGHT_Y, to.y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis[0]
		e.axis_value = axis[1]
		Input.parse_input_event(e)

## Serbest imleci çarkın ortasından bu kadar uzağa koyar; ekranın boyuna oranı.
func put_cursor(off: Vector2) -> void:
	var screen := get_viewport().get_visible_rect()
	var e := InputEventMouseMotion.new()
	e.position = screen.get_center() + off * screen.size.y
	e.screen_relative = Vector2(300.0, 0.0)
	Input.parse_input_event(e)

func seen() -> void:
	await frames(4)
	await process_frames()
	await frames(2)

func tap() -> void:
	press(Controls.EMOTE, true)
	await seen()
	press(Controls.EMOTE, false)
	await seen()

## Çarkı açar, fareyi o dilime götürür, tuşu bırakır.
func pick(emote: StringName) -> void:
	press(Controls.EMOTE, true)
	await frames(18)
	var angle := Emotes.ALL.find(emote) * TAU / Emotes.ALL.size()
	rig._mouse_moved(Vector2(sin(angle), -cos(angle)) * 100.0)
	await seen()
	press(Controls.EMOTE, false)
	await seen()

## Kamera yerine varana ya da göze dönene kadar bekler.
func settle() -> void:
	await frames(ceili(OutsideCamera.MOVE_TIME * 60.0) + 10)
	await process_frames(2)

func _box(size: Vector3, at: Vector3) -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	wall.add_child(shape)
	wall.position = at
	add_child(wall)

func shown() -> Camera3D:
	return get_viewport().get_camera_3d()

func test_hold_pick_and_let_go() -> void:
	press(Controls.EMOTE, true)
	await frames(18)
	equal("çark açık", wheel, [[true, -1]])
	rig._mouse_moved(Vector2(300.0, 0.0))
	await seen()
	equal("sağdaki seçili", wheel.back(), [true, 2])
	near("çark açıkken bakış dönmez", me.rotation.y, 0.0, 0.0001)
	equal("basılıyken bir şey yapmaz", asked, [] as Array[StringName])
	press(Controls.EMOTE, false)
	await seen()
	equal("bırakınca ister", asked, [Emotes.ALL[2]] as Array[StringName])
	equal("çark kapanır", wheel.back(), [false, -1])
	await tap()
	rig._mouse_moved(Vector2(300.0, 0.0))
	check("kapanınca fare yine baktırır", rig._turn_left != 0.0 or rig.outside.is_shown())

## Kâğıt masasında fare serbesttir: imlecin gittiği yön değil, üstünde durduğu dilim seçilir.
func test_free_cursor_picks_the_slice_under_it() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	press(Controls.EMOTE, true)
	await frames(18)
	put_cursor(Vector2(0.0, 0.2))
	await seen()
	equal("altındaki dilim", wheel.back(), [true, 4])
	put_cursor(Vector2(0.03, 0.0))
	await seen()
	equal("ortadaki boşlukta seçim kalkar", wheel.back(), [true, -1])
	put_cursor(Vector2(-0.6, 0.0))
	await seen()
	press(Controls.EMOTE, false)
	await seen()
	equal("çarkın dışındayken de yönü sayılır", asked, [Emotes.ALL[6]] as Array[StringName])
	near("bakış dönmez", me.rotation.y, 0.0, 0.0001)

func test_sitting_player_is_told_to_get_up_first() -> void:
	me.movement_enabled = false
	await pick(TWERK)
	equal("twerk için kalkması söylenir", warned, [PlayerRig.SEATED] as Array[StringName])
	await pick(&"loser")
	equal("eliyle yapılanı ister", asked, [&"loser"] as Array[StringName])
	equal("yeniden uyarmaz", warned.size(), 1)

func test_stick_picks_without_turning() -> void:
	press(Controls.EMOTE, true)
	await frames(18)
	right_stick(Vector2(0.0, 1.0))
	await seen()
	right_stick(Vector2.ZERO)
	await seen()
	press(Controls.EMOTE, false)
	await seen()
	equal("aşağıdaki", asked, [Emotes.ALL[4]] as Array[StringName])
	near("başını eğmez", rig._pitch, 0.0, 0.0001)

func test_tap_repeats_the_last_one() -> void:
	await tap()
	await pick(&"loser")
	await tap()
	equal("ilk, seçilen, yine seçilen", asked, [Emotes.ALL[0], &"loser", &"loser"] as Array[StringName])
	equal("çark yalnızca bir kez açıldı", wheel.count([true, -1]), 1)

func test_click_picks_and_keeps_the_loot() -> void:
	press(Controls.EMOTE, true)
	await frames(18)
	check("çark açıkken tık çarkındır", rig.takes_click())
	rig._mouse_moved(Vector2(0.0, 100.0))
	press(Controls.USE_ITEM, true)
	await seen()
	equal("tıklayınca hemen ister", asked, [Emotes.ALL[4]] as Array[StringName])
	check("tuş bırakılana kadar tık eşyayı fırlatmaz", rig.takes_click())
	press(Controls.EMOTE, false)
	await seen()
	equal("bırakmak yeniden yapmaz", asked.size(), 1)
	check("sonra tık yine eşyanındır", not rig.takes_click())

func test_big_loot_warns_instead_of_opening() -> void:
	EventBus.inventory_changed.emit(1, [&"", &"", &"", &"", &"", &"ITEM_CLOCK"] as Array[StringName], 5)
	press(Controls.EMOTE, true)
	await frames(30)
	press(Controls.EMOTE, false)
	await seen()
	equal("bir kez uyarır", warned, [Emoting.HANDS_FULL] as Array[StringName])
	equal("çark açılmaz", wheel, [])
	equal("host'a sorulmaz", asked, [] as Array[StringName])

func test_picking_up_big_loot_closes_the_wheel() -> void:
	press(Controls.EMOTE, true)
	await frames(18)
	rig._mouse_moved(Vector2(300.0, 0.0))
	EventBus.inventory_changed.emit(1, [&"", &"", &"", &"", &"", &"ITEM_CLOCK"] as Array[StringName], 5)
	await seen()
	equal("çark kapanır", wheel.back(), [false, -1])
	press(Controls.EMOTE, false)
	await seen()
	equal("bırakınca bir şey yapmaz", asked, [] as Array[StringName])

func test_menu_and_stun_close_the_wheel() -> void:
	press(Controls.EMOTE, true)
	await frames(18)
	rig.controls_enabled = false
	equal("menü çarkı kapatır", wheel.back(), [false, -1])
	press(Controls.EMOTE, false)
	await seen()
	rig.controls_enabled = true
	await seen()
	press(Controls.EMOTE, true)
	await frames(18)
	EventBus.player_stunned.emit(1, 0, 0.5)
	await seen()
	equal("sersemleyince kapanır", wheel.back(), [false, -1])
	press(Controls.EMOTE, false)
	await seen()
	equal("hiçbiri yapılmaz", asked, [] as Array[StringName])

func test_twerk_is_seen_from_behind() -> void:
	rig._add_look(Vector2(-1.0, 0.0))
	await seen()
	var eye := rig.camera.global_position
	await pick(TWERK)
	var way := shown().global_position.distance_to(eye)
	check("dışarı kayarak çıkar, bir anda atlamaz: %.2f m" % way, shown() == rig.outside and way < 1.5)
	await settle()
	var gap := rig.outside.global_position - me.global_position
	var behind := Vector2(gap.x, gap.z).normalized().dot(Vector2(sin(me.rotation.y), cos(me.rotation.y)))
	near("tam arkasında", behind, 1.0, 0.01)
	near("boyuna göre uzakta", gap.distance_to(Vector3.UP * me.body_height * OutsideCamera.MIDDLE), me.body_height * OutsideCamera.DISTANCE, 0.03)
	check("kendi kafasını görecek kadar dışarıda", rig.outside.is_far())
	near("göz yerinde kalır", rig.camera.global_position.distance_to(eye), 0.0, 0.03)
	var facing := me.rotation.y
	rig._add_look(Vector2(PI / 2.0, 0.0))
	await seen()
	near("fare gövdeyi döndürmez", angle_difference(facing, me.rotation.y), 0.0, 0.001)
	near("kamera çevresinde döner", absf(angle_difference(facing, rig.outside.global_rotation.y)), PI / 2.0, 0.02)
	await tap()
	equal("dokunuş bitirir", asked.back(), &"")
	await settle()
	check("kendi gözüne döner", shown() == rig.camera)
	check("artık dışarıda değil", not rig.outside.is_far())
	rig._add_look(Vector2(0.5, 0.0))
	await seen()
	near("fare yine gövdeyi döndürür", angle_difference(facing, me.rotation.y), -0.5, 0.02)

func test_hand_emotes_keep_the_eye() -> void:
	for emote in Emotes.ALL:
		if emote not in Emotes.WHOLE_BODY:
			await pick(emote)
			equal("%s istendi" % emote, asked.back(), emote)
			check("%s kendi gözünden görünür" % emote, shown() == rig.camera)

func test_walking_away_ends_the_twerk() -> void:
	for action: StringName in [Controls.MOVE_FORWARD, Controls.JUMP]:
		await pick(TWERK)
		await settle()
		check("dışarıda", shown() == rig.outside)
		press(action, true)
		await frames(4)
		equal("%s: hemen bırakır" % action, asked.back(), &"")
		check("kamera dönüyor", not rig.outside.is_shown())
		press(action, false)
		await settle()
		check("göze döndü", shown() == rig.camera)
		await frames(30)

func test_twerk_picked_while_running_waits_for_the_stop() -> void:
	press(Controls.MOVE_FORWARD, true)
	await frames(20)
	await pick(TWERK)
	equal("yürürken istenmez", asked, [] as Array[StringName])
	press(Controls.MOVE_FORWARD, false)
	await frames(30)
	equal("durunca istenir", asked, [TWERK] as Array[StringName])
	await tap()
	asked.clear()
	press(Controls.MOVE_FORWARD, true)
	await pick(TWERK)
	await frames(ceili(PlayerRig.EMOTE_WAIT * 60.0) + 10)
	press(Controls.MOVE_FORWARD, false)
	await frames(30)
	equal("çok geç durursa unutulur", asked, [] as Array[StringName])

## Kâğıt masasında oturan parmağını kaldırır ama twerk yapamaz: kamera boşuna dışarı çıkmaz.
func test_seated_player_uses_only_hands() -> void:
	me.movement_enabled = false
	await pick(TWERK)
	await frames(ceili(PlayerRig.EMOTE_WAIT * 60.0) + 10)
	equal("twerk istenmez", asked, [] as Array[StringName])
	check("göz yerinde", shown() == rig.camera)
	await pick(&"middle_finger")
	equal("parmak kalkar", asked, [&"middle_finger"] as Array[StringName])

## Cüceden deve: kamera hiçbir boyda duvarın, tavanın içinde ya da ötesinde değildir.
func test_camera_stays_in_the_room() -> void:
	_box(Vector3(8.0, 9.0, 0.4), Vector3(0.0, 4.0, 0.9))   # hemen arkası duvar, yüzü 0,7 m'de
	_box(Vector3(0.4, 9.0, 8.0), Vector3(2.2, 4.0, 0.0))
	_box(Vector3(0.4, 9.0, 8.0), Vector3(-1.4, 4.0, 0.0))
	_box(Vector3(8.0, 9.0, 0.4), Vector3(0.0, 4.0, -3.2))
	_box(Vector3(8.0, 0.4, 8.0), Vector3(0.0, 7.6, 0.0))
	var room := AABB(Vector3(-1.2, 0.0, -3.0), Vector3(3.2, 7.4, 3.7)).grow(-0.1)
	for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, 6.5]:
		me.teleport(Vector3.ZERO)
		me.reset_height(height)
		await frames(70 if height > 2.0 else 10)
		EventBus.emote_requested.emit(1, TWERK)
		await settle()
		var at := rig.outside.global_position
		check("%.2f m: odanın içinde %s" % [height, at], room.has_point(at))
		check("%.2f m: kendini görecek kadar uzakta" % height, rig.outside.is_far())
		var way := Vector2(at.x - me.global_position.x, at.z - me.global_position.z).length()
		check("%.2f m: gövdenin içinde değil, %.2f m uzakta" % [height, way], way > MovementRules.by_height(height, BodyTuning.RADIUS) + 0.05)
		for turn in 12:
			rig._add_look(Vector2(TAU / 12.0, 0.4 if turn % 3 == 0 else -0.25))
			await process_frames(2)
			check("%.2f m: çevresinde dönerken odanın içinde %s" % [height, rig.outside.global_position], room.has_point(rig.outside.global_position))
		EventBus.emote_requested.emit(1, &"")
		await settle()
