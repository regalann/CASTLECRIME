extends TestCase
## 2-10. şatoların kolları, örtüleri ve eşyaları gerçek canlılarla.

const FAST := 4   # canlılar her karede bu kadar adım atar

var stage: HeistStage
var creatures: Creatures
var me: PlayerBody
var friend: PlayerBody

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)

func _open(day: int) -> void:
	await stage.open("res://levels/castles/castle_%02d.tscn" % day, day)
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await frames(5)
	creatures = Creatures.new()
	stage.add_child(creatures)
	creatures.set_physics_process(false)
	creatures.setup(stage.level)
	creatures.active = true

func _run(seconds: float, until: Callable) -> bool:
	for f in ceili(seconds * 60.0 / FAST):
		for n in FAST:
			creatures.tick(1.0 / 60.0)
		await frames(1)
		if until.call():
			return true
	return false

func _first(tag: StringName) -> ObstacleCreature:
	return creatures.obstacle(stage.level.tagged(LevelMarker.Kind.HAZARD, tag)[0].id)[0]

func _switch(tag: StringName) -> Interactable:
	return stage.interaction.thing(StringName("switch:%d" % stage.level.tagged(LevelMarker.Kind.SWITCH, tag)[0].id))

func _use(body: PlayerBody, part: Interactable) -> void:
	stage.interaction.request_interact(body.peer_id, part.key)
	await frames(3)

func _give(body: PlayerBody, tag: StringName) -> GameItem:
	var item := stage.tool(tag)
	stage.interaction.items.take(body.peer_id, item)
	await frames(2)
	return item

func test_latch_tells_the_geese() -> void:
	await _open(2)
	stage.set_height(me, CastleTuning.TALL)
	await frames(60)
	var latch: HighSwitch = _switch(&"geese")
	check("sürgünün altında yer var", await stage.stand_by(me, latch.grip()))
	await _use(me, latch)
	check("kazlar kapının kapandığını bilir", (creatures.flocks[0] as GooseFlock)._latched)

func test_ghost_takes_the_loot_and_the_lamp_scares_it() -> void:
	await _open(4)
	var ghost: Ghost = _first(&"ghost")
	var loot := stage.low_item()
	stage.interaction.items.take(1, loot)
	me.teleport(ghost.global_position + ghost.global_basis.z * 2.0)
	me.look_at(me.global_position + (me.global_position - ghost.global_position) * Vector3(1, 0, 1))
	await frames(3)
	check("hayalet kaptı", await _run(20.0, func() -> bool: return loot.state == GameItem.State.SNATCHED))
	equal("cep boşaldı", stage.hold_check(me).filter(func(i: GameItem) -> bool: return i != null).size(), 0)
	check("sonunda bıraktı", await _run(60.0, func() -> bool: return loot.state == GameItem.State.LOOSE))
	check("bıraktığı yerde: %s" % loot.global_position, loot.global_position.distance_to(ghost.global_position) < 3.0)
	var lamp := _switch(&"ghost")
	ghost.global_position = lamp.marker.global_position * Vector3(1, 0, 1) + lamp.marker.global_basis.z * 2.0
	stage.interaction.set_state(lamp.key, HighSwitch.ON)
	(lamp as HighSwitch).announce(true)
	equal("ışıktan kaçar", ghost.state, Ghost.State.FLEEING)

func test_cloth_blinds_the_portrait_and_quiets_the_parrot() -> void:
	for row: Array in [[4, &"portrait", Portrait.State.COVERED, Portrait.State.WATCHING], [6, &"parrot", Parrot.State.COVERED, Parrot.State.IDLE]]:
		await _open(row[0])
		await _give(me, &"cloth")
		var hazard := stage.level.tagged(LevelMarker.Kind.HAZARD, row[1])[0]
		var cover: Interactable = _switch(&"parrot") if row[1] == &"parrot" else stage.interaction.thing(StringName("cover:%d" % hazard.id))
		cover.perform(1)
		equal("%s örtülü" % row[1], _first(row[1]).state, row[2])
		if row[1] == &"parrot":
			var gap := _first(&"parrot").global_position - (cover as Cover)._cloth.global_position
			check("örtü kafesin tam üstünde: %s" % gap, Vector2(gap.x, gap.z).length() < 0.01)
		cover.perform(1)
		equal("%s açık" % row[1], _first(row[1]).state, row[3])
		for node: Node in [creatures, me, friend]:
			node.free()

func test_friend_pulls_the_thief_out_of_the_mimic() -> void:
	await _open(9)
	var mimic: Mimic = _first(&"mimic")
	check("sandığın yanında yer var", await stage.stand_by(me, mimic.global_position, 0.5, 0.9))
	check("ısırdı", await _run(2.0, func() -> bool: return mimic.state == Mimic.State.BITING))
	equal("beni tutuyor", mimic.victim, 1)
	check("arkadaşa yer var", await stage.stand_by(friend, me.global_position, 0.6, 1.4))
	var rescue: Interactable = stage.interaction.thing(&"rescue")
	var o := rescue.offer(friend)
	check("çekmek önerilir", o != null and o.action == InteractOffer.PULL_FREE and o.blocker == &"")
	check("tutulan kendini çekemez", rescue.offer(me) == null)
	rescue.perform(2)
	equal("bıraktı", mimic.state, Mimic.State.OPENED)

func test_key_stops_one_soldier() -> void:
	await _open(8)
	var soldier: ToySoldier = creatures.flocks[0].members[0]
	me.teleport(soldier.global_position + soldier.global_basis.z * 0.8 + Vector3.UP * 0.05)
	await frames(3)
	var puller: Interactable = stage.interaction.thing(&"soldier_key")
	check("arkasından önerilir", puller.offer(me) != null)
	puller.perform(1)
	check("asker durdu", soldier.unwound)
	check("bir daha önerilmez", puller.offer(me) == null)
	check("öbürleri sürer", creatures.flocks[0].members.slice(1).all(func(s: ToySoldier) -> bool: return not s.unwound))
