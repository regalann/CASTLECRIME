class_name UiSettings
extends RefCounted
## Oyuncunun ayarları: okur, uygular, user://settings.cfg dosyasına yazar.

const LANGUAGES := ["tr", "en"]
## Yalnızca oyunda gerçekten var olan ses yolları ayar ekranında görünür.
const BUSES: Array[StringName] = [&"Master", &"Music", &"Effects", &"Voice"]
const HUD_SCALES := [0.8, 1.0, 1.2]
const MOUSE_MIN := 0.03          # derece / piksel
const MOUSE_MAX := 0.33
const FOV_MIN := 60.0            # derece, dikey
const FOV_MAX := 100.0
const _SECTION := "settings"
const _SAVED := ["language", "fullscreen", "hud_scale", "reduce_motion", "player_name", "last_address",
	"mouse_sensitivity", "fov", "invert_y", "crouch_toggles", "run_toggles", "head_bob", "volumes", "keys"]

## Testler oyuncunun kaydına dokunmasın diye değiştirir.
static var path := "user://settings.cfg"

static var language := ""   # boşsa bilgisayarın dili
static var fullscreen := false
static var hud_scale := 1.0
static var reduce_motion := false
static var player_name := ""
static var last_address := ""
static var mouse_sensitivity := 0.12
static var fov := Tuning.CAMERA_FOV
static var invert_y := false
static var crouch_toggles := false
static var run_toggles := false
static var head_bob := true
static var volumes: Dictionary = {}
static var keys: Dictionary = {}   # eylem -> KeyBinds.pack()

static var _texts_loaded := false


static func read() -> void:
	var file := ConfigFile.new()
	if file.load(path) == OK:
		var script: Script = UiSettings
		for key: String in _SAVED:
			var now: Variant = script.get(key)
			var saved: Variant = file.get_value(_SECTION, key, now)
			if typeof(saved) == typeof(now):
				script.set(key, saved)
	if not HUD_SCALES.has(hud_scale):
		hud_scale = 1.0


static func write() -> void:
	var file := ConfigFile.new()
	for key: String in _SAVED:
		file.set_value(_SECTION, key, (UiSettings as Script).get(key))
	var error := file.save(path)
	if error != OK:
		push_warning("Ayarlar yazılamadı: %s" % error_string(error))


static func apply() -> void:
	apply_language()
	for bus: StringName in volumes:
		_apply_volume(bus)
	KeyBinds.apply(keys)
	apply_controls()


static func apply_controls() -> void:
	Controls.mouse_sensitivity = mouse_sensitivity
	Controls.fov = fov
	Controls.invert_y = invert_y
	Controls.crouch_toggles = crouch_toggles
	Controls.run_toggles = run_toggles
	Controls.head_bob_scale = 1.0 if head_bob else 0.0


## Pencere kipi yalnızca oyuncu değiştirince ya da açılışta uygulanır.
static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


static func apply_language() -> void:
	if not _texts_loaded:
		_texts_loaded = true
		for code: String in LANGUAGES:
			TranslationServer.add_translation(load("res://ui/lang/%s.po" % code))
	TranslationServer.set_locale(current_language())


static func current_language() -> String:
	if LANGUAGES.has(language):
		return language
	return "tr" if OS.get_locale_language() == "tr" else "en"


static func volume(bus: StringName) -> float:
	return volumes.get(bus, 1.0)


static func set_volume(bus: StringName, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply_volume(bus)


static func _apply_volume(bus: StringName) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, volume(bus) <= 0.0)
	AudioServer.set_bus_volume_linear(index, maxf(volume(bus), 0.001))
