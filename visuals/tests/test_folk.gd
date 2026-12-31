extends TestCase
## Hırsızın, ev sahibinin, kurmalı askerin ve şapkaların görünüşü: her birinin kendi boyası vardır, şapkalar gözü örtmez.

const FOLDER := "res://assets/characters/%s.glb"
const EYE_TOP := 0.315   # m, Head kemiğinden gözün tepesine
const LAP := 0.03        # m, bere ve bandana gözün üstüne bu kadar inebilir

func _mesh(model: String, piece := "Body") -> MeshInstance3D:
	var scene := (load(FOLDER % model) as PackedScene).instantiate()
	add_child(scene)
	return scene.find_child(piece, true, false) as MeshInstance3D

func _materials(mesh: MeshInstance3D) -> Dictionary[String, BaseMaterial3D]:
	var out: Dictionary[String, BaseMaterial3D] = {}
	for i in mesh.mesh.get_surface_count():
		var material := mesh.mesh.surface_get_material(i) as BaseMaterial3D
		out[material.resource_name] = material
	return out

func _owners() -> Array[String]:
	var out: Array[String] = []
	for file in ResourceLoader.list_directory("res://assets/characters"):
		if file.begins_with("owner") and file.ends_with(".glb"):
			out.append(file.get_basename())
	return out

func test_every_owner_wears_his_own_cloth() -> void:
	var owners := _owners()
	equal("on şatonun on sahibi", owners.size(), Castles.count())
	var seen := {}
	for model in owners:
		var cloth: BaseMaterial3D = _materials(_mesh(model)).get("pelt_" + model)
		check(model + ": kumaşının dokusu yok", cloth != null and cloth.albedo_texture != null)
		if cloth:
			seen[cloth.albedo_texture.resource_path] = true
	equal("iki sahip aynı kumaşı giymez", seen.size(), owners.size())

func test_player_color_is_laid_over_the_knitting() -> void:
	var materials := _materials(_mesh("thief"))
	var wool: BaseMaterial3D = materials.get("player_color")
	check("oyuncunun rengi örgünün üstüne gelir", wool != null and wool.albedo_texture != null)
	if wool:
		equal("örgü, hırsızın kendi dokusundandır", wool.albedo_texture, materials["pelt_thief"].albedo_texture)
		equal("rengi verilmeden beyazdır", wool.albedo_color, Color.WHITE)

func test_hats_leave_the_eyes_free() -> void:
	for hat in ThiefView.HATS:
		var lowest := INF
		var mesh := _mesh(hat, hat)
		for i in mesh.mesh.get_surface_count():
			for point: Vector3 in mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				if point.z > 0.12 and absf(point.x) < 0.14:
					lowest = minf(lowest, point.y)
		check("%s gözü örtüyor: %.3f" % [hat, lowest], BodyStretch.HEAD + lowest > EYE_TOP - LAP)

func test_toy_soldier_is_varnished_wood() -> void:
	var paint: BaseMaterial3D = _materials(_mesh("toy_soldier")).get("pelt_toy_soldier")
	check("askerin boyası yok", paint != null and paint.albedo_texture != null)
	if paint:
		check("cilası kumaştan parlaktır", paint.roughness < _materials(_mesh("thief"))["pelt_thief"].roughness - 0.2)
