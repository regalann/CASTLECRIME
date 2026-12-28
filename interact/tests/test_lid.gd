extends TestCase
## Saklanan arkadaşın kapağını dışarıdan tutmak: içeride kalır, zorlayıp açar, ya da tutan bırakınca yere kapaklanır.

const LIDS: Dictionary[StringName, float] = { &"wardrobe": 1.85, &"chest": 1.0 }  # içeridekinin boyu

var stage: HeistStage
var hub: Interaction
var me: PlayerBody
var friend: PlayerBody
var stuns: Array = []
var holds: Array = []

func before_each() -> void:
	Controls.ensure_actions()
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	hub = stage.interaction
	EventBus.player_stunned.connect(func(id: int, by: int, seconds: float) -> void: stuns.append([id, by, seconds]))
	EventBus.hide_held.connect(func(spot: int, by: int, _grip: Vector3) -> void: holds.append([spot, by]))
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await stage.steps(5)

func after_each() -> void:
	Input.action_release(Controls.INTERACT)

func _seconds(time: float) -> void:
	await stage.steps(ceili(time * 60.0))

func _stand(body: PlayerBody, s: HideSpot) -> void:
	body.teleport(s.doorstep(InteractRules.radius_of(body)))
	body.rotation.y = s.global_rotation.y
	await stage.steps(3)

## Arkadaş içeride, ben kapağın önündeyim.
func _hide_friend(tag: StringName) -> HideSpot:
	var s := stage.spot(tag)
	stage.set_height(friend, LIDS.get(tag, 1.0))
	await _stand(friend, s)
	hub.request_interact(2, s.key)
	await stage.steps(2)
	check("%s: arkadaş saklandı" % tag, hub.hiding.is_hidden(2))
	await _stand(me, s)
	stuns.clear()
	holds.clear()
	return s

func _hold(s: HideSpot) -> void:
	hub.request_interact(1, s.key)
	await stage.steps(2)
	equal("%s: tutan" % s.tag, s.holder(), 1)

func _lid(s: HideSpot) -> Node3D:
	return s._parts.keys()[0]

func _far_from_step(body: PlayerBody, s: HideSpot) -> float:
	return InteractRules.flat_distance(body.global_position, s.doorstep(InteractRules.radius_of(body)))

func test_friend_stays_inside_while_held() -> void:
	for tag in LIDS:
		var s := await _hide_friend(tag)
		var o := s.offer(me)
		equal("%s: öneri" % tag, [o.action, o.sustained, o.blocker], [InteractOffer.HOLD_SHUT, true, &""])
		equal("%s: içeridekinin önerisi" % tag, s.offer(friend).action, InteractOffer.LEAVE_HIDE)
		await _hold(s)
		equal("%s: çıkmak için zorlar" % tag, s.offer(friend).action, InteractOffer.FORCE_OUT)
		near("%s: ne kadar" % tag, s.offer(friend).hold_time, InteractRules.lid_time(me.height / friend.height))
		hub.request_hide_pose(2, HideSpot.AJAR)
		await _seconds(0.5)
		equal("%s: aralayamaz" % tag, s.state & HideSpot.AJAR, 0)
		check("%s: kapak örtük" % tag, _lid(s).rotation.length() < 0.01)
		var third := stage.player(3, s.doorstep(InteractRules.radius_of(me)))
		equal("%s: ikinci el gerekmez" % tag, s.offer(third).blocker, InteractOffer.OCCUPIED)
		third.free()
		hub.request_release(1, s.key)
		await _seconds(0.5)
		equal("%s: haberleri" % tag, holds, [[s.spot_id, 1], [s.spot_id, 0]])
		equal("%s: bırakınca yine aralar" % tag, s.state, HideSpot.AJAR)
		equal("%s: kimseye bir şey olmaz" % tag, [hub.hiding.is_hidden(2), stuns], [true, []])
		hub.request_interact(2, s.key)
		await stage.steps(2)

func test_forced_lid_hits_the_holder() -> void:
	for tag in LIDS:
		var s := await _hide_friend(tag)
		await _hold(s)
		await _seconds(0.3)
		hub.request_hide_pose(2, HideSpot.PUSHING)
		var shaken := [0.0, 0.0]
		var time := s.offer(friend).hold_time
		for half in 2:
			for n in int(time * 30.0) - 1:
				await stage.steps(1)
				shaken[half] = maxf(shaken[half], _lid(s).rotation.length())
		check("%s: giderek daha çok sarsılır: %s" % [tag, shaken], shaken[0] > 0.02 and shaken[1] > shaken[0] * 1.5)
		check("%s: zorlarken içeridedir" % tag, hub.hiding.is_hidden(2) and s.state & HideSpot.PUSHING)
		stage.log.clear()
		hub.request_interact(2, s.key)
		await stage.steps(2)
		equal("%s: tutan sersemler" % tag, stuns, [[1, 2, InteractTuning.STUN_TIME]])
		equal("%s: kapak ardına kadar açılır" % tag, s.state, HideSpot.SLAMMED)
		check("%s: gürültüsü duyulur" % tag, stage.seen(&"noise_made").any(func(n: Array) -> bool: return n[1] == InteractTuning.LID_LOUDNESS))
		await _seconds(1.0)
		check("%s: tutan savrulur: %.2f m" % [tag, _far_from_step(me, s)], _far_from_step(me, s) > 1.0)
		check("%s: çıkan kapağın önünde kalır" % tag, not hub.hiding.is_hidden(2) and _far_from_step(friend, s) < 0.1)
		equal("%s: kapak kapanır" % tag, s.state, 0)
		await _seconds(InteractTuning.STUN_TIME + InteractTuning.STUN_GUARD)

func test_letting_go_in_time_trips_him() -> void:
	for tag in LIDS:
		var s := await _hide_friend(tag)
		await _hold(s)
		hub.request_hide_pose(2, HideSpot.PUSHING)
		await _seconds(0.3)
		hub.request_release(1, s.key)
		await stage.steps(2)
		equal("%s: içerideki kapaklanır" % tag, stuns, [[2, 1, InteractTuning.SHOVE_STUN_TIME]])
		await _seconds(1.0)
		check("%s: dışarı savrulur: %.2f m" % [tag, _far_from_step(friend, s)], not hub.hiding.is_hidden(2) and _far_from_step(friend, s) > 1.0)
		check("%s: bırakan yerinde durur" % tag, _far_from_step(me, s) < 0.1 and not me.is_stunned())
		await _seconds(InteractTuning.STUN_GUARD)

func test_taller_holds_longer() -> void:
	near("eşit boyda", InteractRules.lid_time(1.0), InteractTuning.LID_TIME)
	check("uzun tutar", InteractRules.lid_time(1.6) > InteractTuning.LID_TIME and InteractRules.lid_time(0.6) < InteractTuning.LID_TIME)
	equal("dev de sonsuza kadar tutamaz, cüce de bir an tutar",
			[InteractRules.lid_time(14.5), InteractRules.lid_time(0.05)], [InteractTuning.LID_TIME_MAX, InteractTuning.LID_TIME_MIN])

func test_what_ends_the_hold() -> void:
	var s := await _hide_friend(&"wardrobe")
	await _hold(s)
	EventBus.hide_spot_checked.emit(s.spot_id, HideSpot.HANDLE)
	await stage.steps(2)
	equal("sahip gelince içerideki kapağı yine çarpabilir", [s.holder(), s.offer(friend).action], [0, InteractOffer.SLAM])
	equal("sahip kapaktayken tutulmaz", s.offer(me).blocker, InteractOffer.OCCUPIED)
	EventBus.hide_spot_checked.emit(s.spot_id, 0)
	await stage.steps(2)
	await _hold(s)
	hub.pranks.stun(1, 3, 1.0)
	await stage.steps(2)
	equal("sersemleyen bırakır", s.holder(), 0)
	await _seconds(1.0)
	await _hold(s)
	me.teleport(s.global_transform * Vector3(0.0, 0.05, 3.0))
	await stage.steps(2)
	equal("uzaklaşan bırakır", s.holder(), 0)
	await _stand(me, s)
	await _hold(s)
	EventBus.player_caught.emit(2)
	await stage.steps(2)
	equal("yakalanan içeride kalmaz", [s.holder(), hub.hiding.is_hidden(2), s.state], [0, false, 0])

func test_bed_and_curtain_have_no_lid() -> void:
	for tag: StringName in [&"bed", &"curtain"]:
		var s := stage.spot(tag)
		stage.set_height(friend, 1.0)
		await stage.stand_by(friend, s.global_transform * Vector3(0, 0.5, (s.style().depth as float) + 0.1), 0.4, 1.0)
		hub.request_interact(2, s.key)
		await stage.steps(2)
		await stage.stand_by(me, s.global_transform * Vector3(0, 0.5, (s.style().depth as float) + 0.1), 0.4, 1.0)
		equal("%s: dolu" % tag, s.offer(me).blocker, InteractOffer.OCCUPIED)
		hub.request_interact(2, s.key)
		await stage.steps(2)

## Kapak ardına kadar açıkken de içine yürünmez; yoksa kapanınca orada kalırdı.
func test_nobody_walks_into_an_open_wardrobe() -> void:
	var s := stage.spot(&"wardrobe")
	await _stand(me, s)
	me.rotation.y = s.global_rotation.y
	me.move_input = Vector2(0.0, -1.0)
	hub.hiding._slammed[s.spot_id] = 1.0
	await _seconds(0.5)
	check("kapak açık", _lid(s).rotation.length() > 1.0)
	check("önünde durur", (s.global_transform.affine_inverse() * me.global_position).z > s.style().depth)
	me.move_input = Vector2.ZERO

## İçerideki gerçek tuşla: E basılı kaldıkça yüklenir, süre dolunca çıkar. Yere kapaklanan E'yi bırakmasa da geri girmez.
func test_keys_of_the_one_inside() -> void:
	var rig: PlayerRig = preload("res://gameplay/player_rig.tscn").instantiate()
	friend.add_child(rig)
	var s := await _hide_friend(&"wardrobe")
	await _hold(s)
	Input.action_press(Controls.INTERACT)
	await _seconds(0.5)
	check("yükleniyor", s.state & HideSpot.PUSHING)
	check("ilerleme görünür", stage.seen(&"interact_progress_changed").back()[0] > 0.1)
	Input.action_release(Controls.INTERACT)
	await _seconds(0.2)
	equal("bırakınca durur", [s.state & HideSpot.PUSHING, stage.seen(&"interact_progress_changed").back()[0]], [0, 0.0])
	Input.action_press(Controls.INTERACT)
	await _seconds(InteractTuning.LID_TIME + 0.2)
	equal("süre dolunca çıkar, tutan sersemler", [hub.hiding.is_hidden(2), me.is_stunned()], [false, true])
	Input.action_release(Controls.INTERACT)
	await _seconds(InteractTuning.STUN_TIME + InteractTuning.STUN_GUARD)

	s = await _hide_friend(&"wardrobe")
	await _hold(s)
	Input.action_press(Controls.INTERACT)
	await _seconds(0.4)
	hub.request_release(1, s.key)
	await stage.steps(3)
	check("kapaklandı", friend.is_stunned())
	await _stand(friend, s)
	await _seconds(InteractTuning.SHOVE_STUN_TIME + 0.5)
	check("ayılınca kendiliğinden geri girmez", not hub.hiding.is_hidden(2))
