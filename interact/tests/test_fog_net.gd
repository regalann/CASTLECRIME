extends InteractNetCase
## Siste yüze takılan ıslak bezi istemci de bilir; kendisininkini de, host'unkini de.

func _init() -> void:
	castle = "res://levels/castles/castle_09.tscn"

func test_everyone_sees_the_rag_on_the_face() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	var rags := hub.items.all().filter(func(i: GameItem) -> bool: return i.tag == FogCough.RAG)
	check("iki bez var", rags.size() >= 2)
	var fog := stage.level.tagged(LevelMarker.Kind.HAZARD, &"fog")[0]
	var spot := stage.level.to_global(fog.zone.get_center() * Vector3(1, 0, 1)) + Vector3.UP * (fog.floor_y + 0.05)
	var who: Array[int] = [1, a]
	for n in 2:
		hub.items.take(who[n], rags[n])
		EventBus.height_changed.emit(who[n], 1.3)
	await _wait(1.0)
	equal("sisin dışında takılmaz", await link.ask(a, &"wears_rag", [1]), false)
	for n in 2:
		Net.movement.teleport(who[n], spot + Vector3.RIGHT * n)
	await _wait(0.5)
	for n in 2:
		check("%d. bez host'ta yüzde" % n, hub.wears_rag(who[n]))
		equal("%d. bez istemcide yüzde" % n, await link.ask(a, &"wears_rag", [who[n]]), true)
	equal("istemci host'un bezini elinde görmez", await link.ask(a, &"is_shown", [rags[0].item_id]), false)
	check("host istemcininkini elinde görmez", not rags[1].is_visible_in_tree())
