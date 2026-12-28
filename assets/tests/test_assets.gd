extends TestCase
## Katalogdaki her model açılır, ölçüsü tutar; iskeletler ve boy uzatma doğru çalışır.

const HUMAN_BONES: Array[StringName] = [
	&"Hips", &"Spine", &"Chest", &"Neck", &"Head",
	&"LeftShoulder", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand",
	&"RightShoulder", &"RightUpperArm", &"RightLowerArm", &"RightHand",
	&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"RightUpperLeg", &"RightLowerLeg", &"RightFoot",
]

const BIRD_BONES: Array[StringName] = [
	&"Hips", &"Chest", &"Neck1", &"Head", &"Beak", &"Tail", &"LeftWing", &"LeftWingTip", &"RightWing", &"RightWingTip",
	&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"RightUpperLeg", &"RightLowerLeg", &"RightFoot",
]
const CREATURE_BONES: Dictionary[String, Array] = {
	"goose": BIRD_BONES + [&"Neck2", &"Neck3"],
	"goose_captain": BIRD_BONES + [&"Neck2", &"Neck3"],
	"cuckoo": BIRD_BONES,
	"parrot": BIRD_BONES,
	"penguin": BIRD_BONES,
	"toy_soldier": HUMAN_BONES + [&"Key"],
	"ghost": [&"Hips", &"Chest", &"Head", &"Jaw", &"Trail1", &"Trail2", &"Trail3", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand", &"RightUpperArm", &"RightLowerArm", &"RightHand"],
	"mimic": [&"Hips", &"Lid", &"Tongue1", &"Tongue2", &"Tongue3", &"Tongue4", &"LeftEye", &"RightEye"],
	"dragon": [&"Hips", &"Spine", &"Chest", &"Neck1", &"Neck2", &"Neck3", &"Neck4", &"Head", &"Jaw", &"Tail1", &"Tail6",
		&"LeftWing1", &"LeftWing2", &"LeftWing3", &"RightWing3", &"LeftFrontUpperLeg", &"LeftFrontLowerLeg", &"LeftFrontPaw", &"RightBackPaw"],
}
## Uzun oyuncunun elle tuttuğu parçalar (CastleTuning.HIGH_REACH).
const HIGH_PARTS: Dictionary[String, String] = {
	"goose_coop": "coop_latch", "cuckoo_clock": "shutter", "music_box": "crank", "vent_lever": "lever",
}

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
		for shape: CollisionShape3D in model.find_children("*", "CollisionShape3D"):
			var cylinder := shape.shape as CylinderShape3D
			if cylinder == null:
				continue
			var half := Vector3(cylinder.radius, cylinder.height / 2, cylinder.radius)
			var hull := shape.global_transform * AABB(-half, half * 2)
			check("%s silindiri modelden taşıyor: %s" % [key, hull], bounds.grow(0.12).encloses(hull))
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

func test_every_owner_has_human_bones() -> void:
	for key: String in _catalog():
		if key.begins_with("characters/owner_"):
			var skeleton := _open(key).find_children("*", "Skeleton3D")[0] as Skeleton3D
			equal("%s kemik sayısı" % key, skeleton.get_bone_count(), HUMAN_BONES.size())

func test_creature_bones() -> void:
	for creature: String in CREATURE_BONES:
		var skeleton := _open("characters/" + creature).find_children("*", "Skeleton3D")[0] as Skeleton3D
		for bone: StringName in CREATURE_BONES[creature]:
			check("%s iskeletinde %s yok" % [creature, bone], skeleton.find_bone(bone) >= 0)

func test_high_parts_are_at_tall_reach() -> void:
	for obstacle: String in HIGH_PARTS:
		var part := _open("obstacles/" + obstacle).find_child(HIGH_PARTS[obstacle]) as MeshInstance3D
		var bounds := part.global_transform * part.get_aabb()
		check("%s: %s %s" % [obstacle, HIGH_PARTS[obstacle], bounds], bounds.position.y <= CastleTuning.HIGH_REACH and bounds.end.y >= CastleTuning.HIGH_REACH)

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
