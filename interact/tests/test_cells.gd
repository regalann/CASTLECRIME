extends TestCase
## On şatonun zindanı: beş kişi art arda yakalanınca hepsi hücrenin içinde, yerde ve ayrı ayrı durur.

func test_five_prisoners_fit_every_cell() -> void:
	for day in range(1, 11):
		var stage := HeistStage.new()
		add_child(stage)
		await stage.open(CastleList.scene_for_day(day), day)
		var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
		var cell := stage.level.markers(LevelMarker.Kind.CELL)[0]
		var bodies: Array[PlayerBody] = []
		for i in 5:
			bodies.append(stage.player(i + 1, spawns[i % spawns.size()].global_position))
		await frames(5)
		for body in bodies:
			EventBus.player_caught.emit(body.peer_id)
			await frames(2)
		await frames(90)
		for body in bodies:
			var at := body.global_position
			equal("%d. şato, %d. tutsak hücrede" % [day, body.peer_id], stage.level.room_at(at), cell.room)
			check("%d. şato, %d. tutsak yerde: %.2f" % [day, body.peer_id, at.y - cell.global_position.y],
					absf(at.y - cell.global_position.y - cell.floor_y + cell.position.y) < 0.25)
			for other in bodies:
				if other.peer_id < body.peer_id:
					check("%d. şato, %d ve %d üst üste değil" % [day, other.peer_id, body.peer_id],
							InteractRules.flat_distance(at, other.global_position) > 0.5)
		stage.free()
		await frames(2)

func test_freed_place_is_used_again() -> void:
	var stage := HeistStage.new()
	add_child(stage)
	await stage.open()
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	var a := stage.player(1, spawns[0].global_position)
	var b := stage.player(2, spawns[1].global_position)
	await frames(5)
	EventBus.player_caught.emit(1)
	await frames(30)
	var first := a.global_position
	stage.interaction.jail.free_everyone()
	a.teleport(spawns[0].global_position)
	await frames(5)
	EventBus.player_caught.emit(2)
	await frames(30)
	check("boşalan yere konur", b.global_position.distance_to(first) < 0.3)
