extends InteractNetCase
## Yüksek kollar gerçek istemcilerle.

func _init() -> void:
	castle = "res://levels/castles/castle_03.tscn"

func _first(tag: StringName) -> HighSwitch:
	return hub.thing(StringName("switch:%d" % stage.level.tagged(LevelMarker.Kind.SWITCH, tag)[0].id)) as HighSwitch

func test_client_holds_the_shutter() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	EventBus.height_changed.emit(a, CastleTuning.TALL)
	await _wait(1.0)
	var bird := _first(&"cuckoo") as Cuckoo
	check("saatin altında yer var", await stage.stand_by(stage.spawner.bodies[a], bird.grip(), 0.3, 1.2))
	await link.ask(a, &"interact", [bird.key])
	await _wait(0.3)
	equal("istemci tutuyor", bird.holder(), a)
	equal("kendi makinesinde de", await link.ask(a, &"state_of", [bird.key]), Cuckoo.HELD + a)
	var b := await _join("Bora")
	check("üçüncü girdi", b != 0)
	if b:
		equal("sonradan katılan tutulduğunu görür", await link.ask(b, &"state_of", [bird.key]), Cuckoo.HELD + a)
	await link.ask(a, &"release", [bird.key])
	await _wait(0.3)
	equal("bıraktı", bird.holder(), 0)
	await link.ask(a, &"interact", [bird.key])
	await _wait(0.3)
	equal("yeniden tuttu", bird.holder(), a)
	Net.movement.teleport(a, bird.global_position + bird.global_basis.z * 5.0 - Vector3.UP * CastleTuning.HIGH_REACH)
	await _wait(0.4)
	equal("uzaklaşan tutamaz", bird.holder(), 0)
