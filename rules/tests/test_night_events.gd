extends TestCase
## Gecenin sürprizinin uyarıları ve ışıkların kesilip gelmesi.

const Phase := EventBus.Phase

var log: Array = []
var night: NightEvents


func before_each() -> void:
	EventBus.power_changed.connect(_on_power)
	EventBus.own_toast_requested.connect(_on_toast)
	night = NightEvents.new()
	add_child(night)


func after_each() -> void:
	EventBus.power_changed.disconnect(_on_power)
	EventBus.own_toast_requested.disconnect(_on_toast)


func _on_power(on: bool) -> void:
	log.append(on)


func _on_toast(key: StringName) -> void:
	log.append(key)


func _seed_of(what: StringName) -> int:
	for i in range(1, 1000):
		if NightRules.surprise(i, 1) == what:
			return i
	return 0


func _night(what: StringName, from := 0) -> void:
	log.clear()
	EventBus.night_rolled.emit(_seed_of(what))
	EventBus.phase_changed.emit(Phase.TRAVEL, 1)
	EventBus.phase_changed.emit(Phase.HEIST, 1)
	for left in range(int(DayRules.heist_time(1)) - from, -1, -1):
		EventBus.heist_time_changed.emit(left)


func test_lights_go_out_twice() -> void:
	_night(NightRules.BLACKOUT)
	equal("iki kesinti", log, [false, &"TOAST_LIGHTS_OUT", true, &"TOAST_LIGHTS_BACK", false, &"TOAST_LIGHTS_OUT", true, &"TOAST_LIGHTS_BACK"])


func test_joining_in_the_dark_and_leaving() -> void:
	log.clear()
	var cut := NightRules.blackouts(_seed_of(NightRules.BLACKOUT), 1)[0]
	EventBus.night_rolled.emit(_seed_of(NightRules.BLACKOUT))
	EventBus.phase_changed.emit(Phase.HEIST, 1)
	EventBus.heist_time_changed.emit(int(DayRules.heist_time(1) - cut.x - 10.0))
	equal("karanlıkta katılan karanlık bulur", log[0], false)
	EventBus.phase_changed.emit(Phase.RESULTS, 1)
	equal("soygun bitince ışık gelir", log.back(), true)
	EventBus.phase_changed.emit(Phase.HEIST, 1)
	EventBus.heist_time_changed.emit(int(DayRules.heist_time(1) - cut.x - 10.0))
	night.free()
	equal("odadan çıkınca da", log.back(), true)


func test_visitors_are_told_once() -> void:
	_night(NightRules.GUEST)
	equal("misafir", log, [&"TOAST_GUEST"])
	_night(NightRules.KITTENS)
	equal("yavrular", log, [&"TOAST_KITTENS"])
	_night(NightRules.NONE)
	equal("sıradan gece", log, [])

func test_a_scream_costs_a_third_of_the_meter() -> void:
	var meter := NoiseMeter.new()
	meter.add(CastleTuning.GUEST_SCREAM * NoiseRules.closeness(30.0), EventBus.NoiseKind.OBSTACLE, 0)
	check("uzakta tek çığlık uyandırmaz", not meter.tick(0.0))
	near("sayacın üçte biri", meter.value, Tuning.METER_MAX * 0.3, 0.01)
	meter.reset()
	meter.add(CastleTuning.GUEST_SCREAM * NoiseRules.closeness(5.9), EventBus.NoiseKind.OBSTACLE, 0)
	check("sahibin yanında uyandırır", meter.tick(0.0))
