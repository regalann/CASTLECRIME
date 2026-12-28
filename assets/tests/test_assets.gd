extends TestCase
## Katalogdaki her model açılır, ölçüsü tutar; iskeletler ve boy uzatma doğru çalışır.

const HUMAN_BONES: Array[StringName] = [
	&"Hips", &"Spine", &"Chest", &"Neck", &"Head",
	&"LeftShoulder", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand",
	&"RightShoulder", &"RightUpperArm", &"RightLowerArm", &"RightHand",
	&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"RightUpperLeg", &"RightLowerLeg", &"RightFoot",
]

func _catalog() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json"))

func _open(key: String) -> Node3D:
	var model := (load("res://assets/%s.glb" % key) as PackedScene).instantiate() as Node3D
	add_child(model)
	return model

func test_every_model_matches_catalog() -> void:
	var catalog := _catalog()
	check("katalog dolu", catalog.size() > 200)
	for key: String in catalog:
		var info: Dictionary = catalog[key]
		var model := _open(key)
		var bounds := AABB()
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
			var box := mesh.get_aabb() if mesh.skin else mesh.global_transform * mesh.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
			for i in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(i) as BaseMaterial3D
				check("%s dokusuz" % key, material != null and material.albedo_texture != null)
		var size := Vector3(info.size[0], info.size[1], info.size[2])
		check("%s ölçüsü %s, katalogda %s" % [key, bounds.size, size], bounds.size.distance_to(size) < 0.02)
		equal("%s çarpışma şekli sayısı" % key, model.find_children("*", "CollisionShape3D").size(), int(info.shapes))
		for part: String in info.moving:
			check("%s içinde %s yok" % [key, part], model.find_child(part) != null)
		model.free()

func test_every_file_is_in_catalog() -> void:
	var catalog := _catalog()
	for folder in DirAccess.get_directories_at("res://assets"):
		for file in DirAccess.get_files_at("res://assets/" + folder):
			if file.ends_with(".glb"):
				check("%s/%s katalogda yok" % [folder, file], catalog.has("%s/%s" % [folder, file.get_basename()]))

func test_human_bones() -> void:
	for key: String in ["characters/thief", "characters/owner"]:
		var skeleton := _open(key).find_children("*", "Skeleton3D")[0] as Skeleton3D
		for bone in HUMAN_BONES:
			check("%s iskeletinde %s yok" % [key, bone], skeleton.find_bone(bone) >= 0)

func test_stretch_reaches_exact_height() -> void:
	var model := _open("characters/thief")
	var skeleton := model.find_children("*", "Skeleton3D")[0] as Skeleton3D
	for height: float in [Tuning.HEIGHT_MIN, 1.5, Tuning.HEIGHT_BASE, 2.2, Tuning.HEIGHT_MAX]:
		BodyStretch.apply(skeleton, height)
		var head := skeleton.get_bone_global_pose(skeleton.find_bone(&"Head")).origin.y
		near("%.2f m boyda başın tepesi" % height, head + BodyStretch.HEAD, height, 0.001)
		for foot: StringName in [&"LeftFoot", &"RightFoot"]:
			near("%.2f m boyda %s" % [height, foot],
					skeleton.get_bone_global_pose(skeleton.find_bone(foot)).origin.y, BodyStretch.ANKLE, 0.001)

func test_player_color_material_exists() -> void:
	var body := _open("characters/thief").find_child("Body") as MeshInstance3D
	var names := range(body.mesh.get_surface_count()).map(
			func(i: int) -> String: return body.mesh.surface_get_material(i).resource_name)
	check("player_color malzemesi var", "player_color" in names)
