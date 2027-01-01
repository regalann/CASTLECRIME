class_name GameExit
extends Node
## Oyunun tek çıkış yolu: pencerenin X'i, Alt+F4 ve menüdeki Çık.
## Gölgelendiriciler arka planda derlenir. Godot 4.8, sırada bekleyen arka plan işi varken çıkarsa o işi sonsuza dek
## bekler ve pencere donup kalır. Bu yüzden önce odadan çıkılır, pencere küçülür, oyun sıra boşalınca kapanır.

const HIDE_AFTER := 0.3   # sn, sıra bundan uzun sürerse pencere küçülür
const PROBE_TIME := 20    # ms, sırada başka iş yoksa boş bir iş bu sürede biter

## Sıra bu kadar saniyede boşalmazsa süreç zorla biter. Testler kısaltır.
var limit := 20.0
var _started := 0
var _probe := -1

func _ready() -> void:
	get_tree().auto_accept_quit = false

func _exit_tree() -> void:
	get_tree().auto_accept_quit = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit.call_deferred()   # haber ağacı dolaşırken düğüm silinemez

func quit() -> void:
	if _started:
		return
	_started = Time.get_ticks_msec()
	Net.leave()
	AudioServer.set_bus_mute(0, true)
	RenderingServer.render_loop_enabled = false   # yeni derleme eklenmesin
	while not _queue_is_empty():
		await get_tree().process_frame
		var waited := (Time.get_ticks_msec() - _started) / 1000.0
		if waited > limit:
			OS.kill(OS.get_process_id())
		if waited > HIDE_AFTER and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_MINIMIZED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	WorkerThreadPool.wait_for_task_completion(_probe)
	get_tree().quit()

## Sıranın sonuna boş bir iş koyar; o iş hemen bitiyorsa önünde bekleyen yoktur. Bitmezse sonraki karelerde
## ona bakılır, bitince yeniden denenir: odadan çıkarken sıraya yeni iş girmiş olabilir.
func _queue_is_empty() -> bool:
	if _probe != -1:
		if not WorkerThreadPool.is_task_completed(_probe):
			return false
		WorkerThreadPool.wait_for_task_completion(_probe)
	_probe = WorkerThreadPool.add_task(func() -> void: pass, false)
	OS.delay_msec(PROBE_TIME)
	return WorkerThreadPool.is_task_completed(_probe)
