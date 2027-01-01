extends TestCase
## Uzaktan görünen sade hâller (assets/_build/far.py) modellere takılmıştır: uzaklaştıkça üçgen azalır, gölge geçişi de
## aynı anda sadeleşir. Takılmamışsa model dosyası değişmiş, .import dosyasının `import_script` satırı boş kalmıştır.

const HEAVY := 2500   # üçgen; bundan ağır olanın en az bir sade hâli vardır
## Her sapı ayrı ayrı görünen örgüler; hangi sap eksilse göze batar.
const WOVEN: Array[String] = ["floor_straw_mat", "hay_bale"]
## Sadesinde tahtaların arasındaki oluklar kaybolur, uzaktaki döşemede düz bir leke belirirdi (far.mjs, WHOLE).
const PLANKED: Array[String] = ["floor_wood_large", "floor_wood_large_dark"]
const JSON_AT := 20   # bayt

func _doc(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	file.seek(12)
	var size := file.get_32()
	file.seek(JSON_AT)
	return JSON.parse_string(file.get_buffer(size).get_string_from_utf8())

func _steps(mesh: RID, surface: int) -> Array:
	return RenderingServer.mesh_get_surface(mesh, surface).get("lods", [])

func test_every_model_wears_its_steps() -> void:
	var worn := 0
	for key: String in JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json")):
		var path := "res://assets/%s.glb" % key
		var model: Node = (load(path) as PackedScene).instantiate()
		var parts := model.find_children("*", "MeshInstance3D", true, false)
		for mesh: Dictionary in _doc(path).meshes:
			var name_ := ("%s_%s" % [key.get_file(), mesh.name]).validate_node_name()
			for i: int in mesh.primitives.size():
				var surface: Dictionary = mesh.primitives[i]
				var far: Dictionary = surface.get("extras", {}).get("far", {})
				if far.is_empty():
					continue
				var own := parts.filter(func(part: MeshInstance3D) -> bool: return part.mesh.resource_name == name_)
				if own.is_empty():
					check("%s: %s yok" % [key, name_], false)
					continue
				_matches(key, own[0].mesh as ArrayMesh, i, far.steps)
				worn += 1
		model.free()
	check("sade hâli olan parça az: %d" % worn, worn > 500)

func _matches(key: String, mesh: ArrayMesh, i: int, wanted: Array) -> void:
	var steps := _steps(mesh.get_rid(), i)
	var shade := _steps(mesh.shadow_mesh.get_rid(), i) if mesh.shadow_mesh else []
	if steps.size() != wanted.size() or shade.size() != wanted.size():
		check("%s: %d sade hâl bekleniyordu, modelde %d, gölgesinde %d. far.py ve ardından --import çalıştır" % [key, wanted.size(), steps.size(), shade.size()], false)
		return
	var wide := 4 if mesh.surface_get_array_len(i) > 65536 else 2
	var last := mesh.surface_get_array_index_len(i) / 3
	var size := 0.0
	for n in steps.size():
		var count: int = steps[n].index_data.size() / wide / 3
		equal("%s: %d. hâlin üçgeni" % [key, n + 1], count, int(wanted[n][1]))
		equal("%s: %d. hâlin gölgesi" % [key, n + 1], shade[n].index_data.size() / (4 if mesh.shadow_mesh.surface_get_array_len(i) > 65536 else 2) / 3, count)
		near("%s: %d. hâle geçilen nokta boyu" % [key, n + 1], steps[n].edge_length, wanted[n][0], 0.0001)
		check("%s: %d. hâl bir öncekinden sade değil" % [key, n + 1], count < last and steps[n].edge_length > size)
		last = count
		size = steps[n].edge_length

func test_heavy_models_have_some() -> void:
	for folder in DirAccess.get_directories_at("res://assets"):
		for file in DirAccess.get_files_at("res://assets/" + folder):
			if not file.ends_with(".glb") or file.get_basename() in WOVEN:
				continue
			var doc := _doc("res://assets/%s/%s" % [folder, file])
			for mesh: Dictionary in doc.meshes:
				for surface: Dictionary in mesh.primitives:
					if "JOINTS_0" in surface.attributes or not surface.has("indices"):
						continue
					var count: int = doc.accessors[surface.indices].count / 3
					check("%s/%s: %d üçgen, sade hâli yok; far.py çalıştır" % [folder, file, count], count < HEAVY or surface.get("extras", {}).has("far"))

func test_planked_floors_stay_whole() -> void:
	for name_ in PLANKED:
		for mesh: Dictionary in _doc("res://assets/structure/%s.glb" % name_).meshes:
			for surface: Dictionary in mesh.primitives:
				check("%s uzakta sadeleşiyor" % name_, not surface.get("extras", {}).has("far"))
