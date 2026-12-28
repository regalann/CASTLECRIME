extends TestCase
## Şato saati: hangi günde ne işler, ne zaman açılır, gürültüyü ne zaman örter.

const Phase := EventBus.Phase
const STEP := 0.05

## Süreç numarası adda durur: yan yana çalışan iki test takımı aynı kaydı kullanmasın.
var save_path := "user://test_clock_save_%d.json" % OS.get_process_id()

var cycles: Array = []
var masks: Array[bool] = []


func before_each() -> void:
	_clean()
	EventBus.castle_cycle_changed.connect(func(tag: StringName, on: bool) -> void: cycles.append([tag, on]))
	EventBus.noise_mask_changed.connect(func(active: bool) -> void: masks.append(active))


func after_each() -> void:
	_clean()


func _advance(c: CastleClock, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		c.tick(STEP)


func test_only_todays_obstacles_run() -> void:
	var c := CastleClock.new()
	for day in range(1, Castles.count() + 1):
		c.start(day)
		var seen: Dictionary[StringName, bool] = {}
		for i in roundi(130.0 / STEP):
			for tag in c.tick(STEP):
				seen[tag] = true
		for tag: StringName in CastleClock.CYCLES:
			equal("%d. gün %s" % [day, tag], seen.has(tag), tag in Castles.obstacles(day))


func test_gong_timing() -> void:
	var c := CastleClock.new()
	c.start(3)
	_advance(c, CastleTuning.GONG_PERIOD - CastleTuning.GONG_TIME - 1.0)
	check("çan henüz çalmaz", not c.is_on(&"clock_gong") and not c.masks_noise())
	_advance(c, 2.0)
	check("çan çalar ve gürültüyü örter", c.is_on(&"clock_gong") and c.masks_noise())
	_advance(c, CastleTuning.GONG_TIME)
	check("çan susar", not c.is_on(&"clock_gong") and not c.masks_noise())


func test_wind_does_not_mask() -> void:
	var c := CastleClock.new()
	c.start(7)
	_advance(c, CastleTuning.WIND_PERIOD - 1.0)
	check("rüzgâr eser ama gürültüyü örtmez", c.is_on(&"wind") and not c.masks_noise())


func test_hold() -> void:
	var c := CastleClock.new()
	c.start(8)
	_advance(c, CastleTuning.MARCH_TIME + 1.0)
	check("müzik sustu", c.is_on(&"soldiers"))
	c.hold(&"soldiers", true)
	equal("kol çekilince müzik hemen başlar", c.tick(STEP), [&"soldiers"] as Array[StringName])
	_advance(c, 60.0)
	check("kol tutuldukça müzik sürer", not c.is_on(&"soldiers"))
	c.hold(&"soldiers", false)
	_advance(c, CastleTuning.MARCH_TIME - 1.0)
	check("bırakınca kaçacak süre kalır", not c.is_on(&"soldiers"))
	_advance(c, 2.0)
	check("sonra yeniden susar", c.is_on(&"soldiers"))
	c.hold(&"tide", true)
	_advance(c, 130.0)
	check("bu şatoda olmayan engel tutularak eklenmez", not c.is_on(&"tide"))


func _noise() -> void:
	EventBus.noise_made.emit(Vector3.ZERO, 30.0, EventBus.NoiseKind.ITEM, 1)


func test_director_masks_noise() -> void:
	SaveStore.new(save_path).write({ "day": 3, "run_total": 0, "best_day": 3 })
	var d := GameDirector.new()
	d.save_path = save_path
	add_child(d)
	d.set_physics_process(false)
	d._physics_process(STEP)
	EventBus.phase_advance_requested.emit()
	d._physics_process(CastleTuning.GONG_PERIOD - 1.0)
	check("çan duyurulur", cycles == [[&"clock_gong", true]] and masks == [true])
	_noise()
	d._physics_process(STEP)
	equal("çan çalarken gürültü sayılmaz", d.meter.value, 0.0)
	EventBus.item_secured.emit(1, d.state.quota())
	EventBus.phase_advance_requested.emit()
	check("soygun bitince çan susar", d.state.phase == Phase.RESULTS and cycles.back() == [&"clock_gong", false] and masks == [true, false])
	EventBus.phase_advance_requested.emit()
	EventBus.phase_advance_requested.emit()
	_noise()
	d._physics_process(STEP)
	check("ertesi gün gürültü yine sayılır", d.state.day == 4 and d.meter.value > 0.0)


func _clean() -> void:
	for suffix: String in ["", ".tmp", ".bad"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(save_path + suffix)
