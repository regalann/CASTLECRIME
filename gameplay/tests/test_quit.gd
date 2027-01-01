extends TestCase
## Arka planda gölgelendirici derlenirken çıkılınca oyun donmaz, süreç biter. Oyun ayrı süreçte açılır.

const SECONDS := 40.0   # üssün yüklenmesi dahil; takılan süreç hiç bitmez

var pid := 0

func after_each() -> void:
	if pid and OS.is_process_running(pid):
		OS.kill(pid)
	for way: String in ["window", "menu", "stuck"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_quit_%s.json" % way))

func test_window_button_closes_the_game() -> void:
	equal("kendiliğinden kapandı", await _exit_code("window"), 0)

func test_menu_closes_the_game() -> void:
	equal("kendiliğinden kapandı", await _exit_code("menu"), 0)

func test_endless_job_cannot_keep_the_game_open() -> void:
	var code := await _exit_code("stuck")
	check("zorla kapandı: %d" % code, code != 0 and not OS.is_process_running(pid))

## Sürecin çıkış kodu; süre dolunca hâlâ çalışıyorsa -1.
func _exit_code(way: String) -> int:
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "res://gameplay/tests/quit_bot.tscn", "--", "--quit-bot=" + way])
	var end := Time.get_ticks_msec() + SECONDS * 1000.0
	while OS.is_process_running(pid) and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return OS.get_process_exit_code(pid)
