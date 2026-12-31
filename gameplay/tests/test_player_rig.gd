extends TestCase
## Tuş ve bakıştan boy aktarımına, zıplamaya ve kameraya kadar bütün yol, gerçek girdi olaylarıyla.

const Player := preload("res://player/player.tscn")
const Rig := preload("res://gameplay/player_rig.tscn")

var me: PlayerBody
var friend: PlayerBody
var rig: PlayerRig
var target := 0
var starts := 0

func before_each() -> void:
	EventBus.height_target_changed.connect(_on_target)
	EventBus.height_flow_started.connect(_on_start)
	add_child(HeightTransfer.new())
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)
	me = Player.instantiate()
	me.peer_id = 1
	add_child(me)
	friend = Player.instantiate()
	friend.peer_id = 2
	friend.position.z = -1.5
	add_child(friend)
	rig = Rig.instantiate()
	me.add_child(rig)
	await frames(5)

func after_each() -> void:
	Engine.physics_ticks_per_second = 60
	Controls.crouch_toggles = false
	Controls.run_toggles = false
	Controls.sneak_toggles = false
	for action: StringName in [Controls.GIVE_HEIGHT, Controls.MOVE_BACK, Controls.JUMP, Controls.CROUCH,
			Controls.RUN, Controls.HUM]:
		press(action, false)
	left_trigger(0.0)
	await frames(2)

func _on_target(id: int) -> void:
	target = id

func _on_start(_giver: int, _receiver: int) -> void:
	starts += 1

func press(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)

## Son basılan tuşun ve bakışın işlenmesini bekler. İkisi de çizim karesinde bir okunur; yavaş makinede
## bir çizime birkaç fizik karesi düştüğü için yalnızca fizik karesi saymak yetmez.
func seen() -> void:
	await frames(5)
	await process_frames()
	await frames(2)

func left_trigger(value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 1
	e.axis = JOY_AXIS_TRIGGER_LEFT
	e.axis_value = value
	Input.parse_input_event(e)

func test_hold_to_give() -> void:
	equal("önündeki arkadaş hedef", target, 2)
	press(Controls.GIVE_HEIGHT, true)
	await frames(60)
	check("basılı tutunca boy geçer", friend.height > 2.0)
	press(Controls.GIVE_HEIGHT, false)
	await seen()
	var h := friend.height
	await frames(10)
	equal("bırakınca durur", friend.height, h)

func test_looking_away_stops() -> void:
	press(Controls.GIVE_HEIGHT, true)
	await seen()
	rig._add_look(Vector2(PI / 2, 0))
	await frames(10)
	await seen()
	var h := friend.height
	check("aktarım başlamıştı", h > Tuning.HEIGHT_BASE)
	await frames(10)
	equal("başka yere dönünce durur", friend.height, h)
	equal("hedef kalmaz", target, 0)

## Ekranın ortasında fareyi durduran bir arayüz öğesi varken de bakış ve sağ tık çalışmalı.
func test_real_mouse_under_hud() -> void:
	var cover := ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:  # ekransız çalışmada fare yakalanamaz
		var motion := InputEventMouseMotion.new()
		motion.screen_relative = Vector2(100, 0)
		Input.parse_input_event(motion)
		await frames(3)
		near("fare döndürür", me.rotation.y, deg_to_rad(-100 * Controls.mouse_sensitivity), 0.001)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	Input.parse_input_event(click)
	await seen()
	click = click.duplicate()
	click.pressed = false
	Input.parse_input_event(click)
	equal("sağ tık boy verir", starts, 1)

func test_press_before_looking() -> void:
	rig._add_look(Vector2(PI / 2, 0))
	await seen()
	press(Controls.GIVE_HEIGHT, true)
	await seen()
	equal("kimseye bakmadan başlamaz", starts, 0)
	rig._add_look(Vector2(-PI / 2, 0))
	await seen()
	equal("tuş basılıyken arkadaşa dönünce başlar", starts, 1)

func test_half_pressed_trigger_starts_once() -> void:
	for i in 10:
		left_trigger(0.3 + i * 0.07)
		await frames(2)
	equal("tetik oynadıkça yeniden başlamaz", starts, 1)

## Host'un önceki basışa ait "durdu" haberi, ağ gecikmesiyle yeni basışın ortasında gelebilir.
func test_late_stop_news_does_not_stick() -> void:
	press(Controls.GIVE_HEIGHT, true)
	await seen()
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.OUT_OF_RANGE)
	press(Controls.GIVE_HEIGHT, false)
	await seen()
	var h := friend.height
	await frames(20)
	equal("tuş bırakılınca boy akmaz", friend.height, h)

func test_hidden_friend_is_no_target() -> void:
	EventBus.hide_entered.emit(1, 2)
	await frames(3)
	equal("saklanan arkadaş hedef değil", target, 0)
	EventBus.hide_exited.emit(1, 2)
	await frames(3)
	equal("çıkınca hedef olur", target, 2)

func test_stunned_drops_the_hose_and_sees_the_world_spin() -> void:
	press(Controls.GIVE_HEIGHT, true)
	await seen()
	equal("aktarım başlar", starts, 1)
	EventBus.player_stunned.emit(1, 2, 1.0)
	await seen()
	equal("sersemken hedef yok", target, 0)
	var roll := 0.0
	for i in 40:
		await get_tree().process_frame
		roll = maxf(roll, absf(rig.camera.global_rotation.z))
	check("ufku yatar", roll > 0.02)
	press(Controls.GIVE_HEIGHT, false)
	await frames(70)
	await process_frames()
	near("ayılınca düzelir", rig.camera.global_rotation.z, 0.0, 0.0001)
	equal("yine hedefi var", target, 2)
	Controls.head_bob_scale = 0.0
	EventBus.player_stunned.emit(1, 2, 0.5)
	roll = 0.0
	for i in 20:
		await get_tree().process_frame
		roll = maxf(roll, absf(rig.camera.global_rotation.z))
	Controls.head_bob_scale = 1.0
	near("baş sallanması kapalıysa dünya dönmez", roll, 0.0, 0.0001)

func test_sway_moves_the_eye_but_not_the_look() -> void:
	await seen()
	var before := rig.look_direction()
	rig.sway = Vector2(0.1, 0.05)
	await process_frames(2)
	var swayed := rig.camera.global_transform.basis.inverse() * before
	near("sağa kayar", atan2(swayed.x, -swayed.z), -0.1, 0.002)
	near("yukarı kayar", atan2(swayed.y, -swayed.z), -0.05, 0.002)
	near("gövde dönmez", me.rotation.y, 0.0, 0.0001)
	rig.sway = Vector2.ZERO
	await process_frames(2)
	near("bitince eski yerine bakar", rig.look_direction().angle_to(before), 0.0, 0.001)

func test_one_press_one_jump() -> void:
	await frames(20)
	press(Controls.JUMP, true)
	equal("basılı tutulan zıplama bir kez zıplatır", await _takeoffs(150), 1)

func test_crouch_toggle() -> void:
	Controls.crouch_toggles = true
	press(Controls.CROUCH, true)
	await seen()
	press(Controls.CROUCH, false)
	await seen()
	check("aç-kapa ayarında çömelik kalır", me.wants_crouch)
	press(Controls.CROUCH, true)
	await seen()
	check("ikinci basışta kalkar", not me.wants_crouch)

func test_sneak_key() -> void:
	press(Controls.SNEAK, true)
	await seen()
	check("basılıyken sessiz yürür", me.wants_sneak)
	press(Controls.SNEAK, false)
	await seen()
	check("bırakınca yürür", not me.wants_sneak)

## Sessiz yürüme ile koşma "aç-kapa" ayarındayken son basılan geçerlidir.
func test_sneak_and_run_toggles_end_each_other() -> void:
	Controls.sneak_toggles = true
	Controls.run_toggles = true
	press(Controls.MOVE_BACK, true)
	await _tap(Controls.SNEAK)
	check("sessiz kalır", me.wants_sneak and not me.wants_run)
	await _tap(Controls.RUN)
	check("koşma tuşu koşturur", me.wants_run and not me.wants_sneak)
	await _tap(Controls.SNEAK)
	check("yeniden sessiz", me.wants_sneak and not me.wants_run)
	await _tap(Controls.SNEAK)
	check("ikinci basışta yürür", not me.wants_sneak and not me.wants_run)

## Çömelme "bas ve kalsın" ayarındayken zıplama tuşu doğrultup zıplatır.
func test_jump_ends_the_crouch_toggle() -> void:
	await _crouch_and_let_go()
	press(Controls.JUMP, true)
	var takeoffs := await _takeoffs(70)
	check("doğrulur", not me.wants_crouch)
	equal("aynı basışla bir kez zıplar", takeoffs, 1)

func test_run_ends_the_crouch_toggle() -> void:
	await _crouch_and_let_go()
	press(Controls.MOVE_BACK, true)
	Controls.run_toggles = true
	press(Controls.RUN, true)
	await seen()
	check("koşma tuşu doğrultup koşturur", me.wants_run and not me.wants_crouch)
	press(Controls.CROUCH, true)
	await seen()
	check("yeniden çömelince koşmaz", me.wants_crouch and not me.wants_run)

## Saklanan zıplama tuşuyla nefesini tutar; dolaptan yine çömelik çıkmalı.
func test_holding_the_breath_keeps_the_crouch() -> void:
	await _crouch_and_let_go()
	me.movement_enabled = false
	press(Controls.JUMP, true)
	await seen()
	me.movement_enabled = true
	await seen()
	check("çömelik kalır, zıplamaz", me.wants_crouch and not me.wants_jump)

## Çömelme tuşunu bırakır bırakmaz basılan zıplama, gövde daha doğrulurken kaybolmaz.
func test_jump_right_after_letting_go_of_crouch() -> void:
	press(Controls.CROUCH, true)
	await frames(30)
	press(Controls.CROUCH, false)
	press(Controls.JUMP, true)
	equal("doğrulunca zıplar", await _takeoffs(70), 1)

func test_short_press_is_told_to_the_body() -> void:
	press(Controls.JUMP, true)
	await seen()
	check("basılıyken", me.holds_jump)
	press(Controls.JUMP, false)
	await seen()
	check("bırakınca", not me.holds_jump)

func _tap(action: StringName) -> void:
	press(action, true)
	await seen()
	press(action, false)
	await seen()

func _crouch_and_let_go() -> void:
	Controls.crouch_toggles = true
	press(Controls.CROUCH, true)
	await seen()
	press(Controls.CROUCH, false)
	await frames(20)
	check("çömelik kaldı", me.wants_crouch and me.is_bent())

func _takeoffs(count: int) -> int:
	var takeoffs := 0
	var grounded := true
	for i in count:
		await frames(1)
		if grounded and not me.is_on_floor():
			takeoffs += 1
		grounded = me.is_on_floor()
	return takeoffs

func test_controls_disabled() -> void:
	press(Controls.MOVE_BACK, true)
	await frames(30)
	check("geri yürür", me.position.z > 0.5)
	rig.controls_enabled = false
	await frames(30)
	near("kontroller kapanınca durur", Vector2(me.velocity.x, me.velocity.z).length(), 0.0, 0.01)
	equal("kapalıyken hedef yok", target, 0)

func test_camera_is_smooth_between_ticks() -> void:
	near("göz hizası", rig.camera.global_position.y - me.global_position.y, me.eye_height(), 0.03)
	Engine.physics_ticks_per_second = 10
	press(Controls.MOVE_BACK, true)
	await seen()
	var seen: Dictionary[float, bool] = {}
	var first := Engine.get_physics_frames()
	var drawn := 0
	while Engine.get_physics_frames() - first < 5:
		await get_tree().process_frame
		drawn += 1
		seen[rig.camera.global_position.z] = true
	var ticks := Engine.get_physics_frames() - first
	check("kamera %d çizimde %d ayrı yerde, fizik %d kare" % [drawn, seen.size(), ticks], seen.size() >= mini(drawn, ticks * 2))

func test_camera_does_not_glide_on_teleport() -> void:
	var from := rig.camera.global_position.z
	me.global_position = Vector3(0, 0, 20)
	var between: Array[float] = []
	var first := Engine.get_physics_frames()
	while Engine.get_physics_frames() - first < 5:
		await get_tree().process_frame
		var z := rig.camera.global_position.z
		if absf(z - from) > 0.05 and absf(z - 20.0) > 0.05:
			between.append(z)
	await seen()
	near("ışınlanınca kamera da orada", rig.camera.global_position.z, me.global_position.z, 0.05)
	equal("arada bir yerde çizilmez", between, [] as Array[float])

## Saklanınca kamera içeri kayar, bakış dolabın ağzından dışarı döner ve yanlara sınırlı açılır; çıkınca serbest kalır.
func test_camera_glides_into_a_hiding_place() -> void:
	await seen()
	var before := rig.camera.global_position
	var facing := PI * 0.75
	me.teleport(me.global_position + Vector3(0.0, 0.0, 1.0))
	rig.tuck_in(facing, deg_to_rad(60.0))
	rig.lean = Vector3(0.2, 0.1, 0.0)
	await process_frames(2)
	check("kendi sırtını görmez", not me.visible)
	check("bir anda atlamaz: %.2f m" % rig.camera.global_position.distance_to(before), rig.camera.global_position.distance_to(before) < 0.5)
	await _glide()
	near("gözün yeri", rig.camera.global_position.distance_to(me.global_position + Vector3.UP * me.eye_height() + rig.lean), 0.0, 0.03)
	near("dışarı bakar", angle_difference(rig.camera.global_rotation.y, facing), 0.0, 0.02)
	for way: float in [-1.0, 1.0]:
		rig._turn_left = way * 3.0
		rig._pitch = way * 1.4
		await seen()
		near("yana en çok", rad_to_deg(angle_difference(facing, me.rotation.y)) * way, 60.0, 0.5)
		near("yukarı aşağı en çok", rad_to_deg(rig._pitch) * way, PlayerRig.NOOK_PITCH, 0.5)
	rig.step_out()
	check("kamera çıkana kadar gizli", not me.visible)
	await _glide()
	check("çıkınca gövdesi görünür", me.visible)
	rig._turn_left = 2.0
	await seen()
	check("çıkınca döner", absf(angle_difference(facing, me.rotation.y)) > deg_to_rad(61.0))
	equal("göz gövdeye döner", rig.lean, Vector3.ZERO)

## Kâğıt masasında oturan, masaya eğilmiş bakar ve kendi ellerini görür; sonra saklanan yine görmez.
func test_sitting_player_sees_own_hands() -> void:
	var down := deg_to_rad(-25.0)
	rig.tuck_in(0.0, deg_to_rad(110.0), down, true)
	await process_frames(2)
	check("kamera kayarken gövdesi gizli", not me.visible)
	await _glide()
	check("oturunca kendini görür", me.visible)
	near("masaya eğik bakar", rig.camera.global_rotation.x, down, 0.02)
	rig.step_out()
	await _glide()
	rig.tuck_in(0.0, deg_to_rad(60.0))
	await _glide()
	check("saklanınca kendini görmez", not me.visible)
	near("saklanınca karşıya bakar", rig.camera.global_rotation.x, 0.0, 0.02)

## Masada fare serbesttir: imleç ekranın kenarına gidince baş o yana döner, elindeki kâğıtlara gelince geri döner.
func test_sitting_player_glances_with_the_cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	rig.tuck_in(1.0, deg_to_rad(110.0), 0.0, true)
	await _glide()
	for row: Array in [[1.0, -PlayerRig.GLANCE], [-1.0, PlayerRig.GLANCE], [0.65, 0.0]]:
		await _put_cursor(row[0])
		near("imleç %.2f yerindeyken" % row[0], rad_to_deg(angle_difference(1.0, me.rotation.y)), row[1], 0.5)
	rig.step_out()
	await _glide()
	rig.tuck_in(1.0, deg_to_rad(110.0))
	await _glide()
	await _put_cursor(1.0)
	near("saklanan imleçle dönmez", angle_difference(1.0, me.rotation.y), 0.0, 0.001)

## side: ekranın ortası 0, sağ kenarı 1.
func _put_cursor(side: float) -> void:
	var screen := get_viewport().get_visible_rect()
	var motion := InputEventMouseMotion.new()
	motion.position = screen.get_center() + Vector2(side * screen.size.x * 0.5, 0.0)
	Input.parse_input_event(motion)
	await frames(20)
	await process_frames(2)

func _glide() -> void:
	await frames(ceili(PlayerRig.GLIDE_TIME * 60.0) + 5)
	await process_frames(2)

func test_humming_is_heard_like_talking_until_the_key_or_the_controls_go() -> void:
	add_child(Humming.new())
	var heard: Array = []
	var changes: Array = []
	var on_noise := func(_position: Vector3, loudness: float, kind: EventBus.NoiseKind, id: int) -> void:
		if kind == EventBus.NoiseKind.VOICE:
			heard.append([id, loudness])
	var on_change := func(id: int, on: bool) -> void: changes.append([id, on])
	EventBus.noise_made.connect(on_noise)
	EventBus.humming_changed.connect(on_change)
	press(Controls.HUM, true)
	await frames(35)
	check("en az iki kez duyuldu", heard.size() >= 2)
	check("mırıldananın sesi, konuşma şiddetinde", heard.all(func(n: Array) -> bool: return n == [1, Tuning.VOICE_NORMAL]))
	press(Controls.HUM, false)
	await seen()
	heard.clear()
	await frames(20)
	equal("bırakınca susar", heard, [])
	press(Controls.HUM, true)
	await seen()
	rig.controls_enabled = false
	equal("menü açılınca susar", changes, [[1, true], [1, false], [1, true], [1, false]])
	EventBus.noise_made.disconnect(on_noise)
	EventBus.humming_changed.disconnect(on_change)
