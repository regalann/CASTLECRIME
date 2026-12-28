extends InteractNetCase
## Kümesin kapısı açık başlar; kapandıktan sonra katılan istemci onu kapalı görmeli.

func _init() -> void:
	castle = "res://levels/castles/castle_02.tscn"

func test_late_joiner_sees_the_coop_shut() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	var latch := hub.thing(StringName("switch:%d" % stage.level.tagged(LevelMarker.Kind.SWITCH, &"geese")[0].id)) as CoopLatch
	equal("açık başlar", latch.gate.state, Door.OPEN)
	latch.perform(1)
	equal("kapandı", latch.gate.state, Door.CLOSED)
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a:
		equal("istemcide kol", await link.ask(a, &"state_of", [latch.key]), HighSwitch.ON)
		equal("istemcide kapı", await link.ask(a, &"state_of", [latch.gate.key]), Door.CLOSED)
