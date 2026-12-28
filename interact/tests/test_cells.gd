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

## Kapı açılınca serbest kalan hemen çıkmayabilir; sonraki yakalanan onun içine konmaz.
func test_new_prisoner_is_not_put_into_a_lingering_friend() -> void:
	var stage := HeistStage.new()
	add_child(stage)
	await stage.open()
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	var cell := stage.level.markers(LevelMarker.Kind.CELL)[0]
	var a := stage.player(1, spawns[0].global_position)
	var b := stage.player(2, spawns[1].global_position)
	await frames(5)
	EventBus.player_caught.emit(1)
	await frames(30)
	stage.interaction.jail.free_everyone()
	var rest := a.global_position
	EventBus.player_caught.emit(2)
	await frames(2)
	var put := b.global_position
	await frames(40)
	check("bekleyen itilmedi: %.2f m" % a.global_position.distance_to(rest), a.global_position.distance_to(rest) < 0.02)
	check("yeni tutsak konduğu yerde: %.2f m" % b.global_position.distance_to(put), InteractRules.flat_distance(b.global_position, put) < 0.02)
	equal("yeni tutsak hücrede", stage.level.room_at(b.global_position), cell.room)

## Tutsak hücrede yürüyebilir; boş bıraktığı yer değil, durduğu yer doludur.
func test_prisoner_who_walked_is_not_overlapped() -> void:
	var stage := HeistStage.new()
	add_child(stage)
	await stage.open()
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	var a := stage.player(1, spawns[0].global_position)
	var b := stage.player(2, spawns[1].global_position)
	var c := stage.player(3, spawns[2].global_position)
	await frames(5)
	for id in [1, 2, 3]:
		EventBus.player_caught.emit(id)
	await frames(30)
	var third := c.global_position
	EventBus.player_freed.emit(3)
	c.teleport(spawns[2].global_position)
	a.teleport(third)
	await frames(10)
	var rest := a.global_position
	EventBus.player_caught.emit(3)
	var put := c.global_position
	await frames(40)
	check("üçüncü konduğu yerde kaldı: %.2f m" % InteractRules.flat_distance(c.global_position, put), InteractRules.flat_distance(c.global_position, put) < 0.02)
	check("yürüyen itilmedi: %.2f m" % a.global_position.distance_to(rest), a.global_position.distance_to(rest) < 0.02)
	for other: PlayerBody in [a, b]:
		check("üçüncü, %d. tutsağa değmiyor" % other.peer_id, InteractRules.flat_distance(c.global_position, other.global_position) > 0.6)
