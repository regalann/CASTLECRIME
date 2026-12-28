extends TestCase
## Asıl oyunda raflar ve üstlerindeki eşyalar her makinede aynı yükseklikte durur: lobide kişi sayısı
## değişince, soygunda biri çıkınca, soyguna sonradan girilince. Test host olur, arkadaşlar ayrı Godot süreçleridir.

const SAVE := "user://test_net_shelves_save.json"
const BOT := "res://net/tests/net_game_bot.tscn"

var main: GameMain
var link: NetTestLink
var port := 0
var pids: Array[int] = []

func before_each() -> void:
	port = randi_range(20000, 40000)
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE
	await frames(2)

func after_each() -> void:
	Net.leave()
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	pids.clear()
	main.queue_free()
	link.queue_free()
	Net.transport = EnetTransport.new()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	await frames(1)

func _until(condition: Callable, seconds := 30.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

func _mine() -> Dictionary:
	return NetGameBot.snapshot(main.world)

func _host() -> void:
	equal("oda kuruldu", Net.host("Host"), OK)
	check("host şatoda", await _until(func() -> bool: return _mine().ready))

## Arkadaşın peer_id'si; gelemezse 0.
func _join(bot_name: String) -> int:
	var before := Net.players.size()
	pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), BOT, "--", "--port=%d" % port, "--name=" + bot_name]))
	var joined := await _until(func() -> bool: return Net.players.size() > before)
	check("%s girdi" % bot_name, joined)
	return Net.players.keys().back() if joined else 0

func _crew_is(count: int) -> bool:
	return await _until(func() -> bool: return _mine().crew == count)

func _start_heist() -> bool:
	var director: GameDirector = main.world.get_node(^"Director")
	return await _until(func() -> bool:
		if director.state.phase != EventBus.Phase.HEIST:
			EventBus.phase_advance_requested.emit()
		return director.state.phase == EventBus.Phase.HEIST)

func _same(a: Dictionary, b: Dictionary, tolerance: float) -> bool:
	if a.is_empty() or a.keys() != b.keys():
		return false
	return a.keys().all(func(key: int) -> bool: return absf(a[key] - b[key]) < tolerance)

func _top(heights: Dictionary) -> float:
	return heights.values().max()

## Arkadaşın raporu; `condition` sağlanınca ya da süre dolunca döner.
func _report_when(id: int, condition: Callable, seconds: float) -> Dictionary:
	var seen := {}
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		var answer: Variant = await link.ask(id, &"report")
		if answer is Dictionary:
			seen = answer
			if condition.call(seen):
				break
		await get_tree().create_timer(0.1).timeout
	return seen

func _settled(seen: Dictionary) -> bool:
	var mine := _mine()
	return seen.crew == mine.crew and _same(seen.shelves, mine.shelves, 0.001) and _same(seen.items, mine.items, 0.01) \
			and seen.left_behind.is_empty()

## Her arkadaş şatosunu kurup host'la aynı duruma gelene kadar beklenir; gelemeyen neyi farklı gördüğünü söyler.
func _check_same(when: String, ids: Array) -> Dictionary:
	equal("%s: host'ta her eşya rafında" % when, _mine().left_behind, [])
	var seen := {}
	for id: int in ids:
		await _report_when(id, func(r: Dictionary) -> bool: return r.ready, 30.0)
		# Eşyanın görüntüsü yeni yerine süzülerek gider.
		seen = await _report_when(id, _settled, 5.0)
		var mine := _mine()
		equal("%s: %d şatoyu aynı kişi sayısına göre kurdu" % [when, id], seen.get("crew"), mine.crew)
		check("%s: %d rafları host'la aynı yükseklikte görüyor" % [when, id], _same(seen.get("shelves", {}), mine.shelves, 0.001))
		check("%s: %d eşyaları host'la aynı yükseklikte görüyor" % [when, id], _same(seen.get("items", {}), mine.items, 0.01))
		equal("%s: %d her eşyayı rafında görüyor" % [when, id], seen.get("left_behind"), [])
	return seen

func test_two_machines() -> void:
	await _host()
	var alone := _mine()
	equal("host tek başına", alone.crew, 1)
	var a := await _join("Ada")
	if a == 0:
		return
	check("host rafları iki kişiye göre yerleştirdi", await _crew_is(2))
	await _check_same("lobiye biri girdi", [a])
	check("iki kişide raflar yükseldi", _top(_mine().shelves) > _top(alone.shelves) + 0.1)

	# Arkadaş lobide çıkar, host soygunu tek başına başlatır, başka biri soyguna girer.
	await link.ask(a, &"leave", [], 0.5)
	check("çıkınca raflar indi", await _crew_is(1) and Net.players.size() == 1)
	check("soygun başladı", await _start_heist())
	var b := await _join("Bora")
	if b == 0:
		return
	var late := await _check_same("soyguna biri girdi", [b])
	equal("soyguna giren rafları yükseltmedi", _mine().crew, 1)
	equal("sonradan gelen şatoyu ilk seferde doğru yükseklikte kurdu", late.get("refits"), 0)

func test_five_machines() -> void:
	await _host()
	var ids := []
	for bot_name: String in ["Ada", "Bora", "Can", "Defne"]:
		ids.append(await _join(bot_name))
	if 0 in ids:
		return
	check("host rafları beş kişiye göre yerleştirdi", await _crew_is(5))
	await _check_same("lobide beş kişi", ids)
	var five := _mine()

	check("soygun başladı", await _start_heist())
	await link.ask(ids[0], &"leave", [], 0.5)
	check("soygunda biri çıkınca raflar indi", await _crew_is(4) and _top(_mine().shelves) < _top(five.shelves) - 0.1)
	await _check_same("soygunda biri çıktı", ids.slice(1))

	var e := await _join("Ece")
	if e == 0:
		return
	var late := await _check_same("soyguna biri girdi", ids.slice(1) + [e])
	equal("soyguna giren rafları yükseltmedi", _mine().crew, 4)
	equal("sonradan gelen şatoyu ilk seferde doğru yükseklikte kurdu", late.get("refits"), 0)
