extends TestCase
## Saklanma yerleri, zindan ve kapılar.

var stage: HeistStage
var me: PlayerBody
var friend: PlayerBody

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await frames(5)

func _front(s: HideSpot) -> Vector3:
	return s.global_transform * Vector3(0, 0.5, (s.style().depth as float) + 0.1)

func _go(body: PlayerBody, s: HideSpot) -> bool:
	return await stage.stand_by(body, _front(s), 0.4, 1.0)

func _hide(body: PlayerBody, s: HideSpot) -> void:
	stage.interaction.request_interact(body.peer_id, s.key)
	await frames(2)

func test_every_spot_can_be_entered() -> void:
	for m in stage.level.markers(LevelMarker.Kind.HIDE):
		var s := stage.interaction.hiding.spot(m.id)
		stage.set_height(me, minf(m.max_height, 1.2))
		await frames(2)
		check("%s (%s) önünde yer yok" % [m.tag, m.room], await _go(me, s))
		var o := s.offer(me)
		check("%s (%s) önerilmiyor" % [m.tag, m.room], o != null and not o.blocker)
		await _hide(me, s)
		check("%s (%s) içine girilmedi" % [m.tag, m.room], stage.interaction.hiding.is_hidden(1))
		check("%s (%s) noktadan uzak" % [m.tag, m.room], me.global_position.distance_to(m.global_position) < 2.0)
		await _hide(me, s)
		check("%s (%s) içinden çıkılmadı" % [m.tag, m.room], not stage.interaction.hiding.is_hidden(1))

func test_height_limits() -> void:
	var chest := stage.spot(&"chest")
	await _go(me, chest)
	var o := chest.offer(me)
	equal("sandık normal boya dar", o.blocker, InteractOffer.TOO_TALL)
	near("sığan boy", o.needed_height, Tuning.HIDE_MAX[&"chest"])
	await _hide(me, chest)
	check("sığmadan girdi", not stage.interaction.hiding.is_hidden(1))
	stage.set_height(me, Tuning.HIDE_MAX[&"chest"])
	await frames(30)
	await _hide(me, chest)
	check("kısalınca sığar", stage.interaction.hiding.is_hidden(1))
	var curtain := stage.spot(&"curtain")
	stage.set_height(friend, Tuning.HEIGHT_MAX)
	await frames(60)
	await _go(friend, curtain)
	await _hide(friend, curtain)
	check("en uzun oyuncu perdeye sığar", stage.interaction.hiding.is_hidden(2))

func test_hidden_player_is_out_of_the_way() -> void:
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	var before := me.global_position
	await _hide(me, s)
	equal("girme haberi", stage.seen(&"hide_entered"), [[s.spot_id, 1]])
	check("görünmez", not me.visible)
	me.move_input = Vector2(0, -1)
	await frames(30)
	me.move_input = Vector2.ZERO
	near("içeride kıpırdamaz", me.global_position.distance_to(s.inside_position()), 0.0, 0.01)
	check("dışarı bakar", InteractRules.forward(me).dot(s.global_basis.z) > 0.99)
	await _go(friend, s)
	equal("dolu yere ikinci kişi giremez", s.offer(friend).blocker, InteractOffer.OCCUPIED)
	friend.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[1].global_position)
	await frames(3)
	await _hide(me, s)
	equal("çıkma haberi", stage.seen(&"hide_exited"), [[s.spot_id, 1]])
	near("girdiği yere çıkar", me.global_position.distance_to(before), 0.0, 0.2)
	check("görünür", me.visible and me.collision_layer == BodyTuning.LAYER_PLAYER)
	me.move_input = Vector2(0, -1)
	await frames(30)
	check("yeniden yürür", me.global_position.distance_to(before) > 0.3)
	equal("yer boşaldı", s.occupant, 0)

func test_large_item_stays_outside() -> void:
	var big := stage.large_item()
	await stage.grab(me, big)
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	await _hide(me, s)
	check("saklandı", stage.interaction.hiding.is_hidden(1))
	equal("büyük eşya dışarıda", big.state, GameItem.State.LOOSE)

func test_caught_player_goes_to_cell_and_is_freed() -> void:
	var cells := stage.level.markers(LevelMarker.Kind.CELL)
	var i := stage.low_item()
	await stage.grab(me, i)
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	await _hide(me, s)
	EventBus.player_caught.emit(1)
	await frames(5)
	check("saklandığı yerden çıktı", not stage.interaction.hiding.is_hidden(1) and me.visible)
	check("hücrede: %s" % me.global_position, me.global_position.distance_to(cells[0].global_position) < 1.5)
	equal("eşyası düştü", i.state, GameItem.State.LOOSE)
	check("eşya yakalandığı yerde", i.global_position.distance_to(s.global_position) < 2.5)
	var door := stage.interaction.jail.door
	me.teleport(_inside_cell(door))
	await frames(3)
	equal("içeriden açılmaz", door.offer(me).blocker, InteractOffer.LOCKED_IN)
	stage.interaction.request_interact(1, door.key)
	equal("kapı kapalı", door.state, Door.CLOSED)
	me.move_input = Vector2(0, -1)
	me.rotation.y = atan2(me.global_position.x - door.global_position.x, me.global_position.z - door.global_position.z)
	await frames(60)
	me.move_input = Vector2.ZERO
	check("kapıdan geçemez", stage.level.room_at(me.global_position) == cells[0].room)
	friend.teleport(door.global_position * 2.0 - _inside_cell(door))
	await frames(3)
	var o := door.offer(friend)
	equal("arkadaş kurtarabilir", [o.action, o.blocker], [InteractOffer.FREE, &""])
	stage.interaction.request_interact(2, door.key)
	await frames(3)
	equal("kurtuldu", stage.seen(&"player_freed"), [[1]])
	check("zindan boş", stage.interaction.jail.is_empty())
	me.move_input = Vector2(0, -1)
	friend.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[1].global_position)
	await frames(60)
	check("dışarı yürüyebilir", stage.level.room_at(me.global_position) != cells[0].room)

func _inside_cell(door: Door) -> Vector3:
	var to_cell := stage.level.markers(LevelMarker.Kind.CELL)[0].global_position - door.global_position
	var out := door.global_basis.z * signf(door.global_basis.z.dot(to_cell))
	return door.global_position + out * 0.8 + Vector3.UP * 0.05

func test_rejoining_does_not_escape_jail() -> void:
	EventBus.player_caught.emit(1)
	await frames(2)
	EventBus.player_left.emit(1)
	me.free()
	EventBus.player_rejoined.emit(1, 7)
	var back := stage.player(7, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(5)
	check("dönen oyuncu hücrede", stage.interaction.jail.has(7))
	check("taşındı", back.global_position.distance_to(stage.level.markers(LevelMarker.Kind.CELL)[0].global_position) < 1.5)

func _any_door() -> Door:
	for m in stage.level.markers(LevelMarker.Kind.DOOR):
		if m.tag == &"door":
			return stage.interaction.thing(StringName("door:%d" % m.id))
	return null

func test_doors() -> void:
	var door := _any_door()
	var out := door.global_basis.z
	me.teleport(door.global_position + out * 1.0 + Vector3.UP * 0.05)
	me.rotation.y = atan2(out.x, out.z)
	await frames(5)
	var far := door.global_position - out * 1.0 + Vector3.UP * 1.2
	check("kapalı kapı görüşü keser", TransferRules.wall_between(me.get_world_3d().direct_space_state, me.global_position + Vector3.UP * 1.2, far))
	me.move_input = Vector2(0, -1)
	await frames(60)
	check("kapalı kapıdan geçilmez", (me.global_position - door.global_position).dot(out) > 0.0)
	equal("açılabilir", door.offer(me).action, InteractOffer.OPEN)
	stage.interaction.request_interact(1, door.key)
	await frames(60)
	check("açık kapıdan geçilir", (me.global_position - door.global_position).dot(out) < 0.0)
	me.move_input = Vector2.ZERO
	me.teleport(door.global_position + Vector3.UP * 0.05)
	await frames(3)
	equal("ağzında biri varken kapanmaz", door.offer(me).blocker, InteractOffer.DOORWAY)
	me.teleport(door.global_position - out * 1.0 + Vector3.UP * 0.05)
	await frames(3)
	stage.interaction.request_interact(1, door.key)
	equal("kapanır", door.state, Door.CLOSED)
	var cat := Node3D.new()
	cat.add_to_group(&"creatures")
	stage.add_child(cat)
	cat.global_position = door.global_position + out * 0.8
	await frames(3)
	equal("canlıya kendiliğinden açılır", door.state, Door.OPEN)

func test_heist_end_empties_hiding_places() -> void:
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	await _hide(me, s)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	await frames(2)
	check("soygun bitince çıkar", not stage.interaction.hiding.is_hidden(1) and me.visible)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	await frames(2)
	equal("yeni günde yerler silinir", stage.interaction.hiding.spot(0), null)
