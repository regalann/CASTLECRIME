class_name NetSessionCase
extends TestCase
## Gerçek oturum testlerinin ortağı: test host olur, her istemci ayrı bir Godot sürecidir.
## Dosyalar aynı anda çalışır, bu yüzden uzun testler ayrı dosyalardadır.

const BOT := "res://net/tests/net_test_bot.tscn"

var port := 0
var bad_port := 0
var pids: Array[int] = []
var link: NetTestLink
var spawner: NetPlayerSpawner
var noises: Array = []

func before_each() -> void:
	port = NetTestLink.free_port()
	bad_port = NetTestLink.free_port()
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())
	spawner = NetTestBot.make_spawner()
	add_child(spawner)
	EventBus.noise_made.connect(_on_noise)
	await frames(2)

func after_each() -> void:
	Engine.max_fps = 0
	EventBus.noise_made.disconnect(_on_noise)
	Net.leave()
	Net.steam.stop()
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	link.queue_free()
	Net.transport = EnetTransport.new()

func _on_noise(position: Vector3, loudness: float, kind: int, peer_id: int) -> void:
	noises.append([position, loudness, kind, peer_id])

func _bot(bot_name: String, to_port: int, extra: Array = []) -> int:
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), BOT, "--",
			"--address=127.0.0.1:%d" % to_port, "--name=" + bot_name]
	args.append_array(extra)
	var pid := OS.create_process(OS.get_executable_path(), args)
	pids.append(pid)
	return pid

func _until(condition: Callable, seconds := 15.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _exit_of(pid: int, seconds := 15.0) -> int:
	await _until(func() -> bool: return not OS.is_process_running(pid), seconds)
	return OS.get_process_exit_code(pid)

## Girenin numarası, giremezse 0. İlk hareketine kadar bekler: istemci girdiğini öğrenmeden baştan bağlanırsa
## numarası değişir.
func _join(bot_name: String, to_port: int, seconds := 15.0, extra: Array = []) -> int:
	var before := Net.players.keys()
	var pid := _bot(bot_name, to_port, extra)
	var arrived := func() -> int:
		for id: int in Net.players:
			if id not in before and Net.movement.has_heard(id):
				return id
		return 0
	if not await _until(func() -> bool: return arrived.call() != 0, seconds):
		print("  %s giremedi: %s" % [bot_name, "hâlâ deniyor" if OS.is_process_running(pid)
				else NetTestBot.reason_of(OS.get_process_exit_code(pid))])
	return arrived.call()

## İki taraf da birbirini çoktan bu şatoda bilir. İstemciye ulaşılamadıysa false.
func _settle(id: int) -> bool:
	NetTestLink.settle(id)
	return await link.ask(id, &"settle", [], 16.0) != null

func _total() -> float:
	var t := 0.0
	for id: int in Net.players:
		t += Net.height_of(id)
	return t

func _heights() -> Dictionary:
	var result := {}
	for id: int in Net.players:
		result[id] = Net.height_of(id)
	return result

## Her istemcinin gördüğü boylar host'unkiyle aynı mı?
func _check_same_heights(when: String, ids: Array) -> void:
	for id: int in ids:
		var seen: Variant = await link.ask(id, &"report")
		var same: bool = seen != null and seen.heights.size() == Net.players.size()
		for other: int in Net.players:
			same = same and absf(seen.heights[other] - Net.height_of(other)) < 0.001
		check("%s: %d aynı boyları görüyor" % [when, id], same)

## Kötü ağda kaybolan paket yeniden gönderilene kadar saniyeler geçebilir; önemli olan sonunda varması.
func _until_sees_item(id: int, item: LootBody) -> bool:
	var deadline := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < deadline:
		var view: Variant = await link.ask(id, &"report")
		if view != null and view.item.distance_to(item.global_position) < 0.02:
			return true
		await _wait(0.1)
	return false

func _open_bad_network() -> BadNetwork:
	var network := BadNetwork.new()
	add_child(network)
	equal("kötü ağ açıldı", network.start(bad_port, port), OK)
	return network

## Dört istemci: üçü kötü ağdan, biri düz. Katılamayan olursa boş döner.
func _full_room() -> Array:
	_open_bad_network()
	Net.host("Host")
	spawner.get_node("Item").release(Vector3(-15, 0.3, -20))
	await _wait(0.5)
	var ids := []
	for entry: Array in [["Ada", bad_port], ["Bora", bad_port], ["Can", port], ["Defne", bad_port]]:
		ids.append(await _join(entry[0], entry[1]))
	check("beş kişi içeride", Net.players.size() == 5 and 0 not in ids)
	return ids if Net.players.size() == 5 else []
