extends InteractNetCase
## Gerçek istemciyle: sersemlemek ve itilmek iki makinede de aynı mı, host savrulanı geri çekiyor mu?

const EAST := Vector3.RIGHT

var corrections := 0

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
	Net.movement.teleported.connect(func(_id: int, _at: Vector3) -> void: corrections += 1)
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
