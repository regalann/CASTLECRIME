extends TestCase
## Kâğıt masasında oturma: cüceden deve herkes sandalyede mi, masayı görüyor mu, elleri ve kâğıtları yerinde mi.

const HEIGHTS: Array[float] = [0.5, 0.8, 1.0, 1.1, 1.4, 1.85, 2.7, 4.4, 7.25]
const PLAYER := preload("res://animation/thief_player.tscn")
const RIG := preload("res://gameplay/player_rig.tscn")
## Üstteki sandalye: +Z masaya bakar, burada dünyanın +X'i.
const SEAT := Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(2.0, SeatPose.SEAT, 1.0))

func after_each() -> void:
	for child in get_children():
		child.free()

func _thief(height: float) -> ThiefView:
	var body: PlayerBody = PLAYER.instantiate()
	body.reset_height(height)
	body.body_height = height
	add_child(body)
	body.set_physics_process(false)
	body.global_position = Vector3(2.0, 0.0, 1.0)
	body.rotation.y = -PI * 0.5
	await frames(3)
	var view: ThiefView = body.get_node("ThiefView")
	view.set_process(false)  # kareler _pass() ile ilerler
	return view

func _pass(view: ThiefView, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		view.animate(1.0 / 60.0)

## Kemiğin sandalyeye göre yeri: y yerden, z masaya doğru.
func _at(view: ThiefView, bone: int) -> Vector3:
	return SEAT.affine_inverse() * (view.global_transform * view.rig.at[bone]) + Vector3.UP * SeatPose.SEAT

func test_everyone_fits_the_chair() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		view.sit_on(SEAT)
		_pass(view, 1.0)
		var hips := _at(view, HumanRig.HIPS)
		check("%.2f m: kalçası sandalyenin üstünde (%s)" % [height, hips], absf(hips.x) < 0.02 and hips.z > -0.02 and hips.z < 0.2)
		if height < SeatPose.STANDS.x:
			check("%.2f m: ayakta" % height, hips.y > SeatPose.SEAT + view.rig.leg_length * 0.9)
		else:
			near("%.2f m: oturuyor" % height, hips.y, SeatPose.SEAT + SeatPose.BUTT * view.girth, 0.02)
		for side in 2:
			var ankle := _at(view, HumanRig.L_FOOT + side * 3)
			check("%.2f m: ayağı yere batmıyor (%.2f)" % [height, ankle.y], ankle.y > view.rig.ankle_height - 0.02)
			if height > 1.8:
				near("%.2f m: ayağı yerde" % height, ankle.y, view.rig.ankle_height, 0.02)
			var knee := _at(view, HumanRig.L_LOWER_LEG + side * 3)
			var under_table := knee.z > SeatPose.TABLE_EDGE and absf(knee.x) < 0.8
			check("%.2f m: dizi masayı delmiyor (%s)" % [height, knee], not under_table or knee.y < 0.6)
		view.get_parent().free()

func test_everyone_sees_over_the_table() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		view.sit_on(SEAT)
		_pass(view, 1.0)
		var eye := view.seated_eye()
		check("%.2f m: gözü masanın üstünde (%.2f)" % [height, eye.y], eye.y > SeatPose.TABLE_TOP + 0.15)
		var neck := view.global_transform * view.rig.at[HumanRig.HEAD]
		var face := neck + Vector3(SeatPose.FACE_AHEAD * view.girth, view._head_height() - SeatPose.EYE_BELOW_TOP, 0.0)
		# Boyun, dev aşağı baktıkça biraz öne gelir; kamera onunla oynamaz.
		check("%.2f m: seated_eye başının olduğu yerde (%.3f)" % [height, eye.distance_to(face)], eye.distance_to(face) < 0.11 * view.girth)
		view.get_parent().free()

func test_hands_and_cards() -> void:
	for height in HEIGHTS:
		var view: ThiefView = await _thief(height)
		view.sit_on(SEAT)
		view.hold_cards(9)
		_pass(view, 1.0)
		var right := _at(view, HumanRig.R_HAND)
		if height >= 1.1:
			check("%.2f m: sağ eli masada (%s)" % [height, right], absf(right.y - SeatPose.TABLE_TOP) < 0.12 * view.girth and right.z > SeatPose.TABLE_EDGE - 0.05)
		else:  # kolu yetişmez, eli yanında durur
			check("%.2f m: sağ eli masanın içinde değil (%s)" % [height, right], right.z < SeatPose.TABLE_EDGE)
		var cards: CardFan = view.get_node("Cards")
		check("%.2f m: kâğıtlar görünüyor" % height, cards.visible and cards.count == 9)
		var at := SEAT.affine_inverse() * cards.global_position + Vector3.UP * SeatPose.SEAT
		check("%.2f m: kâğıtlar masanın üstünde (%s)" % [height, at], at.y > SeatPose.TABLE_TOP and at.x > 0.0)
		check("%.2f m: masadakiler yalnızca arkalarını görüyor" % height, cards.global_basis.z.normalized().x < -0.75)
		check("%.2f m: dik duruyor" % height, cards.global_basis.y.normalized().y > 0.6)
		view.hold_cards(0)
		_pass(view, 0.1)
		check("%.2f m: kâğıdı bitince yelpaze yok" % height, not cards.visible)
		view.get_parent().free()

func test_card_count_is_clamped() -> void:
	var fan := CardFan.new()
	add_child(fan)
	for count: int in [1, 4, 13]:
		fan.count = count
		equal("%d kâğıt" % count, fan.mesh.surface_get_array_len(0), 24 * count)
	fan.count = 40
	equal("bir elde en çok 13", fan.count, 13)
	fan.count = -1
	check("eksi olmaz", fan.count == 0 and not fan.visible)

## Boy masada da verilir: sınırdan geçen oturur ya da kalkar, arada ışınlanmaz.
func test_growing_at_the_table() -> void:
	var view: ThiefView = await _thief(0.6)
	view.sit_on(SEAT)
	_pass(view, 1.0)
	var body: PlayerBody = view.get_parent()
	var before := view.seated_eye()
	var jump := 0.0
	for i in 240:
		body.height = move_toward(body.height, 1.4, 0.8 / 200.0)
		body.body_height = body.height
		view.animate(1.0 / 60.0)
		jump = maxf(jump, view.seated_eye().distance_to(before))
		before = view.seated_eye()
	check("göz bir karede en çok 4 cm oynuyor (%.3f)" % jump, jump < 0.04)
	near("uzayınca oturdu", _at(view, HumanRig.HIPS).y, SeatPose.SEAT + SeatPose.BUTT * view.girth, 0.03)

func test_standing_up() -> void:
	var view: ThiefView = await _thief(1.85)
	view.sit_on(SEAT)
	view.hold_cards(4)
	_pass(view, 1.0)
	view.stand_up()
	_pass(view, 1.0)
	check("kalkınca ayakta", view.rig.at[HumanRig.HIPS].y > view.rig.hips_height * 0.93)
	check("kalkınca kâğıdı kalmaz", not (view.get_node("Cards") as CardFan).visible)
	view.sit_on(SEAT)
	_pass(view, 0.5)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 1)
	_pass(view, 1.0)
	check("yola çıkınca kalkar", view.rig.at[HumanRig.HIPS].y > view.rig.hips_height * 0.93)

func test_emotes_at_the_table() -> void:
	var view: ThiefView = await _thief(1.85)
	view.sit_on(SEAT)
	_pass(view, 1.0)
	EventBus.player_emoted.emit(1, &"twerk")
	check("sandalyede twerk yok", not view.clips.is_playing(&"twerk"))
	EventBus.player_emoted.emit(1, &"middle_finger")
	_pass(view, 1.2)
	near("emote yaparken de oturuyor", _at(view, HumanRig.HIPS).y, SeatPose.SEAT + SeatPose.BUTT * view.girth, 0.03)
	check("eli havada", _at(view, HumanRig.R_HAND).y > SeatPose.TABLE_TOP + 0.2)

## Sandalyeye konan gövde yerinden oynar ama adım sesi çıkmaz.
func test_no_footsteps_while_seated() -> void:
	var view: ThiefView = await _thief(1.85)
	view.sit_on(SEAT)
	var steps: Array[int] = [0]
	view.foot_down.connect(func(_side: int, _at_point: Vector3) -> void: steps[0] += 1)
	(view.get_parent() as Node3D).global_position += Vector3(0.4, 0.3, 0.0)
	for i in 40:
		view.motion.sample(1.0 / 60.0, true)
		view.animate(1.0 / 60.0)
	equal("adım yok", steps[0], 0)

func test_own_view_at_the_table() -> void:
	for height: float in [0.5, 1.85, 7.25]:
		var view: ThiefView = await _thief(height)
		var body: PlayerBody = view.get_parent()
		var rig: PlayerRig = RIG.instantiate()
		body.add_child(rig)
		rig.camera.make_current()
		view.sit_on(SEAT)
		view.hold_cards(5)
		for i in 40:
			rig.lean = view.seated_eye() - body.global_position - Vector3.UP * body.eye_height()
			await frames(1)
			view.animate(1.0 / 60.0)
		check("%.2f m: kamera gözünde (%.3f)" % [height, rig.camera.global_position.distance_to(view.seated_eye())], rig.camera.global_position.distance_to(view.seated_eye()) < 0.03)
		check("%.2f m: başı kamerayı kapatmıyor" % height, view._first_person)
		check("%.2f m: kendi yelpazesini görmüyor" % height, not (view.get_node("Cards") as CardFan).visible)
		body.free()
