extends TestCase
## Şato sahibi ve kedi: duruma uyan hareket, geç katılan, süreler.

const OWNER := preload("res://animation/owner_view.tscn")
const CAT := preload("res://animation/cat_view.tscn")

class Dweller:
	extends Node3D
	var state := 0

func after_each() -> void:
	for child in get_children():
		child.free()

func _dweller(scene: PackedScene, state := 0) -> Node3D:
	var body := Dweller.new()
	body.state = state
	body.add_child(scene.instantiate())
	add_child(body)
	return body.get_child(0)

func test_owner_wakes_in_time() -> void:
	var view: OwnerView = _dweller(OWNER)
	await frames(10)
	check("yatıyor", view.rig.at[HumanRig.HIPS].y < 0.4)
	near("gözü kapalı", view.pose[HumanPose.FACE].x, 1.0, 0.05)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	await frames(int(OwnerView.WAKE_TIME * 60.0))
	check("süresi dolunca ayakta", view.rig.at[HumanRig.HIPS].y > 0.75)
	check("arıyor", view.clips.is_playing(&"search"))
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	await frames(int(OwnerView.LIE_DOWN_TIME * 60.0) + 10)
	check("yeniden yattı", view.rig.at[HumanRig.HIPS].y < 0.4 and view.clips.is_playing(&"sleep"))

## Uyandırılan sahip yeniden yatınca tek gözü aralık uyur.
func test_owner_sleeps_with_one_eye_open_after_waking() -> void:
	var view: OwnerView = _dweller(OWNER, EventBus.OwnerState.SLEEPING)
	await frames(20)
	equal("derin uykuda iki gözü kapalı", view.face.peek, 0.0)
	EventBus.owner_sleep_changed.emit(1)
	await frames(60)
	check("bir kez uyandıysa sol gözü aralık", view.face.peek > 0.2)
	view.set_state(EventBus.OwnerState.SEARCHING)
	await frames(60)
	equal("ayaktayken iki gözü birlikte kırpılır", view.face.peek, 0.0)

## Elleri göbeğinin üstünde durur, cübbesinin içine girmez.
func test_sleeping_hands_rest_on_belly() -> void:
	const BELLY := 0.32  # m, cübbenin önü göğüs kemiğinden bu kadar ileridedir
	var view: OwnerView = _dweller(OWNER)
	await frames(5)
	view.set_process(false)
	for i in 80:
		view.animate(0.05)
		for side in 2:
			var from_chest := view.rig.at[HumanRig.L_HAND + side * 4] - view.rig.at[HumanRig.CHEST]
			var ahead := (view.rig.turn[HumanRig.CHEST].inverse() * from_chest).z
			check("%.2f. saniye: el göbeğin üstünden %.2f m uzakta" % [i * 0.05, ahead - BELLY],
					ahead > BELLY and ahead < BELLY + 0.12)

## Yattıktan sonra bir an bile doğrulmaz.
func test_owner_stays_down_after_lying_down() -> void:
	var view: OwnerView = _dweller(OWNER, EventBus.OwnerState.RETURNING)
	await frames(5)
	view.set_process(false)
	view.set_state(EventBus.OwnerState.SLEEPING)
	var lowest := INF
	var highest := 0.0
	for i in 180:
		view.animate(1.0 / 60.0)
		var head := view.rig.at[HumanRig.HEAD].y
		lowest = minf(lowest, head)
		if i / 60.0 > OwnerView.LIE_DOWN_TIME - 0.1:
			highest = maxf(highest, head)
	check("yattıktan sonra başı %.2f m kalktı" % (highest - lowest), highest - lowest < 0.04)

## Eşya yiyen sahip yere oturur, süre dolduğunda ayaktadır.
func test_dazed_owner_sits_until_time_is_up() -> void:
	const TIME := 5.0
	var view: OwnerView = _dweller(OWNER, EventBus.OwnerState.CHASING)
	await frames(5)
	view.set_process(false)
	_animate(view, 0.5)
	view.struck()
	view.dazed(TIME)
	_animate(view, 0.7)
	for i in 34:
		_animate(view, 0.1)
		if i == 10:
			view.struck()
		if i == 20:
			view.set_state(EventBus.OwnerState.SEARCHING)
		var top := view.rig.head_top(0.42).y
		check("%.1f. saniye: yerde oturuyor, başı %.2f m" % [0.8 + i * 0.1, top], view.rig.at[HumanRig.HIPS].y < 0.3 and top < 1.4)
		check("%.1f. saniye: fener yere batmıyor" % [0.8 + i * 0.1], view._lantern.position.y > -0.06)
	_animate(view, 0.9)
	check("süre dolunca ayakta, kalçası %.2f m" % view.rig.at[HumanRig.HIPS].y, view.rig.at[HumanRig.HIPS].y > 0.75)
	_animate(view, 0.4)
	check("aramaya dönüyor", view.clips.is_playing(&"search") and not view.clips.is_playing(&"get_up"))

## Gün biterse sersemliği de biter, yatağında uyur.
func test_dazed_owner_can_be_put_to_bed() -> void:
	var view: OwnerView = _dweller(OWNER, EventBus.OwnerState.SEARCHING)
	await frames(5)
	view.set_process(false)
	view.dazed(8.0)
	_animate(view, 2.0)
	view.set_state(EventBus.OwnerState.SLEEPING)
	_animate(view, 8.0)
	check("uyuyor", view.clips.is_playing(&"sleep") and view.rig.at[HumanRig.HIPS].y < 0.4)
	check("sersem değil", not view.clips.is_playing(&"dazed") and not view.clips.is_playing(&"get_up"))

func _animate(view: HumanView, seconds: float) -> void:
	for i in roundi(seconds * 30.0):
		view.animate(1.0 / 30.0)

func test_owner_sleeps_on_bed() -> void:
	var view: OwnerView = _dweller(OWNER)
	var bed := Node3D.new()
	bed.position = Vector3(3, 0, 0)
	add_child(bed)
	view.bed = bed
	await frames(5)
	var hips := view.global_transform * view.rig.at[HumanRig.HIPS]
	check("yatağın üstünde", hips.y > view.bed_top and Vector2(hips.x - 3.0, hips.z).length() < 0.4)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	await frames(int(OwnerView.WAKE_TIME * 60.0))
	near("uyanınca gövdesinin yerinde", view.global_position.x, 0.0, 0.01)

func test_owner_finds_the_castle_bed() -> void:
	var first := _bed_marker(-1.9)
	var view: OwnerView = _dweller(OWNER)
	await frames(5)
	check("şatonun yatağında değil", _lies_at(view, -1.9))
	# Yeni gün: eski şato önce ağaçtan çıkar, sonra silinir.
	remove_child(first)
	for i in 2:  # görüntü çizim karesinde yer değiştirir; yavaş makinede iki fizik karesine hiç çizim düşmeyebilir
		await get_tree().process_frame
	check("yatak yokken gövdesinin yerinde değil", absf(view.global_position.z) < 0.01)
	var second := _bed_marker(2.5)
	await frames(5)
	check("yeni şatonun yatağında değil", _lies_at(view, 2.5))
	first.free()
	second.free()

func _bed_marker(z: float) -> LevelMarker:
	var marker := LevelMarker.new()
	marker.model = Node3D.new()
	marker.model.position.z = z
	marker.add_child(marker.model)
	add_child(marker)
	marker.add_to_group(LevelMarker.GROUPS[LevelMarker.Kind.OWNER_BED])
	return marker

func _lies_at(view: OwnerView, z: float) -> bool:
	var hips := view.global_transform * view.rig.at[HumanRig.HIPS]
	return hips.y > view.bed_top and absf(hips.z - z) < 0.4

func test_late_joiner_sees_current_state() -> void:
	var view: OwnerView = _dweller(OWNER, EventBus.OwnerState.CHASING)
	var cat: CatView = _dweller(CAT, EventBus.CatState.STIRRING)
	await frames(3)
	check("sahip kovalıyor", view.clips.is_playing(&"chase"))
	check("kedi dinliyor", cat.clips.is_playing(&"stir"))

func test_cat_follows_its_own_id() -> void:
	var cat: CatView = _dweller(CAT)
	await frames(5)
	EventBus.cat_state_changed.emit(7, EventBus.CatState.CHASING)
	equal("başka kedinin haberi", cat.state, EventBus.CatState.SLEEPING)
	EventBus.cat_state_changed.emit(0, EventBus.CatState.CHASING)
	check("sıçrayarak uyanır", cat.clips.is_playing(&"wake"))
	await frames(int(CatView.WAKE_TIME * 60.0) + 5)
	check("kalktı", cat.rig.at[QuadRig.HIPS].y > 0.2)

func test_cat_drinks_only_when_stopped() -> void:
	var cat: CatView = _dweller(CAT, EventBus.CatState.CHASING)
	var body: Node3D = cat.get_parent()
	EventBus.cat_state_changed.emit(0, EventBus.CatState.DRINKING)
	for i in 30:
		body.position.z -= 1.0 / 60.0
		await get_tree().physics_frame
	check("yürürken içmez", not cat.clips.is_playing(&"drink"))
	await frames(30)
	check("durunca içer", cat.clips.is_playing(&"drink"))

func test_cat_paws_stay_on_floor() -> void:
	for state: EventBus.CatState in EventBus.CatState.values():
		var cat: CatView = _dweller(CAT, state)
		cat.set_process(false)  # yüklü makinede birkaç fizik karesi tek çizim karesine sığar
		var lowest := INF
		for i in 60:
			await get_tree().physics_frame
			cat.animate(1.0 / 60.0)
			for leg in 4:
				lowest = minf(lowest, cat.rig.at[QuadRig.L_FRONT_PAW + leg * 3].y)
		check("durum %d: en alçak pati %.3f" % [state, lowest], lowest > 0.015)
		cat.get_parent().free()

func test_look_and_peek_can_be_called_any_time() -> void:
	var view: OwnerView = _dweller(OWNER, EventBus.OwnerState.SEARCHING)
	view.look_at_point(Vector3(3, 1, 1))
	for kind: StringName in Tuning.HIDE_MAX:
		view.peek(kind)
		await frames(5)
	view.catch_player(view.get_parent())
	await frames(40)
	check("yakalama kolları kaldırır", view.rig.at[HumanRig.L_HAND].y > 1.0)

func test_owner_clips_stay_above_floor() -> void:
	var view: OwnerView = _dweller(OWNER, EventBus.OwnerState.RETURNING)
	await frames(5)
	view.set_process(false)
	for clip_name: StringName in [&"sleep", &"wake", &"lie_down", &"search", &"chase", &"spot", &"tired", &"peek_low", &"peek_high", &"catch", &"struck", &"slammed", &"knocked", &"dazed", &"get_up"]:
		view.clips.hold(clip_name)
		var lowest := INF
		for i in 100:
			view.animate(0.05)
			for bone: int in [HumanRig.L_HAND, HumanRig.R_HAND, HumanRig.L_FOOT, HumanRig.R_FOOT, HumanRig.HEAD]:
				lowest = minf(lowest, view.rig.at[bone].y)
		check("%s: en alçak kemik %.2f" % [clip_name, lowest], is_finite(lowest) and lowest > 0.0)
		view.clips.release(clip_name)
		for i in 20:
			view.animate(0.05)
