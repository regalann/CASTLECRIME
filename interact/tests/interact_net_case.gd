class_name InteractNetCase
extends TestCase
## Gerçek istemci süreçleriyle yapılan testlerin ortak kısmı.

const BOT := "res://interact/tests/interact_bot.tscn"

var port := 0
var pids: Array[int] = []
var link: NetTestLink
var stage: HeistStage
var hub: Interaction
var castle := HeistStage.CASTLE
## Verilirse üsten başlanır; kayıt süreçler arasında paylaşılmaz, istemcininki hiç açılmaz.
var save_path := ""

func before_each() -> void:
	port = randi_range(40001, 60000)
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())
	stage = HeistStage.new()
	stage.name = "Stage"
	stage.path = castle
	stage.save_path = save_path
	get_tree().root.add_child(stage)
	hub = stage.interaction
	Net.host("Host")
	await stage.go_online(true)

func after_each() -> void:
	Net.leave()
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	link.queue_free()
	stage.free()
	Net.transport = EnetTransport.new()
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

## Yeni istemciyi açar, şatosunu kurmasını bekler.
func _join(bot_name: String) -> int:
	var before := Net.players.keys()
	pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			BOT, "--", "--address=127.0.0.1:%d" % port, "--name=" + bot_name, "--castle=" + castle, "--save=" + save_path]))
	var end := Time.get_ticks_msec() + 20000
	while Net.players.size() == before.size() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	if Net.players.size() == before.size():
		return 0
	var id: int = Net.players.keys().back()
	while Time.get_ticks_msec() < end:
		if await link.ask(id, &"is_ready", [], 2.0):
			await _wait(0.3)
			return id
	return 0

func _same(when: String, id: int) -> void:
	var there: Variant = await link.ask(id, &"report")
	var here := InteractBot.snapshot(stage)
	for part: String in ["items", "doors", "hidden", "jailed", "active"]:
		equal("%s: %s aynı" % [when, part], there[part] if there else null, here[part])
