extends TestCase
## Soygun arabanın şoför kapısından biter: hedef dolunca, kapının önünde E basılı tutarak.

const KEY := &"van_door"

var stage: HeistStage
var me: PlayerBody
var asked := 0

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	me = stage.player(1)
	asked = 0
	Controls.ensure_actions()
	EventBus.phase_advance_requested.connect(_count)

func after_each() -> void:
	EventBus.phase_advance_requested.disconnect(_count)
	Input.action_release(Controls.INTERACT)

func _count() -> void:
	asked += 1

func _door() -> Interactable:
	return stage.interaction.thing(KEY)

## Lamba çizim karesinde yenilenir; yavaş makinede iki fizik karesinin arasına çizim karesi girmeyebilir.
func _lamp_on() -> bool:
	for i in 2:
		await get_tree().process_frame
	return (_door().find_children("*", "OmniLight3D", true, false)[0] as OmniLight3D).visible

## Kapının önü; eksi mesafe arabanın öteki yanıdır.
func _stand(distance: float) -> void:
	me.teleport(_door().global_transform * Vector3(0.0, 0.05, distance))
	await frames(5)

func test_door_waits_for_the_target() -> void:
	await _stand(0.8)
	equal("hedef belli değilken engelli", stage.offer_for(me, KEY).blocker, InteractOffer.QUOTA_LEFT)
	EventBus.loot_total_changed.emit(199, 200)
	equal("bir kala engelli", stage.offer_for(me, KEY).blocker, InteractOffer.QUOTA_LEFT)
	stage.interaction.request_interact(1, KEY)
	equal("engelliyken bitmez", asked, 0)
	check("lambası sönük", not await _lamp_on())
	EventBus.loot_total_changed.emit(200, 200)
	check("lambası yandı", await _lamp_on())
	var o := stage.offer_for(me, KEY)
	equal("hedef dolunca", [o.action, o.subject, o.blocker], [InteractOffer.END_DAY, &"VAN_DOOR", &""])
	check("basılı tutulur ve ekranda öyle yazar", o.hold_time > 1.0 and InteractView.HELD.has(o.action))
	stage.interaction.request_interact(1, KEY)
	equal("gün biter", asked, 1)
	EventBus.loot_total_changed.emit(0, 300)
	equal("ertesi gün yine engelli", stage.offer_for(me, KEY).blocker, InteractOffer.QUOTA_LEFT)

func test_only_in_front_of_the_drivers_door() -> void:
	EventBus.loot_total_changed.emit(200, 200)
	await _stand(3.0)
	check("uzaktan önerilmez", stage.offer_for(me, KEY) == null)
	await _stand(-2.4)
	check("öteki yandan önerilmez", stage.offer_for(me, KEY) == null)
	me.teleport(_door().global_transform * Vector3(0.0, 2.4, -0.6))
	check("arabanın üstünden önerilmez", stage.offer_for(me, KEY) == null)
	for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, HeightRules.tallest_possible(Tuning.MAX_PLAYERS)]:
		stage.set_height(me, height)
		await _stand(1.0)
		var o := stage.offer_for(me, KEY)
		check("%.2f m boyla da biter" % height, o != null and o.blocker == &"")

func test_loot_in_hand_is_loaded_first() -> void:
	var i := stage.low_item()
	equal("eşya alındı", await stage.grab(me, i), &"")
	EventBus.loot_total_changed.emit(200, 200)
	await _stand(0.8)
	var o := stage.offer_for(me, KEY)
	equal("önce yükler", [o.action, o.value, o.hold_time], [InteractOffer.LOAD, i.value, 0.0])
	stage.interaction.request_interact(1, KEY)
	await frames(2)
	equal("sayıldı", stage.seen(&"item_secured"), [[i.item_id, i.value]])
	equal("gün bitmedi", asked, 0)
	equal("sonra bitirir", stage.offer_for(me, KEY).action, InteractOffer.END_DAY)

func test_holding_the_key_ends_the_day() -> void:
	var rig: PlayerRig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	EventBus.loot_total_changed.emit(200, 200)
	await _stand(0.9)
	me.rotation.y = _door().global_rotation.y   # +Z'si dışarı bakan kapıya döner
	rig._pitch = -0.4
	await frames(5)
	equal("ipucu", stage.seen(&"interact_target_changed").back(), [InteractOffer.END_DAY, &"VAN_DOOR", 0, &"", 0.0])
	Input.action_press(Controls.INTERACT)
	await frames(20)
	Input.action_release(Controls.INTERACT)
	await frames(2)
	equal("erken bırakınca bitmez", asked, 0)
	Input.action_press(Controls.INTERACT)
	await frames(int(InteractTuning.END_DAY_TIME * 60) + 60)
	equal("basılı tutunca bir kez biter", asked, 1)
