extends TestCase
## Emote'lar cüceden deve her boyda okunuyor mu: parmaklar doğru mu, el yüze ve dizlere değiyor mu,
## küçük eşya tutan öteki elini kullanıyor mu, oyuncu kendi elini görüyor mu.

const HEIGHTS: Array[float] = [0.5, 1.0, 1.85, 2.7, 7.25]
const PLAYER := preload("res://animation/thief_player.tscn")
const RIG := preload("res://gameplay/player_rig.tscn")
const FINGERS: Array[String] = ["Index", "Middle", "Ring", "Little"]

var _floor: StaticBody3D

func before_each() -> void:
	_floor = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(200, 1, 200)
	shape.position.y = -0.5
	_floor.add_child(shape)
	add_child(_floor)

func after_each() -> void:
	for child in get_children():
		child.free()

func _thief(height: float) -> ThiefView:
	var body: PlayerBody = PLAYER.instantiate()
	body.reset_height(height)
	body.body_height = height
	add_child(body)
	await frames(10)
	var view: ThiefView = body.get_node("ThiefView")
	view.set_process(false)  # kareler _pass() ile ilerler
	return view

func _pass(view: ThiefView, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		view.animate(1.0 / 60.0)

func _start(view: ThiefView, emote: StringName) -> void:
	EventBus.player_emoted.emit(1, emote)

## Kemiğin model uzayındaki yeri.
func _at(view: ThiefView, bone: String) -> Vector3:
	return _pose(view, bone).origin

func _pose(view: ThiefView, bone: String) -> Transform3D:
	var skeleton: Skeleton3D = view.find_children("*", "Skeleton3D", true, false)[0]
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone))

## Parmağın ucu, elin parmaklara doğru uzanan ekseninde bilekten ne kadar ileride (girth 1 iken).
func _reach(view: ThiefView, side: String, finger: String) -> float:
	var hand := HumanRig.L_HAND if side == "Left" else HumanRig.R_HAND
	var out := 1.0 if side == "Left" else -1.0
	var tip := _pose(view, side + finger + "Distal") * Vector3(0, 0.04 * view.girth, 0)
	return (view.rig.turn[hand].inverse() * (tip - view.rig.at[hand])).x * out / view.girth

func test_every_emote_has_a_clip() -> void:
	for emote in Emotes.ALL:
		for clip_name: StringName in [emote, StringName(emote + EmoteClips.LEFT)]:
			var clip := HumanClips.find(clip_name)
			equal("%s bırakılana kadar sürer" % clip_name, clip.loop, emote not in Emotes.SECONDS)
			if emote in Emotes.SECONDS:
				near("%s süresi" % clip_name, clip.length, Emotes.SECONDS[emote])
	for emote in Emotes.WHOLE_BODY:
		check("%s listede" % emote, emote in Emotes.ALL)

func test_mirror_swaps_hands() -> void:
	for channel in range(HumanPose.L_SHOULDER, HumanPose.R_ANKLE + 1) + range(HumanPose.L_FINGERS, HumanPose.R_SEEN + 1):
		check("%d. kanalın öteki yanı var" % channel, absi(HumanPose.other_side(channel) - channel) == 1)
	for emote in Emotes.ALL:
		var right := HumanPose.standing()
		var left := HumanPose.standing()
		HumanClips.find(emote).apply(1.2, right, 1.0)
		HumanClips.find(StringName(emote + EmoteClips.LEFT)).apply(1.2, left, 1.0)
		for pair: int in HumanPose.PAIRS.values():
			check("%s: %d. kanal sağdan sola geçti" % [emote, pair], left[pair].is_equal_approx(right[pair + 1]) and left[pair + 1].is_equal_approx(right[pair]))
		check("%s: göğüs öteki yana döndü" % emote, is_equal_approx(left[HumanPose.CHEST].y, -right[HumanPose.CHEST].y))

func test_only_the_middle_finger_stands() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		_start(view, &"middle_finger")
		_pass(view, 1.2)
		var middle := _reach(view, "Right", "Middle")
		check("%.2f m: orta parmak dik (%.2f)" % [height, middle], middle > 0.21)
		for finger: String in ["Index", "Ring", "Little"]:
			var other := _reach(view, "Right", finger)
			check("%.2f m: %s kapalı (%.2f)" % [height, finger, other], other < 0.16)
		var tip := _pose(view, "RightMiddleDistal")
		check("%.2f m: parmak yukarı bakıyor" % height, tip.basis.y.normalized().y > 0.9)
		view.get_parent().free()

func test_nose_thumb_touches_nose() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		_start(view, &"nose_thumb")
		_pass(view, 1.3)
		var head := Transform3D(Basis(view.rig.turn[HumanRig.HEAD]), view.rig.at[HumanRig.HEAD])
		var nose := head * (ThiefView.NOSE * view._head_height() / BodyStretch.HEAD)
		var tip := _pose(view, "RightThumbDistal") * Vector3(0, 0.044 * view.girth, 0)
		var gap := nose.distance_to(tip) / view.girth
		check("%.2f m: başparmak burunda (%.3f m)" % [height, gap], gap < 0.06)
		var next := (view.rig.at[HumanRig.L_HAND] - view.rig.at[HumanRig.R_HAND]) / view.girth
		if height > 1.5:
			check("%.2f m: öteki el onun önünde (%s)" % [height, next], next.z > 0.12 and absf(next.x) < 0.08 and absf(next.y) < 0.08)
		else:
			check("%.2f m: iki el burunda yan yana (%s)" % [height, next], next.x > 0.03 and next.length() < 0.15)
		view.get_parent().free()

## Aynaya bakıp nanik yapan, kendini herkesin gördüğü gibi görür; başını çevirince elleri yeniden gözünün önüne gelir.
func test_nose_thumb_before_a_mirror() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		var eye: PlayerRig = RIG.instantiate()
		view.get_parent().add_child(eye)
		await frames(3)
		eye.set_process(false)
		var last := Vector3.INF
		var jump := 0.0
		var advance := func(count: int) -> void:
			for i in count:
				eye._process(1.0 / 60.0)
				view.animate(1.0 / 60.0)
				var hand := view.rig.at[HumanRig.R_HAND] / view.girth
				jump = maxf(jump, hand.distance_to(last)) if last != Vector3.INF else 0.0
				last = hand
		view.before_mirror = true
		advance.call(20)
		check("%.2f m: aynanın karşısında gövdesi yerinde" % height, view._headless.visible)
		_start(view, &"nose_thumb")
		advance.call(78)
		var head := Transform3D(Basis(view.rig.turn[HumanRig.HEAD]), view.rig.at[HumanRig.HEAD])
		var nose := head * (ThiefView.NOSE * view._head_height() / BodyStretch.HEAD)
		var tip := _pose(view, "RightThumbDistal") * Vector3(0, 0.044 * view.girth, 0)
		var gap := nose.distance_to(tip) / view.girth
		check("%.2f m: aynada başparmak burunda (%.3f m)" % [height, gap], gap < 0.06)
		check("%.2f m: elleri kendi gözünü kapatmıyor" % height, not view._headless.visible)
		jump = 0.0
		view.before_mirror = false
		advance.call(40)
		var wrist := eye.camera.global_transform.affine_inverse() * (view.global_transform * view.rig.at[HumanRig.R_HAND]) / view.girth
		check("%.2f m: başını çevirince el önünde %s" % [height, wrist], view._headless.visible and wrist.z < -0.2 and wrist.z > -0.6)
		check("%.2f m: el oraya kayarak gitti (%.3f)" % [height, jump], jump < 0.12)
		view.get_parent().free()

func test_loser_is_on_the_forehead() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		_start(view, &"loser")
		_pass(view, 1.0)
		var head := view.rig.turn[HumanRig.HEAD].inverse() * (view.rig.at[HumanRig.R_HAND] - view.rig.at[HumanRig.HEAD]) * BodyStretch.HEAD / view._head_height()
		check("%.2f m: el alnın önünde (%s)" % [height, head], head.y > 0.2 and head.z > 0.15 and absf(head.x) < 0.15)
		check("%.2f m: işaret parmağı açık, orta kapalı" % height, _reach(view, "Right", "Index") > 0.2 and _reach(view, "Right", "Middle") < 0.16)
		view.get_parent().free()

func test_claps_meet_on_the_beat() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		_start(view, &"slow_clap")
		var apart: Array[float] = []
		var time := 0.0
		for at: float in [0.45, 0.80, 1.05, 1.40]:
			_pass(view, at - time)
			time = at
			apart.append(view.rig.at[HumanRig.L_HAND].distance_to(view.rig.at[HumanRig.R_HAND]) / view.girth)
		check("%.2f m: avuçlar değdi (%.2f, %.2f)" % [height, apart[0], apart[2]], apart[0] < 0.12 and apart[2] < 0.12)
		check("%.2f m: arada açıldı (%.2f, %.2f)" % [height, apart[1], apart[3]], apart[1] > apart[0] * 1.8 and apart[3] > apart[2] * 1.8)
		view.get_parent().free()

func test_twerk_keeps_hands_on_knees() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		_start(view, &"twerk")
		_pass(view, 1.0)
		var tilt: Array[float] = []
		for i in 4:
			for side in 2:
				var palm := view.rig.at[HumanRig.L_HAND + 4 * side] + view.rig.turn[HumanRig.L_HAND + 4 * side] * Vector3(0.085 * (1.0 - 2.0 * side), 0, 0) * view.girth
				var gap := palm.distance_to(view.rig.at[HumanRig.L_LOWER_LEG + 3 * side]) / view.girth
				check("%.2f m: el dizde (%.2f m)" % [height, gap], gap < 0.19)
			tilt.append(rad_to_deg(view.rig.turn[HumanRig.HIPS].get_euler().x))
			_pass(view, 0.125)
		check("%.2f m: kalça vuruşta kalkar (%s)" % [height, tilt], minf(tilt[0], tilt[2]) - maxf(tilt[1], tilt[3]) > 20.0)
		check("%.2f m: gövde alçaldı" % height, view.rig.at[HumanRig.HIPS].y < view.rig.hips_height * 0.9)
		view.get_parent().free()

func test_small_item_moves_emote_to_other_hand() -> void:
	var view: ThiefView = await _thief(1.85)
	var grip := HandGrip.new(HandGrip.Kind.FIST, Transform3D.IDENTITY, 0.015)
	for i in 30:
		view.hold_item(Vector3.ONE * 0.15, false, Transform3D.IDENTITY, grip)
		view.animate(1.0 / 60.0)
	var held := view.rig.at[HumanRig.R_HAND]
	_start(view, &"middle_finger")
	for i in 72:
		view.hold_item(Vector3.ONE * 0.15, false, Transform3D.IDENTITY, grip)
		view.animate(1.0 / 60.0)
	check("sol elin orta parmağı dik", _reach(view, "Left", "Middle") > 0.21 and _reach(view, "Left", "Index") < 0.16)
	check("sağ el eşyayı bırakmadı", view.rig.at[HumanRig.R_HAND].distance_to(held) < 0.12)
	check("sağ elin parmakları eşyayı sarıyor", _reach(view, "Right", "Middle") < 0.2)

func test_large_item_ends_emote() -> void:
	var view: ThiefView = await _thief(1.85)
	_start(view, &"twerk")
	_pass(view, 0.5)
	check("başladı", view.clips.is_playing(&"twerk"))
	for i in 30:
		view.hold_item(Vector3(0.5, 0.4, 0.4), true, Transform3D.IDENTITY)
		view.animate(1.0 / 60.0)
	check("büyük eşyayı alınca bitti", not view.clips.is_playing(&"twerk"))
	check("iki eli eşyada", view.rig.hand_goal_weight[0] > 0.99 and view.rig.hand_goal_weight[1] > 0.99)

func test_emote_starts_and_ends_by_signal() -> void:
	var view: ThiefView = await _thief(1.85)
	EventBus.player_emoted.emit(2, &"twerk")
	check("başkasının emote'u onu oynatmaz", view.clips.is_idle())
	_start(view, &"böyle bir şey yok")
	check("bilinmeyen ad yok sayılır", view.clips.is_idle())
	_start(view, &"chicken")
	_pass(view, 0.5)
	_start(view, &"nose_thumb")
	check("yenisi eskisini bitirir", view.clips.is_playing(&"nose_thumb") and not view.clips.is_playing(&"chicken"))
	_start(view, &"")
	_pass(view, 0.4)
	check("boş ad bitirir", view.clips.is_idle())
	_start(view, &"fig")
	_pass(view, Emotes.SECONDS[&"fig"] + 0.1)
	check("süresi dolunca kendiliğinden biter", view.clips.is_idle())

func test_trouble_ends_emote() -> void:
	var troubles: Dictionary[String, Callable] = {
		"sersemleyince": EventBus.player_stunned.emit.bind(1, 0, 2.0),
		"yakalanınca": EventBus.player_caught.emit.bind(1),
		"tutulunca": EventBus.player_grabbed.emit.bind(1, 0),
		"saklanınca": EventBus.hide_entered.emit.bind(0, 1),
	}
	for trouble in troubles:
		var view: ThiefView = await _thief(1.85)
		_start(view, &"twerk")
		_pass(view, 0.3)
		troubles[trouble].call()
		check("%s biter" % trouble, not view.clips.is_playing(&"twerk"))
		view.get_parent().free()

## Tek elle yapılanlarda ayaklar yürümeye devam eder.
func test_flips_while_running() -> void:
	var body: PlayerBody = PLAYER.instantiate()
	add_child(body)
	await frames(5)
	var view: ThiefView = body.get_node("ThiefView")
	var steps := [0]
	view.foot_down.connect(func(_side: int, _at: Vector3) -> void: steps[0] += 1)
	body.move_input = Vector2(0, -1)
	body.wants_run = true
	await frames(20)
	_start(view, &"middle_finger")
	await frames(70)
	check("koşarken adım atıyor (%d)" % steps[0], steps[0] >= 3)
	check("orta parmak dik", _reach(view, "Right", "Middle") > 0.21 and _reach(view, "Right", "Ring") < 0.16)

func test_own_hand_is_seen() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		var body := view.get_parent() as PlayerBody
		var eye: PlayerRig = RIG.instantiate()
		body.add_child(eye)
		await frames(3)
		eye.set_process(false)
		# Oyundaki sırayla: önce kamera yerine gelir, sonra gövde çizilir.
		var advance := func(count: int) -> void:
			for i in count:
				eye._process(1.0 / 60.0)
				view.animate(1.0 / 60.0)
		advance.call(20)
		for emote: StringName in Emotes.SECONDS:
			_start(view, emote)
			var last := Vector3.INF
			var jump := 0.0
			for i in 60:
				advance.call(1)
				var wrist := view.global_transform * view.rig.at[HumanRig.R_HAND]
				var seen := eye.camera.global_transform.affine_inverse() * wrist / view.girth
				if i > 25:
					jump = maxf(jump, seen.distance_to(last))
				last = seen
			var ahead := -last.z
			check("%.2f m, %s: el önünde ve kadrajda %s" % [height, emote, last], ahead > 0.2 and ahead < 0.6
					and absf(last.x) < ahead * 0.8 and absf(last.y) < ahead * 0.75)
			check("%.2f m, %s: el titremiyor (%.3f)" % [height, emote, jump], jump < 0.09)
			var neck := eye.camera.global_transform.affine_inverse() * (view.global_transform * view.rig.at[HumanRig.HEAD])
			check("%.2f m, %s: boynu gözün önüne geçmedi (%s)" % [height, emote, neck / view.girth], neck.z > 0.05 * view.girth)
			_start(view, &"")
			advance.call(20)
		check("%.2f m: kol yerine döndü" % height, view.rig.arm_shift[0] == Vector3.ZERO and view.rig.arm_shift[1] == Vector3.ZERO)
		body.free()

## Duvara yapışıkken el duvarın içinde kalmasın diye kendi gövdesi emote sürerken daha yakında çizilir.
func test_own_hand_is_drawn_before_walls() -> void:
	var view: ThiefView = await _thief(1.85)
	var eye: PlayerRig = RIG.instantiate()
	view.get_parent().add_child(eye)
	await frames(3)
	view.color = Color.DARK_GREEN
	_pass(view, 0.1)
	var skin := view._headless.get_active_material(0) as StandardMaterial3D
	near("emote yokken yerinde", skin.z_clip_scale, 1.0)
	_start(view, &"middle_finger")
	_pass(view, 1.0)
	# Derinlik near/uzaklık olarak tutulur; ölçek onu 1'e, yani göze doğru çeker. 0.55 m: uzanmış elin parmakları.
	var near_plane := eye.camera.near
	var counted := near_plane / (1.0 - skin.z_clip_scale + skin.z_clip_scale * near_plane / 0.55)
	check("el, gövdesinin duvara en yakın olduğu yerden önde (%.2f)" % counted, counted < 0.25)
	_pass(view, 3.0)
	near("bitince yerinde", skin.z_clip_scale, 1.0)
	var painted := 0
	for i in view._headless.mesh.get_surface_count():
		painted += int((view._headless.get_active_material(i) as StandardMaterial3D).albedo_color.is_equal_approx(Color.DARK_GREEN))
	equal("kendi gövdesi de lobideki renginde", painted, 1)

## Twerk'te kamera arkaya çıkar; oyuncu kendini başıyla ve şapkasıyla görür, göze dönünce başı yine gizlenir.
func test_outside_camera_shows_the_head() -> void:
	var view: ThiefView = await _thief(1.85)
	var camera := Camera3D.new()
	view.get_parent().add_child(camera)
	camera.position = Vector3(0, 1.7, 0)
	camera.make_current()
	_pass(view, 0.05)
	equal("gözündeyken başını kendi kamerası görmez", camera.cull_mask & view._mesh.layers, 0)
	camera.position = Vector3(0, 2.2, 2.0)
	_pass(view, 0.05)
	check("arkadayken baş görünür", camera.cull_mask & view._mesh.layers != 0)
	check("başsız gövde gizli", not view._headless.visible)
	camera.position = Vector3(0, 1.7, 0)
	_pass(view, 0.05)
	check("göze dönünce başsız gövde", view._headless.visible)

## Şato sahibinin eli tek parçadır; parmak çözücü ona dokunmaz.
func test_owner_needs_no_fingers() -> void:
	var view: OwnerView = preload("res://animation/owner_view.tscn").instantiate()
	add_child(view)
	await frames(3)
	check("parmak kemiği yok", not view.rig.fingers.ready)

## Yumrukta parmaklar kapanır, açık elde açılır; boy değişince başparmak elden kopmaz.
func test_fingers_follow_the_pose() -> void:
	var view: ThiefView = await _thief(1.85)
	view.clips.hold(&"cheer")
	_pass(view, 0.4)
	for finger in FINGERS:
		check("sevinirken %s kapalı" % finger, _reach(view, "Left", finger) < 0.16)
	view.clips.release(&"cheer")
	view.clips.hold(&"caught")
	_pass(view, 0.6)
	for finger in FINGERS:
		check("yakalanınca %s açık" % finger, _reach(view, "Left", finger) > 0.17)
	for height in HEIGHTS:
		view._apply_height(height)
		_pass(view, 1.0 / 60.0)
		var root := _at(view, "LeftThumbProximal").distance_to(_at(view, "LeftHand"))
		near("%.2f m: başparmak elin yanında" % height, root / view.girth, 0.0743, 0.01)
