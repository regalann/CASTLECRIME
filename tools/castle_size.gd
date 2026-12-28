class_name CastleSize
extends RefCounted
## Bir şatonun kullandığı dosyaları ve pakette kapladıkları yeri bulur.
## Sınır docs/satolar.md içindedir: modeller ortaktır, şatonun kendine özgü dosyaları en çok 20 MB olur.

const MAX_OWN_BYTES := 20 * 1024 * 1024

## Şatonun dosyaları. Sahne ağaçta olmalıdır: `Level` modellerin çoğunu çalışırken yükler,
## o yüzden hem dosya bağlantılarına hem kurulmuş düğümlere bakılır.
static func files_of(scene: Node) -> Array[String]:
	var found: Dictionary[String, bool] = {}
	_visit_node(scene, found, {})
	var out: Array[String] = []
	out.assign(found.keys())
	out.sort()
	return out

## Her şatonun yalnızca kendisinin kullandığı dosyalar.
static func own_files(files: Dictionary[String, Array]) -> Dictionary[String, Array]:
	var users: Dictionary[String, int] = {}
	for castle in files:
		for path: String in files[castle]:
			users[path] = users.get(path, 0) + 1
	var out: Dictionary[String, Array] = {}
	for castle in files:
		out[castle] = files[castle].filter(func(path: String) -> bool: return users[path] == 1)
	return out

static func bytes_of(paths: Array) -> int:
	var total := 0
	for path: String in paths:
		total += packed_bytes(path)
	return total

## Dosyanın pakete giren hâlinin boyutu: model ve dokularda içe aktarılmış dosya sayılır.
static func packed_bytes(path: String) -> int:
	var config := ConfigFile.new()
	if FileAccess.file_exists(path + ".import") and config.load(path + ".import") == OK:
		var total := 0
		for imported: String in config.get_value("deps", "dest_files", []):
			total += FileAccess.get_size(imported)
		return total
	return FileAccess.get_size(path)

static func _visit_node(node: Node, found: Dictionary[String, bool], seen: Dictionary) -> void:
	_add_file(node.scene_file_path, found)
	_visit_properties(node, found, seen)
	for child in node.get_children(true):
		_visit_node(child, found, seen)

static func _visit_value(value: Variant, found: Dictionary[String, bool], seen: Dictionary) -> void:
	if value is Array:
		for item in value:
			_visit_value(item, found, seen)
	elif value is Dictionary:
		for key in value:
			_visit_value(key, found, seen)
			_visit_value(value[key], found, seen)
	elif value is Resource and not seen.has(value):
		seen[value] = true
		_add_file(value.resource_path, found)
		_visit_properties(value, found, seen)

static func _visit_properties(object: Object, found: Dictionary[String, bool], seen: Dictionary) -> void:
	for property in object.get_property_list():
		if property.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
			_visit_value(object.get(property.name), found, seen)

## Dosyayı ve onun bağlı olduğu dosyaları ekler. Bir dosyanın içindeki parça "dosya::parça" diye yazılır.
static func _add_file(resource_path: String, found: Dictionary[String, bool]) -> void:
	var path := resource_path.get_slice("::", 0)
	if not path.begins_with("res://") or path in found:
		return
	found[path] = true
	for dependency in ResourceLoader.get_dependencies(path):
		_add_file(ResourceUID.ensure_path(dependency.get_slice("::", 0)), found)
