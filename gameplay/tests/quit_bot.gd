extends Node
## Asıl oyunu ayrı süreçte açıp arka plan sırası doluyken kapatır. test_quit.gd açar; argümansız hiçbir şey yapmaz.
## Kapanırken motor hata yazdıysa çıkış kodu FAILED'dır.
## --quit-bot=window: pencerenin X'i, menu: menüdeki Çık, stuck: bitmeyen iş, sıra beklenmeden zorla kapanır.

const JOBS := 12
const FAILED := 3

var _errors: ErrorCatcher

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--quit-bot="):
			_run.call_deferred(arg.get_slice("=", 1))

func _exit_tree() -> void:
	if _errors == null:
		return
	OS.remove_logger(_errors)
	for error in _errors.take():
		print("HATA: ", error)
		get_tree().quit(FAILED)

func _run(way: String) -> void:
	_errors = ErrorCatcher.new()
	OS.add_logger(_errors)
	var main := MainBot.open_main(get_tree())
	main.save_path = "user://test_quit_%s.json" % way
	Net.transport = SoloTransport.new()
	Net.host("Ada")
	while main.world.is_waiting():
		await get_tree().process_frame
	for i in JOBS:
		WorkerThreadPool.add_task(func() -> void: OS.delay_msec(60000 if way == "stuck" else 200), false)
	if way == "stuck":
		main.exit.limit = 1.0
	print("çıkıyor")
	if way == "menu":
		main.ui.main_menu.quit_requested.emit()
	else:
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
