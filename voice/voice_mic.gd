class_name VoiceMic
extends RefCounted
## Mikrofonu açar ve karelerini verir.
## Motor kopan mikrofona bir daha bağlanmaz: çıkarılıp takılan ya da oyun sürerken takılan mikrofon burada yeniden açılır.

signal interrupted            # ses kesilip geri geldi: belki başka bir mikrofona geçildi

const GAP_SECONDS := 0.15     # çalışan mikrofon hiç bu kadar susmaz
const DEAD_SECONDS := 3.0     # bu kadar süre hiç kare gelmezse bağlantı kopmuştur
const RETRY_MAX := 30.0       # sn; açılamayan mikrofon gittikçe seyrek denenir, yeni bir aygıt takılınca hemen
const REST_SECONDS := 0.2     # kapatınca hemen açılmaz: motorun ses iş parçacığı eskisini okuyor olabilir
const FRESH_SECONDS := 0.2    # oyun takılınca birikenin bundan eskisi atılır

var rate := 0.0               # gelen karelerin hızı; kulaklık değişince değişebilir
var error := OK

var _driver: Object           # testler AudioServer yerine taklidini verir
var _devices := PackedStringArray()
var _silence := 0.0           # sn; son kareden ya da son denemeden beri
var _since_look := 0.0
var _patience := DEAD_SECONDS
var _rest := 0.0

func _init(driver: Object = AudioServer) -> void:
	_driver = driver

func open() -> void:
	ProjectSettings.set_setting("audio/driver/enable_input", true)
	error = _driver.set_input_device_active(true)
	rate = _driver.get_input_mix_rate()
	_silence = 0.0
	_since_look = 0.0
	_rest = 0.0

func close() -> void:
	_driver.set_input_device_active(false)

## Son çağrıdan beri gelen kareler. Mikrofon açıkken her karede çağrılır.
func read(delta: float) -> PackedVector2Array:
	var nothing := PackedVector2Array()
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			open()
			interrupted.emit()
		return nothing
	if _driver.get_input_mix_rate() != rate:
		_reopen()
		return nothing
	var available: int = _driver.get_input_frames_available()
	if available == 0:
		_wait_for_mic(delta)
		return nothing
	if _silence > GAP_SECONDS:
		interrupted.emit()
	_silence = 0.0
	_since_look = 0.0
	_patience = DEAD_SECONDS
	var fresh := mini(available, int(rate * FRESH_SECONDS))
	if available > fresh:
		_driver.get_input_frames(available - fresh)
	return _driver.get_input_frames(fresh)

func _wait_for_mic(delta: float) -> void:
	_silence += delta
	_since_look += delta
	if _since_look < DEAD_SECONDS:
		return
	_since_look = 0.0
	var devices: PackedStringArray = _driver.get_input_device_list()
	if devices != _devices:
		_devices = devices
		_patience = DEAD_SECONDS
	if _silence >= _patience:
		_patience = minf(_patience * 2.0, RETRY_MAX)
		_reopen()

func _reopen() -> void:
	close()
	_rest = REST_SECONDS
