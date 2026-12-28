class_name ProjectFiles
extends RefCounted
## Projedeki dosyaları bulur.

const SKIP := ["addons", "build"]

## Verilen uzantılardaki dosyalar, sıralı. Uzantı verilmezse hepsi.
static func find(extensions: Array = [], dir := "res://") -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and not d in SKIP:
			out.append_array(find(extensions, dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if extensions.is_empty() or f.get_extension() in extensions:
			out.append(dir.path_join(f))
	out.sort()
	return out
