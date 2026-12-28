extends InteractNetCase
## Gerçek istemciyle: sersemlemek, itilmek ve tutulan kapak iki makinede de aynı mı, host savrulanı geri çekiyor mu?

const EAST := Vector3.RIGHT

var corrections := 0

func before_each() -> void:
	await super()
	Net.movement.teleported.connect(func(_id: int, _at: Vector3) -> void: corrections += 1)

func _stand(a: int, gap: float) -> void:
	var yard := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position
	Net.movement.teleport(1, yard)
	Net.movement.teleport(a, yard + EAST * gap)
	await _wait(0.5)
	corrections = 0

func _look(from: PlayerBody, to: PlayerBody) -> Vector3:
	var look := (to.global_position + Vector3.UP * to.body_height * 0.6 - from.global_position - Vector3.UP * from.eye_height()).normalized()
	if from.is_multiplayer_authority():
		from.rotation.y = atan2(-look.x, -look.z)
	return look

func test_pranks_reach_every_machine() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	var me := stage.spawner.bodies[1]
	var friend := stage.spawner.bodies[a]
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await _stand(a, 2.0)
	hub.items.take(1, stage.low_item())
	var theirs := stage.low_item()
	hub.items.take(a, theirs)
	hub.request_use(1, _look(me, friend))
	await _wait(0.8)
	check("host'ta sersem", friend.is_stunned())
	equal("kendi makinesinde de", await link.ask(a, &"is_stunned", [a]), true)
	equal("elindeki düştü", theirs.state, GameItem.State.LOOSE)
	await _same("sersemleyince", a)
	await _wait(InteractTuning.STUN_TIME)
	equal("ikisinde de ayılır", [friend.is_stunned(), await link.ask(a, &"is_stunned", [a])], [false, false])

	# İstemci host'u iter.
	await _stand(a, 1.0)
	var start := me.global_position
	await link.ask(a, &"use", [_look(friend, me)])
	await _wait(0.8)
	check("host'un gövdesi savruldu: %s" % [me.global_position - start], start.x - me.global_position.x > 1.0)

	# Host istemciyi iter; savrulan kendi makinesinde yürür, host onu geri çekmez.
	await _stand(a, 1.0)
	await _flung("eşit boyda", a, 1.0)
	EventBus.height_changed.emit(1, 3.2)
	EventBus.height_changed.emit(a, 0.5)
	await _wait(2.5)
	await _stand(a, 1.0)
	await _flung("dev cüceyi", a, 4.0)
	equal("dev sersemletir de", await link.ask(a, &"is_stunned", [a]), true)

func _flung(what: String, a: int, least: float) -> void:
	var friend := stage.spawner.bodies[a]
	var start: Vector3 = await link.ask(a, &"where")
	hub.request_use(1, _look(stage.spawner.bodies[1], friend))
	await _wait(1.1)
	var there: Vector3 = await link.ask(a, &"where")
	check("%s: %.2f m savruldu" % [what, there.x - start.x], there.x - start.x > least)
	check("%s: iki makinede aynı yerde, fark %.2f m" % [what, there.distance_to(friend.global_position)], there.distance_to(friend.global_position) < 0.1)
	equal("%s: host geri çekmedi" % what, corrections, 0)

## İçeridekini kapak kapalıyken bir makine, tutanı öteki yürütür; ikisi de sırayla denenir.
func test_the_lid_between_two_machines() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	var s := stage.spot(&"wardrobe")

	# İstemci içeride, host tutuyor. İstemci zorlayıp açar.
	await _shut(s, a, 1, a)
	equal("istemci kapağı zorlar", await link.ask(a, &"offer_of", [s.key]), InteractOffer.FORCE_OUT)
	await link.ask(a, &"hide_pose", [HideSpot.PUSHING])
	await _wait(0.3)
	equal("yüklendiği iki makinede de görülür", [s.state, await link.ask(a, &"state_of", [s.key])], [_held_by(1) | HideSpot.PUSHING, _held_by(1) | HideSpot.PUSHING])
	await link.ask(a, &"interact", [s.key])
	await _wait(0.4)
	equal("host sersem", [hub.hiding.is_hidden(a), stage.spawner.bodies[1].is_stunned(), await link.ask(a, &"is_stunned", [1])], [false, true, true])
	await _apart("host", 1, a, s, a)

	# Host tam yüklenirken bırakır: istemci kendi makinesinde kapaklanır, host onu geri çekmez.
	await _shut(s, a, 1, a)
	await link.ask(a, &"hide_pose", [HideSpot.PUSHING])
	await _wait(0.4)
	hub.request_release(1, s.key)
	await _wait(0.4)
	equal("istemci sersem", [hub.hiding.is_hidden(a), stage.spawner.bodies[a].is_stunned(), await link.ask(a, &"is_stunned", [a])], [false, true, true])
	await _apart("istemci", a, 1, s, a)

	# Host içeride, istemci tutuyor ve bırakıyor.
	var mine := stage.low_item()
	hub.items.take(1, mine)
	await _shut(s, 1, a, a)
	equal("istemcinin tuttuğu iki makinede de görülür", [s.state, await link.ask(a, &"state_of", [s.key])], [_held_by(a), _held_by(a)])
	hub.request_hide_pose(1, HideSpot.PUSHING)
	await _wait(0.4)
	await link.ask(a, &"release", [s.key])
	await _wait(0.4)
	equal("host kapaklandı", [hub.hiding.is_hidden(1), stage.spawner.bodies[1].is_stunned(), stage.spawner.bodies[a].is_stunned()], [false, true, false])
	equal("elindekini düşürdü", mine.state, GameItem.State.LOOSE)
	await _apart("host", 1, a, s, a)
	await _same("sonunda", a)

func _held_by(peer_id: int) -> int:
	return peer_id << HideSpot.HOLDER_SHIFT

func _step(peer_id: int, s: HideSpot) -> void:
	Net.movement.teleport(peer_id, s.doorstep(InteractRules.radius_of(stage.spawner.bodies[peer_id])))
	await _wait(0.4)

func _press(peer_id: int, key: StringName, client: int) -> void:
	if peer_id == client:
		await link.ask(client, &"interact", [key])
	else:
		hub.request_interact(peer_id, key)
	await _wait(0.4)

func _shut(s: HideSpot, inside: int, holder: int, client: int) -> void:
	hub.pranks._safe_until.clear()
	await _step(holder, s)
	Net.movement.teleport(holder, s.global_transform * Vector3(0.0, 0.05, 3.0))
	await _step(inside, s)
	await _press(inside, s.key, client)
	check("saklandı", hub.hiding.is_hidden(inside))
	await _step(holder, s)
	await _press(holder, s.key, client)
	equal("tutan", s.holder(), holder)
	corrections = 0

## flung savruldu, stayed yerinde kaldı; istemci kendini host'un gördüğü yerde görüyor.
func _apart(what: String, flung: int, stayed: int, s: HideSpot, client: int) -> void:
	await _wait(1.6)
	var far: Array = [flung, stayed].map(func(id: int) -> float:
		var body := stage.spawner.bodies[id]
		return InteractRules.flat_distance(body.global_position, s.doorstep(InteractRules.radius_of(body))))
	check("%s savruldu, öteki yerinde: %s" % [what, far], far[0] > 1.0 and far[1] < 0.15)
	var there: Vector3 = await link.ask(client, &"where")
	check("iki makinede aynı yerde", there.distance_to(stage.spawner.bodies[client].global_position) < 0.1)
	equal("host yalnızca çıkanı kapağın önüne koydu, kimseyi geri çekmedi", corrections, 1)
