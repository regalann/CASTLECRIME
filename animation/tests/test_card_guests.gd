extends TestCase
## Kâğıt masasının misafirleri: kedi ve kaz sandalyede mi, kâğıtları ortada mı, attığı kâğıt masaya değiyor mu.

const STEP := 1.0 / 60.0
const TABLE := SeatPose.TABLE_TOP
## Sandalyenin yerdeki yeri: +Z masaya bakar, burada dünyanın +X'i.
const PLACE := Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(2.0, 0.0, 1.0))

func after_each() -> void:
	for child in get_children():
		child.free()

func _guest(chair: int) -> CardGuest:
	var guest := CardGuest.new(chair)
	guest.transform = PLACE
	add_child(guest)
	guest.view.set_process(false)  # kareler _pass() ile ilerler
	guest.view._clock = 3.0        # kedi esnemez
	if guest.view is GooseGuest:
		guest.view._glance_in = INF  # kaz başını rastgele çevirmez
	await frames(2)
	return guest

func _pass(guest: CardGuest, seconds: float) -> void:
	guest.view.grown = 1.0  # belirmesi bitmiş
	for i in roundi(seconds / STEP):
		guest.view.animate(STEP)

## Görüntünün içindeki bir noktanın sandalyeye göre yeri: y yerden, z masaya doğru.
func _seen(guest: CardGuest, point: Vector3) -> Vector3:
	return PLACE.affine_inverse() * (guest.view.global_transform * point)

func test_cat_and_goose_take_turns() -> void:
	check("0 kedi", (await _guest(0)).view is CatGuest)
	check("1 kaz", (await _guest(1)).view is GooseGuest)
	check("2 kedi", (await _guest(2)).view is CatGuest)

func test_they_sit_on_the_chair_and_see_the_table() -> void:
	for chair in 2:
		var guest := await _guest(chair)
		_pass(guest, 1.0)
		var rig: PoseRig = guest.view.rig
		var hips := _seen(guest, rig.at[0])
		var head := _seen(guest, rig.at[rig._names.find(&"Head")])
		check("%d: kalçası oturma yerinin hemen üstünde (%.2f)" % [chair, hips.y], hips.y > SeatPose.SEAT + 0.05 and hips.y < SeatPose.SEAT + 0.22)
		check("%d: sandalyenin ortasında" % chair, absf(hips.x) < 0.05 and absf(hips.z) < 0.15)
		check("%d: başı masanın üstünde (%.2f)" % [chair, head.y], head.y > TABLE + 0.10)
		check("%d: masanın üstüne yatmıyor" % chair, head.z < SeatPose.TABLE_EDGE)

func test_cards_are_held_up_and_turned_to_the_holder() -> void:
	for chair in 2:
		var guest := await _guest(chair)
		_pass(guest, 0.5)
		check("%d: kâğıt yokken yelpaze görünmez" % chair, not guest.view.cards.visible)
		guest.hold_cards(13)
		_pass(guest, 1.0)
		var cards: CardFan = guest.view.cards
		var at := _seen(guest, cards.position)
		equal("%d: hepsi elinde" % chair, cards.count, 13)
		check("%d: kâğıtlar görünür" % chair, cards.visible)
		check("%d: masanın üstünde (%.2f)" % [chair, at.y], at.y > TABLE and at.y < TABLE + 0.45)
		check("%d: gövdesinin önünde (%.2f)" % [chair, at.z], at.z > 0.2 and at.z < 0.75)
		check("%d: yüzü tutana bakar" % chair, cards.basis.z.normalized().dot(Vector3.BACK) < -0.8)
		guest.hold_cards(0)
		_pass(guest, 0.5)
		check("%d: bitince kaybolur" % chair, not cards.visible)

func test_played_card_reaches_the_table() -> void:
	for chair in 2:
		var guest := await _guest(chair)
		guest.hold_cards(4)
		_pass(guest, 1.0)
		var rig: PoseRig = guest.view.rig
		var tip := rig._names.find(&"RightFrontPaw" if chair == 0 else &"Beak")
		var before := _seen(guest, rig.at[tip])
		guest.reach_to(PLACE * Vector3(0.0, TABLE, 1.15))
		var farthest := before
		for i in 60:
			guest.view.animate(STEP)
			var now := _seen(guest, rig.at[tip])
			if now.z > farthest.z:
				farthest = now
			check("%d: masanın içine girmez (%.2f)" % [chair, now.y], now.z < SeatPose.TABLE_EDGE or now.y > TABLE - 0.01)
		check("%d: masanın üstüne uzanır (%.2f)" % [chair, farthest.z], farthest.z > SeatPose.TABLE_EDGE + 0.06 and farthest.z > before.z + 0.03)
		check("%d: masaya değer (%.2f)" % [chair, farthest.y], farthest.y < TABLE + 0.2)
		near("%d: sonra yerine döner" % chair, _seen(guest, rig.at[tip]).distance_to(before), 0.0, 0.12)

func test_castle_cat_does_not_wake_the_guest() -> void:
	var guest := await _guest(0)
	_pass(guest, 0.5)
	EventBus.cat_state_changed.emit(0, EventBus.CatState.DRINKING)
	_pass(guest, 0.5)
	check("oturmaya devam eder", _seen(guest, guest.view.rig.at[QuadRig.HEAD]).y > TABLE + 0.10)
