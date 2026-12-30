extends TestCase
## Sahibin kasası: belindeki anahtar çalınır, duvardaki yüksek kapağı açar, içindeki külçe alınır.

const S := EventBus.OwnerState
const SAFE := &"safe:0"

var stage: HeistStage
var hub: Interaction
var creatures: Creatures
var lord: CastleOwner
var me: PlayerBody
var key: GameItem
var safe: WallSafe
var toasts: Array[StringName] = []

func before_each() -> void:
	toasts.clear()
	EventBus.toast_requested.connect(_on_toast)
	stage = HeistStage.new()
	add_child(stage)
	hub = stage.interaction

func after_each() -> void:
	EventBus.toast_requested.disconnect(_on_toast)

func _on_toast(text: StringName) -> void:
	toasts.append(text)

func _open(day := 1) -> void:
	await stage.open(CastleList.PATHS[day - 1], day)
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	creatures = Creatures.new()
	stage.add_child(creatures)
	creatures.set_physics_process(false)
	creatures.setup(stage.level)
	creatures.active = true
	lord = creatures.castle_owner
	lord.use_random_seed(7)
	key = hub.items.item(ItemWorld.OWNER_KEY)
	safe = hub.thing(SAFE)
	await frames(5)
	await process_frames(2)   # anahtar yerini çizim karesinde alır

func _tick(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		creatures.tick(1.0 / 60.0)
		if i % 4 == 0:
			await frames(1)
	await process_frames(2)

func _offer() -> InteractOffer:
	return stage.offer_for(me, stage.key_of(key))

func _give_key() -> void:
	hub.items.take(1, key)

## Kasanın önünde, `height` boyunda.
func _stand_at_safe(height: float) -> void:
	stage.set_height(me, height)
	check("kasanın önünde yer var", await stage.stand_by(me, safe.grip(), 0.5, 1.2, safe.marker.floor_y))
	await stage.steps(20)   # doğrulana kadar

func test_key_sleeps_beside_the_owner() -> void:
	await _open()
	var bed: Transform3D = stage.level.markers(LevelMarker.Kind.OWNER_BED)[0].model.global_transform
	var at := bed.affine_inverse() * key.global_position
	check("yatağın içinde, sahibin yanında: %s" % at, absf(at.x) < 1.2 and absf(at.x) > 0.45 and absf(at.z) < 1.0 and at.y > 0.4 and at.y < 0.7)
	check("anahtar görünür", key.is_visible_in_tree())
	check("yanında yer var", await stage.stand_by(me, key.grab_point(), 0.9, 1.3))
	var o := _offer()
	equal("çalınır, basılı tutarak", [o.action, o.subject, o.blocker, o.hold_time], [InteractOffer.STEAL, &"ITEM_SAFE_KEY", &"", InteractTuning.STEAL_TIME])
	stage.log.clear()
	hub.request_interact(1, stage.key_of(key))
	await stage.steps(2)
	equal("cebinde", [key.state, key.holder], [GameItem.State.HELD, 1])
	equal("şıngırtısı", stage.seen(&"noise_made").map(func(n: Array) -> Array: return [n[1], n[2], n[3]]), [[InteractTuning.STEAL_NOISE, EventBus.NoiseKind.ITEM, 1]])
	equal("herkese haber verilir", toasts, [OwnerKey.TOAST])
	check("arabaya konmaz", not hub.items.has_haul(1))
	hub.items.put_down(1)
	await stage.steps(30)
	equal("yerdeki anahtar öteki eşyalar gibi alınır", [_offer().action, _offer().hold_time], [InteractOffer.TAKE, 0.0])

func test_key_walks_with_the_owner() -> void:
	await _open()
	lord.stroll()
	await _tick(6.0)
	var from := key.global_position
	await _tick(2.0)
	var gap := InteractRules.flat_distance(key.global_position, lord.global_position)
	check("belinde: %.2f m" % gap, gap < 0.6 and key.global_position.y - lord.global_position.y > 0.4)
	check("onunla yürüdü", key.global_position.distance_to(from) > 1.0)
	equal("kimseye çarpmaz", key.collision_layer, 0)
	hub.move_player(1, lord.global_position + lord.global_basis.z * 0.9)
	await frames(2)
	equal("arkasından çalınır", _offer().action, InteractOffer.STEAL)
	lord._set_state(S.CHASING)
	equal("hırsız kovalarken alınmaz", _offer(), null)
	lord.play(&"dazed", [8.0])
	equal("sersemken alınır", _offer().action, InteractOffer.STEAL)

## Gezen sahibin arkasından yürüyüp anahtarını alan hırsız fark edilmez.
func test_key_is_stolen_behind_his_back() -> void:
	await _open()
	lord.stroll()
	await _tick(6.0)
	var held := 0.0
	for i in 60 * 30:
		creatures.tick(1.0 / 60.0)
		var belt := (key.global_position - lord.global_position) * Vector3(1, 0, 1)
		hub.move_player(1, lord.global_position + belt.normalized() * 1.6)
		if i % 28 == 0:
			EventBus.noise_made.emit(me.global_position, Tuning.STEP_WALK, EventBus.NoiseKind.STEP, 1)
		if i % 4 == 0:
			await process_frames(1)
			var o := _offer()
			held = held + 4.0 / 60.0 if o and o.action == InteractOffer.STEAL else 0.0
		if held >= InteractTuning.STEAL_TIME:
			break
	check("iki saniye arkasında kaldı: %.1f" % held, held >= InteractTuning.STEAL_TIME)
	equal("sezdirmedi", lord.state, S.RETURNING)
	stage.log.clear()
	hub.request_interact(1, stage.key_of(key))
	hub.move_player(1, me.global_position + lord.global_basis.z * 1.5)
	equal("cebinde", [key.state, key.holder], [GameItem.State.HELD, 1])
	equal("hafif şıngırdar", stage.seen(&"noise_made").map(func(n: Array) -> float: return n[1]), [InteractTuning.STEAL_NOISE_AFOOT])
	await _tick(1.0)
	equal("alarma geçmez", lord.state, S.RETURNING)

func test_safe_opens_with_the_key() -> void:
	await _open()
	var gold := safe.gold()
	check("külçe kapağın ardında görünmez", not gold.visible)
	var needed := gold.marker.needed_height()
	near("en yüksekteki eşyalarla aynı boy", needed, Tuning.TOP_NEEDED_HEIGHT[1], 0.01)
	await _stand_at_safe(needed + 0.05)
	equal("kapalıyken alınmaz", stage.offer_for(me, stage.key_of(gold)), null)
	equal("anahtarsız", stage.offer_for(me, SAFE).blocker, InteractOffer.NEEDS_SAFE_KEY)
	_give_key()
	await _stand_at_safe(Tuning.HEIGHT_BASE)
	var o := stage.offer_for(me, SAFE)
	equal("boyu yetmez", o.blocker, InteractOffer.TOO_HIGH)
	near("gereken boy", o.needed_height, needed, 0.06)
	hub.request_interact(1, SAFE)
	equal("açılmadı", safe.state, WallSafe.SHUT)
	await _stand_at_safe(needed + 0.05)
	stage.log.clear()
	hub.request_interact(1, SAFE)
	await get_tree().create_timer(1.6).timeout
	equal("açıldı, anahtar içinde kaldı", [safe.state, key.state, hub.items.all_held(1).size()], [WallSafe.OPEN, GameItem.State.USED, 0])
	equal("gıcırtısı", stage.seen(&"noise_made").map(func(n: Array) -> float: return n[1]), [InteractTuning.SAFE_NOISE])
	near("kapak açık", (safe.marker.model.find_child("safe_door", true, false) as Node3D).rotation.y, WallSafe.DOOR_OPEN, 0.01)
	check("külçe görünür", gold.visible)
	equal("kasa bir daha açılmaz", stage.offer_for(me, SAFE), null)
	equal("külçe alınır", await stage.grab(me, gold), &"")
	equal("iki elle alınır", [gold.holder, gold.slot], [1, InteractTuning.HANDS])
	near("payı", gold.value, Castles.loot_total(1) * CastleTuning.SAFE_SHARE, 5.0)

## Arkadaş katılınca kasa, külçesi ve kapağın önü birlikte yükselir.
func test_safe_rises_with_the_crew() -> void:
	await _open()
	var gold := safe.gold()
	var inside := gold.global_position - safe.global_position
	for players in [5, 3, 2]:
		stage.level.fit_players(players)
		await frames(2)
		near("%d kişide boy" % players, safe.marker.needed_height(), Tuning.TOP_NEEDED_HEIGHT[players - 1], 0.01)
		near("külçe içinde", (gold.global_position - safe.global_position).distance_to(inside), 0.0, 0.001)
		near("kapak modelle bir", safe.global_position.distance_to(safe.marker.model.global_position), 0.0, 0.001)

## On şatoda da anahtara uzanılır, kasa açılır, külçe alınır.
func test_every_castle() -> void:
	for day in range(1, CastleList.PATHS.size() + 1):
		await _open(day)
		check("%d. şatoda anahtarın yanında yer var" % day, await stage.stand_by(me, key.grab_point(), 0.9, 1.3, key.marker.floor_y))
		equal("%d. şatoda anahtar çalınır" % day, _offer().action if _offer() else &"", InteractOffer.STEAL)
		_give_key()
		await _stand_at_safe(safe.marker.needed_height() + 0.05)
		var o := stage.offer_for(me, SAFE)
		equal("%d. şatoda kasa" % day, [o.action, o.blocker] if o else [], [InteractOffer.UNLOCK, &""])
		hub.request_interact(1, SAFE)
		await stage.steps(3)
		equal("%d. şatoda külçe alınır" % day, await stage.grab(me, safe.gold()), &"")
		me.free()
		creatures.free()
