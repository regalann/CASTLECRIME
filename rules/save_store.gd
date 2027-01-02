class_name SaveStore
extends RefCounted
## İlerleme kaydı. Yalnızca host yazar. Bozuk kayıt oyunu açtırmamazlık etmez: kenara alınır, 1. günden başlanır.

const VERSION := 1
const DEFAULT_PATH := "user://save.json"
## Kayıtta bulunması gereken alanlar ve en küçük değerleri.
const FIELDS := { "day": 1, "run_total": 0, "best_day": 1 }

var path: String


func _init(save_path := DEFAULT_PATH) -> void:
	path = save_path


## Önce geçici dosyaya yazılır; yarıda kesilen yazma eski kaydı bozmaz.
func write(data: Dictionary) -> Error:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var out := data.duplicate()
	out["version"] = VERSION
	var ok := file.store_string(JSON.stringify(out))
	file.close()
	if not ok:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(tmp, path)


## Kayıt yoksa veya okunamıyorsa boş sözlük döner.
func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data := _parse(FileAccess.get_file_as_string(path))
	if data.is_empty():
		push_warning("Kayıt okunamadı, kenara alındı: %s.bad" % path)
		DirAccess.rename_absolute(path, path + ".bad")
	return data


## Yeni oyun: eski ilerleme geri gelmez.
func erase() -> Error:
	return DirAccess.remove_absolute(path) if FileAccess.file_exists(path) else OK


func _parse(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or json.data is not Dictionary:
		return {}
	var raw: Dictionary = json.data
	if raw.get("version") != float(VERSION):
		return {}
	var out := {}
	for key: String in FIELDS:
		# JSON sayıları float olarak okunur.
		if raw.get(key) is not float or raw[key] < FIELDS[key]:
			return {}
		out[key] = int(raw[key])
	# Üs sonradan eklendi, eski kayıtta yoktur. İçini Hideout.from_dict denetler.
	if raw.get("hideout") is Dictionary:
		out["hideout"] = raw.hideout
	return out
