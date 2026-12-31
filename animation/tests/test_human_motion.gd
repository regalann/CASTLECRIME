extends TestCase
## Hırsızın hareketi cüceden deve her boyda tutuyor mu: ayak kaymıyor, yere batmıyor, baş gövdenin boyunda.

const HEIGHTS: Array[float] = [0.5, 1.0, 1.3, 1.85, 2.7, 4.4, 7.25]
const PLAYER := preload("res://animation/thief_player.tscn")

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

func _thief(height: float, at := Vector3.ZERO, yaw := 0.0) -> PlayerBody:
	var body: PlayerBody = PLAYER.instantiate()
	body.reset_height(height)
	body.body_height = height
	body.position = at
	body.rotation.y = yaw
	add_child(body)
	return body

## Görüntüsü elle, her fizik karesinde bir kez ilerleyen oyuncu: makinenin hızı sonucu değiştirmez.
func _driven(height: float) -> ThiefView:
	var view := _view(_thief(height))
	view.set_process(false)
	return view

func _drive(view: ThiefView, count := 1) -> void:
	for i in count:
		await get_tree().physics_frame
		view.animate(1.0 / 60.0)

## Dev eğik durur; payı boyuyla büyür.
func _slack(height: float, least: float) -> float:
	return maxf(least, height * 0.03)

func _view(body: PlayerBody) -> ThiefView:
	return body.get_node("ThiefView")

func _head_top(body: PlayerBody) -> float:
	return (_view(body).global_transform * _view(body).rig.head_top(BodyStretch.head_height(body.height))).y

func _bone(view: HumanView, bone: int) -> Vector3:
	return view.global_transform * view.rig.at[bone]

func test_planted_feet_do_not_slide() -> void:
	for height in HEIGHTS:
		for run: bool in [false, true]:
			var body := _thief(height)
			var view := _view(body)
			body.move_input = Vector2(0, -1)
			body.wants_run = run
			await frames(60)
			var worst := 0.0
			var steps := [0]
			view.foot_down.connect(func(_side: int, _at: Vector3) -> void: steps[0] += 1)
			var before: Array[Vector3] = [Vector3.INF, Vector3.INF]
			# Dev saniyede bir adım bile atmaz; ona daha uzun bakılır.
			for i in int(90 * maxf(1.0, height / Tuning.HEIGHT_TALL)):
				await get_tree().physics_frame
				for side in 2:
					var foot := view.stepper.feet[side]
					# Topuk kalkmadan önce bilek olduğu yerde durmalı.
					if foot.is_down() and foot.stance > 0.2 and foot.stance < 0.45:
						var at := _bone(view, HumanRig.L_FOOT + side * 3)
						if before[side] != Vector3.INF:
							worst = maxf(worst, Vector2(at.x - before[side].x, at.z - before[side].z).length())
						before[side] = at
					else:
						before[side] = Vector3.INF
			check("%.2f m, koşu %s: basılı ayak karede %.3f m kaydı" % [height, run, worst], worst < 0.03)
			check("%.2f m, koşu %s: %d adım attı" % [height, run, steps[0]], steps[0] >= 2)
			body.free()

## Yan giden, kalçasını ve bacaklarını yola döner: bacaklar birbirinin içinden geçmez, göğsü baktığı yerde kalır.
func test_legs_do_not_pass_through_each_other() -> void:
	for how: String in ["yürürken", "koşarken", "çömelmişken"]:
		var views: Array[ThiefView] = []
		var names: Array[String] = []
		for height: float in [0.5, 1.0, 1.85, 2.7, 7.25]:
			for degrees: float in [90.0, -90.0, 45.0, 135.0]:
				var body := _thief(height, Vector3(views.size() % 5 - 2, 0.0, views.size() / 5 - 2) * 30.0)
				body.wants_run = how == "koşarken"
				body.wants_crouch = how == "çömelmişken"
				body.move_input = Vector2(-sin(deg_to_rad(degrees)), -cos(deg_to_rad(degrees)))
				_view(body).set_process(false)
				views.append(_view(body))
				names.append("%.2f m, %.0f derece yana %s" % [height, degrees, how])
		var least := PackedFloat32Array()
		var twist := PackedFloat32Array()
		least.resize(views.size())
		least.fill(INF)
		twist.resize(views.size())
		for i in 70:
			await get_tree().physics_frame
			for n in views.size():
				var view := views[n]
				view.animate(1.0 / 60.0)
				least[n] = minf(least[n], minf(_between(view, HumanRig.L_UPPER_LEG), _between(view, HumanRig.L_LOWER_LEG)) / view.girth)
				var chest := view.rig.turn[HumanRig.CHEST] * Vector3.BACK
				twist[n] = maxf(twist[n], absf(rad_to_deg(atan2(chest.x, chest.z))))
		for n in views.size():
			check("%s: bacakların arası %.2f m" % [names[n], least[n]], least[n] > 0.06)
			check("%s: göğsü %.0f derece döndü" % [names[n], twist[n]], twist[n] < 25.0)
			views[n].get_parent().free()

## İki bacağın aynı kemiğinin en yakın yeri.
func _between(view: HumanView, bone: int) -> float:
	var at := view.rig.at
	var near := Geometry3D.get_closest_points_between_segments(at[bone], at[bone + 1], at[bone + 3], at[bone + 4])
	return near[0].distance_to(near[1])

func test_short_steps_faster_than_tall() -> void:
	var speeds: Array[float] = []
	for height: float in [0.5, 1.0, 1.85, 2.7, 4.4, 7.25]:
		var leg := 0.7 * BodyStretch.body_scale(height)
		speeds.append(StrideRules.frequency(Tuning.SPEED_WALK * HeightRules.speed_mult(height), leg))
	for i in range(1, speeds.size()):
		check("%d. boy bir kısasından seyrek adım atar" % i, speeds[i] < speeds[i - 1])

func test_head_is_at_body_height() -> void:
	for height in HEIGHTS:
		var body := _thief(height)
		await frames(40)
		near("%.2f m ayakta" % height, _head_top(body), height, _slack(height, 0.05))
		body.wants_crouch = true
		await frames(60)
		# 1,30 m altında baş ve ayaklar zaten çömelme boyunu doldurur.
		if height > 1.3:
			near("%.2f m çömelmiş" % height, _head_top(body), body.body_height, _slack(height, 0.08))
		body.free()

## Şato sahibine özel olanlar test_castle_dwellers.gd içinde onun ölçüleriyle denenir.
func test_every_clip_stays_above_floor() -> void:
	const OWNERS: Array[String] = ["sleep", "wake", "lie_down", "search", "chase", "spot", "tired", "peek_low", "peek_high", "catch", "struck", "slammed", "knocked", "dazed", "get_up"]
	const BONES: Array[int] = [HumanRig.L_HAND, HumanRig.R_HAND, HumanRig.L_FOOT, HumanRig.R_FOOT, HumanRig.HEAD, HumanRig.HIPS]
	var methods := HumanClips.new().get_script().get_script_method_list() as Array
	for height: float in [0.5, 1.0, 1.85, 2.7, 7.25]:
		var body := _thief(height)
		var view := _view(body)
		await frames(20)
		view.set_process(false)  # kareler aşağıda beklemeden ilerletilir
		for method: Dictionary in methods:
			if method.name.begins_with("_") or method.args.size() > 0 or method.name in OWNERS:
				continue
			view.clips.hold(method.name)
			var lowest := INF
			for i in 80:
				view.animate(0.05)
				for bone in BONES:
					lowest = minf(lowest, view.rig.at[bone].y)
			check("%s, %.2f m: en alçak kemik %.2f" % [method.name, height, lowest], is_finite(lowest) and lowest > 0.0)
			view.clips.release(method.name)
			for i in 20:
				view.animate(0.05)
		body.free()

func test_height_transfer_uses_arms() -> void:
	var giver := _thief(1.85)
	var taker := _thief(1.85)
	taker.peer_id = 2
	taker.position = Vector3(0, 0, -1.5)
	taker.rotation.y = PI
	await frames(10)
	EventBus.height_flow_started.emit(1, 2)
	await frames(30)
	check("veren uzanıyor", _view(giver).clips.is_playing(&"give"))
	check("alan alıyor", _view(taker).clips.is_playing(&"receive"))
	check("verenin eli önünde", _view(giver).rig.at[HumanRig.L_HAND].z > 0.3)
	EventBus.height_changed.emit(1, 1.35)
	EventBus.height_changed.emit(2, 2.35)
	await frames(120)
	near("alanın başı 2,35 m'de", _head_top(taker), 2.35, 0.08)
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.RELEASED)
	await frames(30)
	check("bırakınca biter", not _view(giver).clips.is_playing(&"give") and not _view(taker).clips.is_playing(&"receive"))

## Boy farkı ne olursa olsun eller avuç avuca buluşur: uzun olan diz çöker, kısa olan kollarını kaldırır.
func test_hands_meet_at_any_height() -> void:
	for pair: Array in [[0.5, 7.25, 1.3], [7.25, 0.5, 2.0], [1.0, 4.4, 1.3], [1.85, 1.85, 1.0], [2.7, 1.0, 1.3]]:
		var giver := _thief(pair[0])
		var taker := _thief(pair[1], Vector3(0, 0, -pair[2]), PI)
		taker.peer_id = 2
		await frames(5)
		EventBus.height_flow_started.emit(1, 2)
		await frames(100)
		var palms := ThiefView.PALM * (BodyStretch.girth(pair[0]) + BodyStretch.girth(pair[1]))
		for side in 2:
			var gap := _bone(_view(giver), HumanRig.L_HAND + side * 4).distance_to(_bone(_view(taker), HumanRig.R_HAND - side * 4))
			check("%.2f m'den %.2f m'ye: bilekler %.2f m uzak" % [pair[0], pair[1], gap], gap < palms + 0.15)
		EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.RELEASED)
		await frames(80)
		for body: PlayerBody in [giver, taker]:
			near("%.2f m bırakınca doğrulur" % body.height, _head_top(body), body.height, _slack(body.height, 0.08))
		giver.free()
		taker.free()

## Kendi gözünden bakan dev eğilmez; kamerası gövdesiyle inmez.
func test_first_person_giant_does_not_stoop() -> void:
	var giant := _thief(7.25)
	var dwarf := _thief(0.5, Vector3(0, 0, -1.3), PI)
	dwarf.peer_id = 2
	var camera := Camera3D.new()
	giant.add_child(camera)
	camera.make_current()
	await frames(5)
	EventBus.height_flow_started.emit(1, 2)
	await frames(100)
	near("çömelmedi", _view(giant).crouch, 0.0, 0.001)

## Diz hiçbir boyda geriye kırılmaz: hep öne, çömelince öne ve dışa bakar.
func test_knees_bend_forward() -> void:
	for height: float in [0.5, 1.85, 4.4, 7.25]:
		for crouched: bool in [false, true]:
			var view := _driven(height)
			var body := view.get_parent() as PlayerBody
			body.move_input = Vector2(0, -1)
			body.wants_crouch = crouched
			var worst := INF
			for i in 180:
				await _drive(view)
				if i < 60:
					continue
				for side in 2:
					var hip := view.rig.at[HumanRig.L_UPPER_LEG + side * 3]
					var shin := view.rig.at[HumanRig.L_LOWER_LEG + side * 3] - hip
					var whole := view.rig.at[HumanRig.L_FOOT + side * 3] - hip
					var bend := shin - whole * shin.dot(whole) / whole.length_squared()
					var front := Vector3((1.0 - 2.0 * side) * (0.12 + view.crouch * 0.9), 0.0, 1.0).normalized()
					worst = minf(worst, bend.dot(front) / view.rig.leg_length)
			check("%.2f m, çömelme %s: diz en çok %.3f bacak boyu geride" % [height, crouched, -worst], worst > -0.02)
			body.free()

## Cüce tıpır tıpır, dev ağır ağır basar. Her basış ayrı duyulacak kadar aralıklıdır.
func test_dwarf_scurries_giant_plods() -> void:
	var counts: Array[int] = []
	for height: float in [0.5, 1.85, 7.25]:
		var view := _driven(height)
		var body := view.get_parent() as PlayerBody
		body.move_input = Vector2(0, -1)
		await _drive(view, 30)
		var landed: Array[int] = []
		view.foot_down.connect(func(_side: int, _at: Vector3) -> void: landed.append(Engine.get_physics_frames()))
		await _drive(view, 240)
		counts.append(landed.size())
		for i in range(1, landed.size()):
			check("%.2f m: iki basış arası %d kare" % [height, landed[i] - landed[i - 1]], landed[i] - landed[i - 1] >= 4)
		body.free()
	check("cüce 4 saniyede %d kez basar" % counts[0], counts[0] >= 28 and counts[0] <= 2 * StrideRules.MAX_FREQUENCY * 4.0 + 1)
	check("normal boy %d kez basar" % counts[1], counts[1] < counts[0] and counts[1] > counts[2])
	check("dev 4 saniyede %d kez basar" % counts[2], counts[2] >= 3 and counts[2] <= 5)

## Yavaş bilgisayarda cüce fazladan adım atmaz, basılı ayağı da yer değiştirmez.
func test_slow_frames_take_same_steps() -> void:
	const LEG := 0.15
	const SPEED := 2.4
	var counts: Array[int] = []
	for fps: int in [60, 30, 15, 10]:
		var stepper := Stepper.new()
		stepper.reach = LEG * 0.95
		stepper.step_time = 0.16
		stepper.add_foot(Vector3(0.04, 0.0, 0.0), 0.0)
		stepper.add_foot(Vector3(-0.04, 0.0, 0.0), 0.5)
		stepper.reset(Transform3D.IDENTITY)
		var landed := [0]
		stepper.foot_down.connect(func(_foot: int, _at: Vector3) -> void: landed[0] += 1)
		var slide := 0.0
		for i in range(1, fps * 4 + 1):
			var before := stepper.feet.map(func(f: Stepper.Foot) -> Vector3: return f.at if f.is_down() else Vector3.INF)
			var root := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, SPEED * i / fps))
			stepper.update(1.0 / fps, root, Vector3(0.0, 0.0, SPEED), 0.0,
					StrideRules.frequency(SPEED, LEG), StrideRules.ground_share_at(SPEED, LEG))
			for side in 2:
				if before[side] != Vector3.INF and stepper.feet[side].is_down():
					slide = maxf(slide, stepper.feet[side].at.distance_to(before[side]))
		counts.append(landed[0])
		check("%d kare/sn: basılı ayak %.2f m kaydı" % [fps, slide], slide < 0.001)
	for i in range(1, counts.size()):
		check("4 saniyede atılan adım kare hızına göre değişiyor: %s" % [counts], absi(counts[i] - counts[0]) <= 1)

## Kucaktaki kutu her boyda iki elin arasındadır. Cücenin kolları büyük kutuyu saramaz; ona boyuna göre kutu verilir.
func test_carried_box_stays_between_hands() -> void:
	for height: float in [0.5, 1.85, 7.25]:
		var box := Vector3(0.62, 0.50, 0.45) * minf(height, 1.0)
		var body := _thief(height)
		var view := _view(body)
		view.start_carry(box)
		await frames(40)
		for side in 2:
			var hand := view.carry_anchor.global_transform.affine_inverse() * _bone(view, HumanRig.L_HAND + side * 4)
			var gap := absf(hand.x) - box.x * 0.5
			check("%.2f m: bilek kutunun yanından %.2f m uzak" % [height, gap], gap > -0.02 and gap < 0.1 * BodyStretch.girth(height) + 0.05)
		body.free()

## Eşya her boyda avucun içinde durur; çağrı kesilince kollar iner.
func test_small_item_stays_in_hand() -> void:
	const BOTTLE := Vector3(0.11, 0.29, 0.12)
	for height in HEIGHTS:
		var body := _thief(height)
		var view := _view(body)
		var at := Transform3D.IDENTITY
		for i in 40:
			await get_tree().process_frame
			at = view.hold_item(BOTTLE, false, Transform3D.IDENTITY)
		var gap := _bone(view, HumanRig.R_HAND).distance_to(at.origin)
		check("%.2f m: el eşyanın tabanından %.2f m uzakta" % [height, gap], gap < 0.12 * view.girth)
		check("%.2f m: eşya avucunda dik durmuyor" % height, at.basis.y.y > 0.97)
		check("%.2f m: eşya yere battı" % height, at.origin.y > 0.0)
		check("%.2f m: eşya arkada kaldı" % height, (body.global_transform.affine_inverse() * at.origin).z < 0.0)
		for i in 5:
			await get_tree().process_frame
		check("%.2f m: el boşken kol inmedi" % height, not view.clips.is_playing(&"hold"))
		body.free()

## Uzun saat cücenin kucağında yere batmaz.
func test_large_item_stays_above_floor() -> void:
	const CLOCK := Vector3(0.66, 2.18, 0.41)
	for height in HEIGHTS:
		var body := _thief(height)
		var view := _view(body)
		var at := Transform3D.IDENTITY
		for i in 40:
			await get_tree().process_frame
			at = view.hold_item(CLOCK, true, Transform3D.IDENTITY)
		check("%.2f m: saat yerin %.2f m altında" % [height, -at.origin.y], at.origin.y > 0.0)
		check("%.2f m: kollar saati tutmuyor" % height, view.clips.is_playing(&"carry"))
		body.free()

func test_taken_item_waits_for_hand() -> void:
	const BOTTLE := Vector3(0.11, 0.29, 0.12)
	var view := _driven(1.85)
	await _drive(view)
	var shelf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.1, 1.2, -0.6))  # yan yatmış şişe
	view.take_from(shelf, shelf.origin)
	var at := view.hold_item(BOTTLE, false, Transform3D.IDENTITY)
	check("eşya el varmadan raftan ayrıldı: %s" % at, at.is_equal_approx(shelf))
	var before := at.origin
	var jump := 0.0
	for i in 48:
		await _drive(view)
		at = view.hold_item(BOTTLE, false, Transform3D.IDENTITY)
		jump = maxf(jump, at.origin.distance_to(before) * 60.0)
		before = at.origin
	check("eşya ele %.1f m/sn ile sıçradı" % jump, jump < 6.0)
	check("eşya elde dik durmuyor", at.basis.y.is_equal_approx(Vector3.UP))
	check("eşya rafta kaldı: %s" % at.origin, at.origin.distance_to(_bone(view, HumanRig.R_HAND)) < 0.3)
	view.let_go(&"throw")
	check("fırlatma oynamadı", view.clips.is_playing(&"throw") and not view.clips.is_playing(&"hold"))

## Eşya alınırken başka cebe geçilince, o cepteki eşya öncekinin rafından gelmez.
func test_other_pocket_is_not_on_shelf() -> void:
	for own: bool in [false, true]:
		var view := _driven(1.85)
		var eye := _own_eye(view) if own else null
		await _drive(view, 10)
		var seen := _in_front(eye, view) if own else Transform3D.IDENTITY
		var shelf := Transform3D(Basis.IDENTITY, Vector3(0.1, 1.2, -0.6))
		view.take_from(shelf, shelf.origin)
		view.hold_item(Vector3(0.11, 0.29, 0.12), false, seen)
		await _drive(view)
		var at := view.hold_item(Vector3(0.14, 0.21, 0.13), false, seen)
		var who := "kendi gözünden" if own else "dışarıdan"
		check("%s: cepteki eşya rafta göründü" % who, at.origin.distance_to(shelf.origin) > 0.2)
		check("%s: cepteki eşya elde değil" % who, at.origin.distance_to(_bone(view, HumanRig.R_HAND)) < 0.3)
		view.get_parent().free()

## Bakanın kendi gözü: kamera gövdenin göz hizasında.
func _own_eye(view: ThiefView) -> Camera3D:
	var camera := Camera3D.new()
	var body: PlayerBody = view.get_parent()
	body.add_child(camera)
	camera.position.y = body.eye_height()
	camera.make_current()
	return camera

## Küçük eşyanın ekranda durduğu yer.
func _in_front(eye: Camera3D, view: ThiefView) -> Transform3D:
	return eye.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0.36, -0.42, -0.62) * view.view_scale())

## Kendi gözünden, cepten çıkan eşya elle birlikte gelir ve verilen yerde durur: cücenin kısa kolu da yetişir.
func test_own_hand_reaches_item() -> void:
	for height in HEIGHTS:
		var view := _driven(height)
		var eye := _own_eye(view)
		var seen := Transform3D.IDENTITY
		for i in 40:
			await _drive(view)
			eye.position.y = (view.get_parent() as PlayerBody).eye_height()
			seen = _in_front(eye, view)
			var at := view.hold_item(Vector3.ONE * 0.2, false, seen)
			var apart := at.origin.distance_to(view.gripping_at())
			check("%.2f m: eşya elden %.2f m uzakta" % [height, apart], apart < 0.06 * view.girth)
			if i > 20:
				check("%.2f m: eşya yerinden oynadı" % height, at.is_equal_approx(seen))
		var gap := _bone(view, HumanRig.R_HAND).distance_to(seen.origin)
		check("%.2f m: el eşyaya %.2f m kala durdu" % [height, gap], gap < 0.2 * view.girth + 0.04)
		view.get_parent().free()

## Kendi gözünden de eşya elin gelmesini rafta bekler, elle birlikte gelir. Sonra kapıya uzanınca rafa geri gitmez.
func test_own_taken_item_comes_with_the_hand() -> void:
	const BOTTLE := Vector3(0.11, 0.29, 0.12)
	for height in HEIGHTS:
		var view := _driven(height)
		var eye := _own_eye(view)
		await _drive(view, 10)
		var shelf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), eye.global_position + Vector3(-0.1, -0.3, -0.9) * view.view_scale())
		view.take_from(shelf, shelf.origin)
		var at := shelf
		var nearest := INF
		for i in 36:
			at = view.hold_item(BOTTLE, false, _in_front(eye, view))
			var reached := view.gripping_at().distance_to(shelf.origin)
			if view.taken(BOTTLE) == 0.0:
				nearest = minf(nearest, reached)
				check("%.2f m: eşya el varmadan raftan ayrıldı" % height, at.is_equal_approx(shelf))
			elif view.taken(BOTTLE) == 1.0:
				var apart := at.origin.distance_to(view.gripping_at())
				check("%.2f m: gelen eşya elden %.2f m uzakta" % [height, apart], apart < 0.06 * view.girth)
			await _drive(view)
		check("%.2f m: el rafa %.2f m kala döndü" % [height, nearest], nearest < 0.45 * view.view_scale())
		check("%.2f m: eşya yerine gelmedi" % height, at.is_equal_approx(_in_front(eye, view)))
		view.reach_to(shelf.origin)
		for i in 24:
			await _drive(view)
			var apart := view.hold_item(BOTTLE, false, _in_front(eye, view)).origin.distance_to(view.gripping_at())
			check("%.2f m: başka yere uzanan el eşyayı %.2f m geride bıraktı" % [height, apart], apart < 0.06 * view.girth)
		view.get_parent().free()

## Oyundaki gibi: rafta gerçek boyunda ve yerinde bekler, gelirken küçülür, avuca küçülmüş olarak girer.
func test_own_item_shrinks_on_the_way() -> void:
	var stage := HeistStage.new()
	add_child(stage)
	await stage.open()
	var items := stage.interaction.items
	var me := stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position, HeistStage.THIEF)
	me.add_child(preload("res://gameplay/player_rig.tscn").instantiate())
	await frames(3)
	var i := stage.find(func(item: GameItem) -> bool: return not item.large and item.size[item.size.max_axis_index()] > item.view_length() * 1.2)
	var shelf := i.global_position
	items.take(1, i)
	for n in 2:
		await get_tree().process_frame
		near("%s rafta gerçek boyunda" % i.tag, i._model.scale.x, 1.0, 0.05)
		check("rafta bekler", i.global_position.distance_to(shelf) < 0.05)
	var clock := 0.0
	var before := i._model.scale.x
	while clock < 1.0:
		await get_tree().process_frame
		clock += get_process_delta_time()
		check("yolda büyüdü", i._model.scale.x < before + 0.001)
		before = i._model.scale.x
	check("elde küçük (%.2f)" % before, before < 0.9)
	check("avucunda değil, %.2f m" % stage.hand_gap(1), stage.hand_gap(1) < 0.04)

## Kendi gözünden kucağa alınan büyük eşya beklemez. Dönerek gelirken köşesi yüze girmez, el de boş rafa uzanmaz.
func test_own_large_item_does_not_wait() -> void:
	const PAINTING := Vector3(1.2, 0.8, 0.1)
	for height in HEIGHTS:
		var view := _driven(height)
		var eye := _own_eye(view)
		await _drive(view, 10)
		var seen := Transform3D(Basis(Vector3.UP, PI), eye.global_position + Vector3(0.0, -1.0, -0.5 * view.girth))
		var shelf := Transform3D(Basis.IDENTITY, seen.origin + Vector3(0.1, 0.4, -0.5))
		view.take_from(shelf, shelf.origin)
		var at := view.hold_item(PAINTING, true, seen)
		check("%.2f m: eşya raftan almadan sıçradı" % height, at.is_equal_approx(shelf))
		var before := at.origin
		for i in 33:
			await _drive(view)
			at = view.hold_item(PAINTING, true, seen)
			if i < 5:
				check("%.2f m: %d. karede bekliyor" % [height, i], at.origin.distance_to(before) > 0.0005)
			before = at.origin
			var deep := (Vector3.FORWARD * at.basis).abs().dot(PAINTING) * 0.5
			check("%.2f m: köşesi yüze girdi" % height, -at.origin.z - deep > -seen.origin.z - PAINTING.z * 0.5 - 0.001)
		check("%.2f m: yerine gelmedi" % height, at.is_equal_approx(seen))
		await _drive(view, 2)
		var hands := [_bone(view, HumanRig.L_HAND), _bone(view, HumanRig.R_HAND)]
		check("%.2f m: eller eşyanın iki yanında değil: %s" % [height, hands], absf(hands[0].y - hands[1].y) < 0.05 * view.girth)
		view.get_parent().free()

## Sapından tutulan eşya her boyda yumruğun içindedir: dışarıdan da, tutanın kendi gözünden de.
func test_handle_stays_in_the_fist() -> void:
	const SCEPTER := Vector3(0.13, 0.69, 0.13)
	var grip := HandGrip.new(HandGrip.Kind.FIST, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)), 0.013, 0.0, 0.12)
	for height in HEIGHTS:
		for own: bool in [false, true]:
			var body := _thief(height)
			var view := _view(body)
			var camera := Camera3D.new()
			if own:
				body.add_child(camera)
				camera.position.y = body.eye_height()
				camera.make_current()
			var at := Transform3D.IDENTITY
			for i in 40:
				await get_tree().process_frame
				if own:
					camera.position.y = body.eye_height()
				var near := view.view_scale()
				at = view.hold_item(SCEPTER, false, camera.global_transform * grip.scaled(near).seen(near) if own else Transform3D.IDENTITY, grip.scaled(near) if own else grip)
			var held := at * (grip.at.origin * (view.view_scale() if own else 1.0))
			var gap := view.gripping_at().distance_to(held)
			var who := "%.2f m, %s" % [height, "kendi gözünden" if own else "dışarıdan"]
			check("%s: sap yumruktan %.3f m uzakta" % [who, gap], gap < 0.02 * view.girth)
			var thumb := view.global_basis.orthonormalized() * (Basis(view.rig.turn[HumanRig.R_HAND]) * Vector3.BACK)
			check("%s: yumruk sapı çaprazlama tutuyor" % who, thumb.angle_to(at.basis.y) < deg_to_rad(8.0))
			body.free()
			if not own:
				camera.free()

## Oyundaki gibi: göz yerini aldıktan sonra eşyayı ona göre koyar, elin ona o karede yetişip yetişmediğini ölçer.
class Holder:
	extends Node
	const GRIP := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0))
	var view: ThiefView
	var eye: PlayerRig
	var large := false
	var worst := 0.0

	func _init() -> void:
		process_priority = 100

	func _process(_delta: float) -> void:
		var seen := eye.camera.global_transform
		if not large:
			var near := view.view_scale()
			var grip := HandGrip.new(HandGrip.Kind.FIST, GRIP, 0.013, 0.0, 0.12).scaled(near)
			seen *= grip.seen(near)
			view.hold_item(Vector3(0.13, 0.69, 0.13), false, seen, grip)
			worst = maxf(worst, view.gripping_at().distance_to(seen * grip.at.origin))
			return
		# Kucaktaki eşya gövdeyle döner, yukarı aşağı bakınca yerinde kalır.
		var turn := Basis(Vector3.UP, (view.get_parent() as Node3D).rotation.y + PI)
		var size := Vector3(0.6, 0.4, 0.4) * view.girth
		seen = Transform3D(turn, seen.origin + turn * Vector3(0.0, -0.3 * minf(view.view_scale(), 1.0) - size.y, 0.6 * view.girth))
		view.hold_item(size, true, seen)
		worst = maxf(worst, view.carry_anchor.global_position.distance_to(seen.origin + Vector3.UP * size.y * 0.5))

func test_own_hands_keep_up_with_item() -> void:
	for height: float in [0.5, 1.85, 4.4]:
		var body := _thief(height)
		var holder := Holder.new()
		holder.view = _view(body)
		holder.eye = preload("res://gameplay/player_rig.tscn").instantiate()
		body.add_child(holder.eye)
		holder.eye.controls_enabled = false
		await frames(2)
		add_child(holder)
		for large: bool in [false, true]:
			holder.large = large
			await process_frames(20)
			for motion: String in ["koşarken", "dönerken", "başını eğip kaldırırken", "zıplarken"]:
				body.move_input = Vector2(1, 0) if motion == "koşarken" else Vector2.ZERO
				body.wants_run = true
				body.wants_jump = motion == "zıplarken"
				await process_frames()
				holder.worst = 0.0
				for i in 25:
					if motion == "dönerken":
						holder.eye._turn_left = 0.06
					elif motion == "başını eğip kaldırırken":
						holder.eye._pitch = 0.6 * sin(i * 0.12)
					await get_tree().process_frame
				check("%.2f m, %s, büyük %s: kollar eşyadan %.1f cm geride" % [height, motion, large, holder.worst * 100.0],
						holder.worst < 0.02 * holder.view.girth)
				body.wants_jump = false
				holder.eye._pitch = 0.0
				await frames(10)
		holder.free()
		body.free()

func test_receives_until_last_giver_stops() -> void:
	var taker := _thief(1.5)
	for id: int in [2, 3]:
		var giver := _thief(1.85)
		giver.peer_id = id
		giver.position = Vector3(id - 2.5, 0, -1.2)
		EventBus.height_flow_started.emit(id, 1)
	EventBus.height_flow_stopped.emit(2, 1, EventBus.HeightStop.RELEASED)
	check("ikinci arkadaş vermeye devam ediyor", _view(taker).clips.is_playing(&"receive"))
	EventBus.height_flow_stopped.emit(3, 1, EventBus.HeightStop.RELEASED)
	check("son arkadaş da bıraktı", not _view(taker).clips.is_playing(&"receive"))

func test_caught_then_freed() -> void:
	var body := _thief(1.85)
	EventBus.player_caught.emit(1)
	await frames(20)
	check("havada çırpınıyor", _view(body).clips.is_playing(&"caught"))
	await frames(80)
	check("zindan duruşu", _view(body).clips.is_playing(&"jailed"))
	EventBus.player_freed.emit(1)
	await frames(2)
	check("seviniyor", _view(body).clips.is_playing(&"cheer") and not _view(body).clips.is_playing(&"jailed"))

func _friends(mine: float, theirs: float) -> Array[PlayerBody]:
	var out: Array[PlayerBody] = [_thief(mine), _thief(theirs, Vector3(0, 0, -0.9), PI)]
	out[0].peer_id = 1
	out[1].peer_id = 2
	return out

func test_stun_lasts_as_long_as_told() -> void:
	var pair := _friends(1.85, 1.3)
	var view := _view(pair[0])
	await frames(5)
	for body in pair:
		_view(body).set_process(false)
	EventBus.player_stunned.emit(1, 2, 1.0)
	_animate(view, 0.7)
	EventBus.player_stunned.emit(1, 2, 1.0)
	_animate(view, 0.8)
	check("ikinci eşya süreyi uzattı", view.clips.is_playing(&"stunned"))
	_animate(view, 0.3)
	check("süre dolunca kendine gelir", not view.clips.is_playing(&"stunned") and view.clips.is_playing(&"come_round"))
	_animate(view, 1.2)
	check("hareket bitti", view.clips.is_idle())

func test_prankster_laughs_a_moment_later() -> void:
	var pair := _friends(1.85, 1.3)
	var mine := _view(pair[0])
	var theirs := _view(pair[1])
	await frames(5)
	for view: ThiefView in [mine, theirs]:
		view.set_process(false)
	EventBus.player_stunned.emit(2, 1, 1.5)
	_animate(mine, 0.2)
	check("hemen gülmez", not mine.clips.is_playing(&"laugh"))
	_animate(mine, 0.4)
	_animate(theirs, 0.6)
	check("şakayı yapan güler", mine.clips.is_playing(&"laugh"))
	check("eşyayı yiyen gülmez", not theirs.clips.is_playing(&"laugh"))
	EventBus.player_stunned.emit(1, 2, 1.0)
	_animate(mine, 0.6)
	_animate(theirs, 0.6)
	check("gülerken eşya yiyenin gülmesi kesilir", not mine.clips.is_playing(&"laugh"))
	check("kendisi sersemken gülmez", not theirs.clips.is_playing(&"laugh"))
	EventBus.player_stunned.emit(1, 1, 1.0)
	_animate(mine, 2.0)
	check("kendi eşyası başına düşen gülmez", not mine.clips.is_playing(&"laugh"))

## Üst gövde itildiği yana savrulur, sonra yine dikleşir.
func test_shoved_body_leans_with_push() -> void:
	for height: float in [0.5, 1.85, 7.25]:
		var body := _thief(height)
		var view := _view(body)
		await frames(5)
		view.set_process(false)
		for way: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
			_animate(view, 2.5)
			EventBus.player_shoved.emit(1, 2, way * 4.0)
			var farthest := 0.0
			for i in 12:
				view.animate(1.0 / 30.0)
				farthest = maxf(farthest, _tilt(view, way))
			check("%.2f m, %s: gövde %.0f derece yattı" % [height, way, farthest], farthest > 12.0)
		_animate(view, 2.5)
		for way: Vector3 in [Vector3.FORWARD, Vector3.LEFT]:
			var left := _tilt(view, way)
			check("%.2f m, %s: dengesini buldu, %.0f derece" % [height, way, left], absf(left) < 9.0)
		body.free()

## Kalçadan başa giden doğrunun o yana yatması (derece).
func _tilt(view: HumanView, way: Vector3) -> float:
	var spine := _bone(view, HumanRig.HEAD) - _bone(view, HumanRig.HIPS)
	return rad_to_deg(atan2(spine.dot(way), spine.y))

## Cüce devi bacağından, dev cüceyi başından iter; eller arkadaşının gövdesine doğru gider.
func test_shove_aims_at_friend() -> void:
	var heights: Array[float] = []
	for theirs: float in [0.5, 1.85, 4.4]:
		var pair := _friends(1.85, theirs)
		var view := _view(pair[0])
		await frames(5)
		view.set_process(false)
		EventBus.player_shoved.emit(2, 1, Vector3(0, 0, -4))
		_animate(view, 0.13)
		heights.append((_bone(view, HumanRig.L_HAND).y + _bone(view, HumanRig.R_HAND).y) * 0.5)
		check("%.2f m arkadaşa uzandı" % theirs, -_bone(view, HumanRig.L_HAND).z > 0.35)
		for body in pair:
			body.free()
	check("cüceye aşağı uzanır: %.2f < %.2f" % [heights[0], heights[1]], heights[0] < heights[1] - 0.2)
	check("deve yukarı uzanır: %.2f > %.2f" % [heights[2], heights[1]], heights[2] > heights[1] + 0.2)

## Kendi gözünden: iten, kollarını kadrajda görür; cücenin kısa kolu da yetişir.
func test_own_hands_are_seen_shoving() -> void:
	for height: float in [0.5, 1.0, 1.85, 7.25]:
		var body := _thief(height)
		var view := _view(body)
		var camera := Camera3D.new()
		camera.position.y = body.eye_height()
		body.add_child(camera)
		camera.make_current()
		await frames(5)
		view.set_process(false)
		EventBus.player_shoved.emit(2, 1, Vector3(0, 0, -4))
		_animate(view, 0.17)
		for bone: int in [HumanRig.L_HAND, HumanRig.R_HAND]:
			var seen := camera.global_transform.affine_inverse() * _bone(view, bone)
			var down := rad_to_deg(atan2(-seen.y, -seen.z))
			check("%.2f m: el gözün %.0f derece altında" % [height, down], seen.z < 0.0 and down < 45.0)
			check("%.2f m: el gözün dibinde, %.2f m" % [height, -seen.z], -seen.z > 0.35 * view.girth)
		_animate(view, 1.0)
		body.free()

## Kapağı tutan kısa oyuncu ellerini kendi gözünden de görür.
func test_own_hands_are_seen_on_held_door() -> void:
	for height: float in [0.5, 0.9, 1.85]:
		var body := _thief(height)
		var view := _view(body)
		var camera := Camera3D.new()
		camera.position.y = body.eye_height()
		body.add_child(camera)
		camera.make_current()
		await frames(5)
		EventBus.hide_held.emit(4, 1, Vector3(0.0, height * 0.68, -0.35 - height * 0.12))
		await frames(60)
		for bone: int in [HumanRig.L_HAND, HumanRig.R_HAND]:
			var seen := camera.global_transform.affine_inverse() * _bone(view, bone)
			var down := rad_to_deg(atan2(-seen.y, -seen.z))
			check("%.2f m: el gözün %.0f derece altında" % [height, down], seen.z < 0.0 and down < (45.0 if height < 1.0 else 56.0))
		body.free()

## Kendi gözünden: çömelince de gövdesi gözün altında kalır, yakındaki elleri görüşün altına iner ama kaybolmaz.
func test_own_body_stays_out_of_sight() -> void:
	const CHEST_LID := Vector3(0.0, 0.95, -0.35)
	for height: float in [0.5, 0.9, 1.2, 1.5, 1.85]:
		for crouched: bool in [false, true]:
			for act: String in ["tutar", "verir", "alır"]:
				var pair := _friends(height, 1.6)
				var body := pair[0]
				body.set_physics_process(false)
				if crouched:
					body.body_height = height * 0.6
				var view := _view(body)
				var camera := Camera3D.new()
				camera.position.y = body.eye_height()
				body.add_child(camera)
				camera.make_current()
				await frames(10)
				match act:
					"tutar": EventBus.hide_held.emit(4, 1, CHEST_LID)
					"verir": EventBus.height_flow_started.emit(1, 2)
					"alır": EventBus.height_flow_started.emit(2, 1)
				await frames(60)
				var who := "%.2f m, %s%s" % [height, "çömelip " if crouched else "", act]
				var seen := camera.global_transform.affine_inverse()
				var neck := seen * _bone(view, HumanRig.HEAD)
				check("%s: boynu gözün %.2f m altında" % [who, -neck.y], neck.y < -0.2 * view.girth)
				for bone: int in [HumanRig.L_HAND, HumanRig.R_HAND]:
					var hand := seen * _bone(view, bone)
					var tip := (hand.y + 0.12 * view.girth) / -hand.z
					check("%s: eli gözün %.2f m önünde, ucu %.2f" % [who, -hand.z, tip], hand.z < -0.15 * view.girth and tip < -0.3)
					check("%s: eli kadrajda, %s" % [who, hand], height > 1.6 or -hand.y < -hand.z * 1.7)
				for friend in pair:
					friend.free()

## Kapağı tutanın elleri, içeriden zorlanınca da kapağın üstünde kalır.
func test_hands_stay_on_held_door() -> void:
	for height: float in [0.5, 1.85, 4.4]:
		var body := _thief(height)
		var view := _view(body)
		var grip := Vector3(0.0, minf(height * 0.68, 1.5), -0.10 - height * 0.2)
		await frames(5)
		EventBus.hide_held.emit(4, 1, grip)
		await frames(75)
		for state: int in [0, HideSpot.PUSHING, 0]:
			EventBus.hide_state_changed.emit(4, state)
			equal("%.2f m: zorlanınca sarsılır" % height, view.clips.is_playing(&"hold_shut_hard"), state != 0)
			var farthest := 0.0
			for i in 40:
				await get_tree().process_frame
				var middle := (_bone(view, HumanRig.L_HAND) + _bone(view, HumanRig.R_HAND)) * 0.5
				farthest = maxf(farthest, middle.distance_to(grip))
			check("%.2f m: eller kapaktan en çok %.2f m uzakta" % [height, farthest], farthest < 0.10 + 0.08 * view.girth)
		EventBus.hide_held.emit(4, 0, Vector3.ZERO)
		await frames(40)
		check("%.2f m: bıraktı" % height, view.clips.is_idle() and _bone(view, HumanRig.L_HAND).y < height * 0.6)
		body.free()

## Dolabın kanadı içeriden itilip aralanınca üstündeki el de onunla gelir, öbürü yerinde kalır.
func test_hands_ride_on_moving_door() -> void:
	var body := _thief(1.85)
	var view := _view(body)
	var marker := LevelMarker.new()
	marker.kind = LevelMarker.Kind.HIDE
	marker.id = 4
	marker.position = Vector3(0, 0, -0.9)
	marker.add_to_group(LevelMarker.GROUPS[LevelMarker.Kind.HIDE])
	var leaves: Array[Node3D] = []
	for part: String in ["wardrobe_door_left", "wardrobe_door_right"]:
		var leaf := Node3D.new()
		leaf.name = part
		leaf.position = Vector3(-0.55 if leaves.is_empty() else 0.55, 0.1, 0.42)
		marker.add_child(leaf)
		leaves.append(leaf)
	add_child(marker)
	await frames(5)
	view.set_process(false)
	EventBus.hide_held.emit(4, 1, Vector3(0, 1.3, -0.48))
	_animate(view, 1.0)
	near("eller motorun kare hızına bakmadan kapağa varır", view._shut, 1.0, 0.001)
	var before := [_bone(view, HumanRig.L_HAND), _bone(view, HumanRig.R_HAND)]
	leaves[0].rotation.y = -0.3
	view.animate(0.001)
	var moved := [_bone(view, HumanRig.L_HAND).z - before[0].z, _bone(view, HumanRig.R_HAND).z - before[1].z]
	near("sol el kapakla gelir", moved[0], 0.38 * sin(0.3), 0.04)
	near("sağ el yerinde", moved[1], 0.0, 0.01)
	marker.free()
	EventBus.hide_held.emit(4, 1, Vector3(0, 1.3, -0.48))
	view.animate(0.03)
	check("kapağı olmayan yerde de tutar", view.clips.is_playing(&"hold_shut"))
	body.free()

## Dolabın kapağı gövdenin ortasından 0,42 m ileride. Çömelerek giren de içeride doğrulur, kapaktan taşmaz.
func test_hides_upright_in_wardrobe() -> void:
	const DOOR := 0.42
	for height: float in [0.5, 1.0, 1.85, 2.0]:
		var body := _thief(height)
		var view := _view(body)
		await frames(10)
		body.set_physics_process(false)  # saklananın fiziği durur, gövdesi çömelmiş kalır
		body.body_height = height * 0.6
		view.set_process(false)  # kareler aşağıda beklemeden ilerletilir
		_animate(view, 1.0)
		check("%.2f m: çömelik" % height, view.crouch > 0.2)
		EventBus.hide_entered.emit(4, 1)
		_animate(view, 1.0)
		check("%.2f m: başı yukarıda, %.2f" % [height, _head_top(body)], _head_top(body) > height * 0.93)
		for state: int in [0, HideSpot.AJAR, HideSpot.HOLDING, HideSpot.WINDED, HideSpot.PUSHING]:
			EventBus.hide_state_changed.emit(4, state)
			_animate(view, 1.0)
			for bone: int in [HumanRig.HEAD, HumanRig.L_HAND, HumanRig.R_HAND]:
				var ahead := -_bone(view, bone).z
				# Kapak kapalıyken eldivenin payı da içeride kalır.
				var room := DOOR if state == HideSpot.AJAR else DOOR - 0.08
				check("%.2f m, durum %d: %d. kemik %.2f m ileride" % [height, state, bone, ahead], ahead < room)
		EventBus.hide_exited.emit(4, 1)
		_animate(view, 1.0)
		check("%.2f m: çıkınca yine çömelik" % height, view.crouch > 0.2)
		body.free()

## Askıdan seçilen şapka kazağın rengini değiştirmez; aynı şapka yeniden kurulmaz.
func test_wears_the_hat_from_the_rack() -> void:
	var view := _view(_thief(1.75))
	view.dress(1)
	equal("seçmeyen kendi sırasının şapkasını takar", view.hat, ThiefView.HATS[1])
	var first := view._hat_node
	EventBus.lobby_changed.emit()
	view.dress(1)
	check("lobide başka bir şey değişince şapkası yerinde kalır", view._hat_node == first)
	view.dress(1, 4)
	equal("askıdan seçilen", view.hat, ThiefView.HATS[4])
	equal("rengi aynı", view.color, ThiefView.COLORS[1])
	equal("başında tek şapka var", view.bone_socket(&"Head").get_children(), [view._hat_node])
	await get_tree().create_timer(ThiefView.HAT_POP + 0.2).timeout
	near("başına oturur", view._hat_node.scale.x, 1.0, 0.01)

## Yatağın altında her boyda yere serilir, başı gövdenin durduğu noktadadır. Bakınırken yalnızca başı döner, şapkası oraya sığmaz.
func test_lies_flat_under_the_bed() -> void:
	var bed := HideSpot.new()
	bed.tag = &"bed"
	bed.spot_id = 4
	add_child(bed)
	for height: float in [0.3, 0.6, 1.0, Tuning.HIDE_MAX[&"bed"]]:
		var body := _thief(height)
		var view := _view(body)
		view.dress(2)
		await frames(5)
		body.set_physics_process(false)
		view.set_process(false)
		view.hide_in(bed)
		for look: float in [0.0, 1.5]:
			body.rotation.y = bed.facing() + look
			_animate(view, 1.0)
			var who := "%.2f m, %.1f radyan yana bakarken" % [height, look]
			var head := _bone(view, HumanRig.HEAD)
			near(who + " başı yerinde", Vector2(head.x, head.z).length(), 0.0, 0.10)
			check(who + " gövdesi yerde", _bone(view, HumanRig.HIPS).y < 0.21 * view.girth)
			for side in 2:
				check(who + " eli yerde", look > 0.0 or _bone(view, HumanRig.L_HAND + side * 4).y < 0.17 * view.girth)
				var foot := _bone(view, HumanRig.L_FOOT + side * 3)
				check(who + " ayakları arkasında: %s" % foot, foot.z < head.z and absf(foot.x) < 0.2 + height * 0.1)
			var facing := view.global_basis * (view.rig.turn[HumanRig.HEAD] * Vector3.BACK)
			equal(who + " başı döner: %s" % facing, facing.x > 0.7, look > 0.0)
		check("%.2f m: şapkası çıkar" % height, not view.bone_socket(&"Head").get_child(0).visible)
		EventBus.hide_exited.emit(4, 1)
		_animate(view, 1.0)
		check("%.2f m: çıkınca doğrulur" % height, _head_top(body) > height * 0.93)
		check("%.2f m: şapkasını takar" % height, view.bone_socket(&"Head").get_child(0).visible)
		body.free()

func _animate(view: ThiefView, seconds: float) -> void:
	for i in ceili(seconds * 30.0):
		view.animate(1.0 / 30.0)

func test_breath_shows_in_wardrobe() -> void:
	var body := _thief(1.85)
	var view := _view(body)
	EventBus.hide_entered.emit(4, 1)
	await frames(40)
	var moved := {}
	for state: int in [0, HideSpot.HOLDING, HideSpot.WINDED]:
		EventBus.hide_state_changed.emit(4, state)
		var from := view.clips.time_of(&"hide_wardrobe")
		await frames(30)
		moved[state] = view.clips.time_of(&"hide_wardrobe") - from
	near("nefesini tutunca donar", moved[HideSpot.HOLDING], 0.0, 0.001)
	check("soluk soluğayken hızlanır", moved[HideSpot.WINDED] > moved[0] * 1.5)
	EventBus.hide_state_changed.emit(5, HideSpot.AJAR)
	check("başka dolabın kapağı onu ilgilendirmez", not view.clips.is_playing(&"hide_peek"))
	EventBus.hide_state_changed.emit(4, HideSpot.AJAR)
	check("kapağı aralayınca bakar", view.clips.is_playing(&"hide_peek"))
	EventBus.hide_state_changed.emit(4, 0)
	check("kapatınca bakmaz", not view.clips.is_playing(&"hide_peek"))

func test_teleport_takes_feet_along() -> void:
	var view := _driven(1.85)
	var body := view.get_parent() as PlayerBody
	await _drive(view, 10)
	body.teleport(Vector3(30, 0, 12))
	await _drive(view, 4)
	for foot in view.stepper.feet:
		check("ayak yeni yerde", foot.at.distance_to(body.global_position) < 0.4)

func test_first_person_hides_head_keeps_shadow() -> void:
	var body := _thief(1.85)
	var camera := Camera3D.new()
	body.add_child(camera)
	camera.make_current()
	await frames(5)
	var view := _view(body)
	var mesh: MeshInstance3D = view.rig.skeleton.get_node("Body")
	check("asıl gövde kendi kamerasında görünmez", camera.cull_mask & mesh.layers == 0)
	equal("ama gölgesi düşer", mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	for light: Light3D in [OmniLight3D.new(), SpotLight3D.new(), DirectionalLight3D.new()]:
		check("ışık onu görür", light.light_cull_mask & light.shadow_caster_mask & mesh.layers != 0)
		light.free()
	check("boyun kameranın arkasında", (body.global_transform.affine_inverse() * _bone(view, HumanRig.HEAD)).z > 0.05)
