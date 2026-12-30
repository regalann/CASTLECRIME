extends TestCase
## 2. ve 3. şatonun düzenekleri: kümesin sürgüsü, gıcırdayan zemin, mısır, guguklu saat.

const FARM := "res://levels/castles/castle_02.tscn"
const TOWER := "res://levels/castles/castle_03.tscn"

var stage: HeistStage
var me: PlayerBody
var friend: PlayerBody
var _switches: Array = []
var _states: Array[int] = []

func before_each() -> void:
	_switches.clear()
	_states.clear()
	stage = HeistStage.new()
	add_child(stage)
	EventBus.switch_changed.connect(_on_switch)
	EventBus.obstacle_state_changed.connect(_on_obstacle)

func after_each() -> void:
	EventBus.switch_changed.disconnect(_on_switch)
	EventBus.obstacle_state_changed.disconnect(_on_obstacle)

func _on_switch(hazard_id: int, tag: StringName, on: bool, switch_id: int) -> void:
	_switches.append([hazard_id, tag, on, switch_id])

func _on_obstacle(_id: int, tag: StringName, state: int) -> void:
	if tag == &"cuckoo":
		_states.append(state)

func _open(path: String, day: int) -> void:
	await stage.open(path, day)
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await frames(5)

func _switch(tag: StringName) -> HighSwitch:
	return stage.interaction.thing(StringName("switch:%d" % stage.level.tagged(LevelMarker.Kind.SWITCH, tag)[0].id)) as HighSwitch

func _below(part: HighSwitch) -> bool:
	return await stage.stand_by(me, part.grip(), 0.3, 1.2)

func _songs() -> int:
	return stage.seen(&"noise_made").filter(func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.OBSTACLE).size()

func test_every_switch_of_these_castles_works() -> void:
	for path: String in [FARM, TOWER]:
		await _open(path, 2)
		for m in stage.level.markers(LevelMarker.Kind.SWITCH):
			var part := stage.interaction.thing(StringName("switch:%d" % m.id)) as HighSwitch
			check("%s kolu kurulmadı" % m.tag, part != null)
			stage.set_height(me, CastleTuning.TALL)
			await frames(30)
			check("%s (%s) altında yer yok" % [m.tag, m.room], await _below(part))
			var o := part.offer(me)
			equal("%s (%s) uzun birine açık" % [m.tag, m.room], o.blocker if o else &"YOK", &"")
		me.free()
		friend.free()

func test_coop_latch_shuts_the_geese_in() -> void:
	await _open(FARM, 2)
	var latch := _switch(&"geese") as CoopLatch
	var gate := latch.gate
	check("kümesin kapısı bulunamadı", gate != null)
	equal("kapı açık başlar", gate.state, Door.OPEN)
	check("kol, kapının açık kanadının içinden geçiyor", absf(gate.to_local(latch._bar.global_position).x) > gate.opening.x * 0.5 + CoopLatch.KNOB)
	check("sürgünün altında yer var", await _below(latch))
	var o := latch.offer(me)
	equal("normal boy yetişmez", o.blocker, InteractOffer.TOO_HIGH)
	near("gereken boy", o.needed_height, CastleTuning.TALL, 0.06)
	stage.interaction.request_interact(1, latch.key)
	equal("yetişmeyen çekemez", latch.state, HighSwitch.OFF)
	stage.set_height(me, CastleTuning.TALL)
	await frames(60)
	stage.interaction.request_interact(1, latch.key)
	await frames(2)
	equal("kapı kapandı", gate.state, Door.CLOSED)
	var geese := stage.level.tagged(LevelMarker.Kind.HAZARD, &"geese")[0]
	equal("canlılara haber", _switches, [[geese.id, &"geese", true, latch.marker.id]])
	me.teleport(gate.global_transform * Vector3(0.0, 0.1, 1.0))
	await frames(5)
	equal("elle açılmaz", gate.offer(me), null)
	check("sürgünün altına döndü", await _below(latch))
	stage.interaction.request_interact(1, latch.key)
	equal("yeniden açılır", gate.state, Door.OPEN)
	equal("ikinci haber", _switches.back(), [geese.id, &"geese", false, latch.marker.id])

func test_narrow_passages_have_no_door() -> void:
	await _open(FARM, 2)
	for m in stage.level.markers(LevelMarker.Kind.DOOR):
		var has_door := stage.interaction.thing(StringName("door:%d" % m.id)) != null
		equal("%s (%s)" % [m.tag, m.room], has_door, not m.tag in [&"crawl", &"gap"])

func test_creaky_floor_is_under_the_feet() -> void:
	await _open(FARM, 2)
	for m in stage.level.tagged(LevelMarker.Kind.HAZARD, &"creaky_floor"):
		var middle := m.zone.get_center()
		me.teleport(stage.level.to_global(Vector3(middle.x, m.floor_y + 0.05, middle.z)))
		await frames(8)
		equal("%s gıcırdar" % m.room, me.floor_tag(), &"creaky_floor")
	me.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(8)
	equal("dışarıda gıcırdamaz", me.floor_tag(), &"")

func test_corn_is_scattered_and_eaten() -> void:
	await _open(FARM, 2)
	var corn := stage.bait()
	equal("mısır", corn.tag, &"corn")
	equal("alınır", await stage.grab(me, corn), &"")
	me.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(5)
	stage.interaction.request_use(1, InteractRules.forward(me))
	await frames(2)
	equal("yem haberi", stage.seen(&"bait_placed").map(func(b: Array) -> StringName: return b[1]), [&"corn"])
	EventBus.bait_finished.emit(corn.item_id)
	await frames(2)
	equal("yendi", corn.state, GameItem.State.EMPTY)
	equal("geriye bir şey kalmadı", corn.find_children("*", "MeshInstance3D", true, false).size(), 0)

func test_cuckoo_sings_at_whoever_walks_in() -> void:
	await _open(TOWER, 3)
	var bird := _switch(&"cuckoo") as Cuckoo
	var middle := stage.level.to_global(bird.zone.get_center() * Vector3(1, 0, 1)) + Vector3.UP * (bird.marker.floor_y + 0.02)
	me.teleport(middle)
	await frames(10)
	equal("önce uyarır", bird.state, Cuckoo.WARNING)
	equal("uyarırken ses yok", _songs(), 0)
	await frames(100)
	equal("öttü", _songs(), 1)
	near("ne kadar gürültülü", stage.seen(&"noise_made").filter(
			func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.OBSTACLE)[0][1], CastleTuning.CUCKOO_NOISE)
	await frames(330)
	equal("bekleyen için yeniden ötmez", _songs(), 1)
	me.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(10)
	me.teleport(middle)
	await frames(110)
	equal("yeniden girene öter", _songs(), 2)
	equal("durumları", _states, [1, 2, 0, 1, 2])

func test_tall_friend_holds_the_shutter() -> void:
	await _open(TOWER, 3)
	var bird := _switch(&"cuckoo") as Cuckoo
	stage.set_height(me, CastleTuning.TALL)
	await frames(60)
	check("saatin altında yer var", await _below(bird))
	stage.interaction.request_interact(1, bird.key)
	await frames(2)
	equal("uyarı sırasında tutulur", bird.holder(), 1)
	equal("haber", _switches, [[bird.hazard_id, &"cuckoo", true, bird.marker.id]])
	friend.teleport(stage.level.to_global(bird.zone.get_center() * Vector3(1, 0, 1)) + Vector3.UP * (bird.marker.floor_y + 0.02))
	await frames(150)
	equal("tutulurken ötmez", _songs(), 0)
	stage.interaction.request_release(2, bird.key)
	equal("başkası bıraktıramaz", bird.holder(), 1)
	stage.interaction.request_release(1, bird.key)
	await frames(120)
	equal("bırakınca içeridekiler için ötmez", _songs(), 0)
	equal("bırakıldı", bird.state, Cuckoo.IDLE)
	stage.interaction.request_interact(1, bird.key)
	stage.set_height(me, Tuning.HEIGHT_BASE)
	await frames(60)
	equal("boyunu geri veren tutamaz", bird.holder(), 0)
	equal("son haber", _switches.back()[2], false)
