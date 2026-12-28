class_name ErrorCatcher
extends Logger
## Motorun yazdığı hataları toplar. GDScript hatası fonksiyonu sessizce yarıda keser;
## bu olmadan yarıda kalan test geçmiş görünürdü.

var _errors: Dictionary[String, int] = {}  # hata: kaç kez
var _mutex := Mutex.new()

func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var text := "%s (%s:%d, %s)" % [rationale if rationale else code, file, line, function]
	_mutex.lock()
	_errors[text] = _errors.get(text, 0) + 1
	_mutex.unlock()

## Birikenleri döndürür ve listeyi boşaltır.
func take() -> Array[String]:
	var out: Array[String] = []
	_mutex.lock()
	for text in _errors:
		out.append(text if _errors[text] == 1 else "%s [%d kez]" % [text, _errors[text]])
	_errors.clear()
	_mutex.unlock()
	return out
