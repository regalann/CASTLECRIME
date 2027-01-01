extends InteractNetCase
## İstemcinin çatıya attığı eşya onun yanına döner, iki makine de aynı yerde görür.

func test_client_gets_the_lost_item_back() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await stage.level.wait_navigation()
	var i := stage.low_item()
	hub.items.take(a, i)
	await _wait(0.3)
	var spot := Net.movement.position_of(a)
	hub.items.throw(a, Vector3.FORWARD)
	i.release(Vector3(-30.0, 0.0, -30.0))   # şatonun dışı
	while i.global_position.y > InteractTuning.FALL_LIMIT + 1.0:
		await get_tree().physics_frame
	await _wait(0.8)
	check("atanın yanında: %s" % i.global_position, InteractRules.flat_distance(i.global_position, spot) < 1.6)
	var there: Vector3 = await link.ask(a, &"place_of", [i.item_id])
	near("istemcide aynı yerde", there.distance_to(i.global_position), 0.0, 0.05)
	equal("istemciye alınabilir görünür", await link.ask(a, &"is_shown", [i.item_id]), true)
