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
const SHEET := "treasure"
const PICTURES := 0.374   # ortak boyada resimlerin bittiği yer; altı renk şeritleridir
const FINGERS: Array[String] = ["Thumb", "Index", "Middle", "Ring", "Little"]
## Uzun oyuncunun elle tuttuğu parçalar (CastleTuning.HIGH_REACH).
const HIGH_PARTS: Dictionary[String, String] = {
	"goose_coop": "coop_latch", "cuckoo_clock": "shutter", "music_box": "crank", "vent_lever": "lever",
}
## Cüceden deve; sınırlar core/tuning.gd'de değişse de model bu boyların hepsinde düzgün durmalı.
const STRETCH_HEIGHTS: Array[float] = [0.5, 0.75, 1.0, 1.5, Tuning.HEIGHT_BASE, 2.2, 2.7, 4.4, 7.25]

func _catalog() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json"))

func _uses_pictures(uv: PackedVector2Array) -> bool:
	for at in uv:
		if at.y < PICTURES:
			return true
	return false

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
		var sheet: BaseMaterial3D
		var pictured := false
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
			var box := mesh.get_aabb() if mesh.skin else mesh.global_transform * mesh.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
			for i in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(i) as BaseMaterial3D
				check("%s dokusuz" % key, material != null and material.albedo_texture != null)
				var packed := (mesh.mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
				check("%s sıkıştırılmamış, .import dosyasında ensure_tangents=false olmalı" % key, mesh.skin != null or packed != 0)
				if material.resource_name == SHEET:
					sheet = material
					pictured = pictured or _uses_pictures(mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV])
		if sheet:
			# Eski içeri alınmışta kalır: .godot/imported silinip yeniden içeri alınmalı.
			equal("%s boyasının okunuşu (far_steps.gd, _sharpen)" % key, sheet.texture_filter, BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if pictured else BaseMaterial3D.TEXTURE_FILTER_LINEAR)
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
	var skeleton := _open("characters/thief").find_children("*", "Skeleton3D")[0] as Skeleton3D
	for height in STRETCH_HEIGHTS:
		BodyStretch.apply(skeleton, height)
		var head := _bone_y(skeleton, &"Head")
		near("%.2f m boyda başın tepesi" % height, head + BodyStretch.head_height(height), height, 0.001)
		# Şapka, Head kemiğinin altında HEAD yüksekliğindedir; kemik baş ile birlikte büyümelidir.
		var hat := skeleton.get_bone_global_pose(skeleton.find_bone(&"Head")) * (Vector3.UP * BodyStretch.HEAD)
		near("%.2f m boyda şapkanın yeri" % height, hat.y, height, 0.001)
		for foot: StringName in [&"LeftFoot", &"RightFoot"]:
			near("%.2f m boyda %s" % [height, foot], _bone_y(skeleton, foot), BodyStretch.ankle_height(height), 0.001)

func test_stretched_body_keeps_its_shape() -> void:
	const HAND := 0.26  # el bileğinden parmak ucuna, normal boyda
	var skeleton := _open("characters/thief").find_children("*", "Skeleton3D")[0] as Skeleton3D
	for height in STRETCH_HEIGHTS:
		BodyStretch.apply(skeleton, height)
		var torso := _bone_y(skeleton, &"Neck") - _bone_y(skeleton, &"Hips")
		var leg := _bone_y(skeleton, &"Hips") - _bone_y(skeleton, &"LeftFoot")
		check("%.2f m boyda gövde %.2f, bacak %.2f m" % [height, torso, leg], torso > height * 0.15 and leg > height * 0.15)
		var arm := skeleton.get_bone_pose_position(skeleton.find_bone(&"LeftLowerArm")).length() \
				+ skeleton.get_bone_pose_position(skeleton.find_bone(&"LeftHand")).length()
		var fingers := _bone_y(skeleton, &"LeftUpperArm") - arm - HAND * BodyStretch.girth(height)
		check("%.2f m boyda sarkan elin yerden yüksekliği %.2f m" % [height, fingers], fingers > 0.0)

func test_thief_has_ten_fingers() -> void:
	var skeleton := _open("characters/thief").find_children("*", "Skeleton3D")[0] as Skeleton3D
	for side: String in ["Left", "Right"]:
		for finger in FINGERS:
			var root := skeleton.find_bone("%s%sProximal" % [side, finger])
			var middle := skeleton.find_bone("%s%sDistal" % [side, finger])
			check("%s %s kemikleri yok" % [side, finger], root >= 0 and middle >= 0)
			if root >= 0 and middle >= 0:
				equal("%s %s ele bağlı" % [side, finger], skeleton.get_bone_parent(root), skeleton.find_bone(side + "Hand"))
				equal("%s %s ucu köküne bağlı" % [side, finger], skeleton.get_bone_parent(middle), root)

## Eklemin iki yanındaki ağ, boy ne olursa olsun aynı noktada buluşur; yoksa parmak elden kopar.
func test_fingers_stay_on_the_hand_at_any_height() -> void:
	var model := _open("characters/thief")
	var skeleton := model.find_children("*", "Skeleton3D")[0] as Skeleton3D
	var mesh := model.find_child("Body") as MeshInstance3D
	for height in STRETCH_HEIGHTS:
		BodyStretch.apply(skeleton, height)
		for side: String in ["Left", "Right"]:
			for finger in FINGERS:
				var chain := [side + "Hand", "%s%sProximal" % [side, finger], "%s%sDistal" % [side, finger]]
				for i in [1, 2]:
					var joint := skeleton.get_bone_global_rest(skeleton.find_bone(chain[i])).origin
					var gap := _drawn_at(skeleton, mesh.skin, chain[i - 1], joint).distance_to(_drawn_at(skeleton, mesh.skin, chain[i], joint))
					check("%.2f m boyda %s ekleminde %.4f m boşluk" % [height, chain[i], gap], gap < 0.0005)

## Dinlenme duruşundaki `point`, yalnızca bu kemiğe bağlı olsa nerede çizilirdi?
func _drawn_at(skeleton: Skeleton3D, skin: Skin, bone: StringName, point: Vector3) -> Vector3:
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == bone:
			return skeleton.get_bone_global_pose(skeleton.find_bone(bone)) * skin.get_bind_pose(i) * point
	return Vector3.INF

func test_stretch_does_not_touch_other_thieves() -> void:
	var skins: Array[Skin] = []
	for height: float in [0.5, 7.25]:
		var model := _open("characters/thief")
		var mesh := model.find_child("Body") as MeshInstance3D
		var shared := mesh.skin
		var before := shared.get_bind_pose(0)
		BodyStretch.apply(model.find_children("*", "Skeleton3D")[0] as Skeleton3D, height)
		check("ortak bağ değişmedi", shared.get_bind_pose(0) == before and mesh.skin != shared)
		skins.append(mesh.skin)
	check("cüce ve devin kalınlığı ayrı", skins[0].get_bind_pose(0) != skins[1].get_bind_pose(0))

func _bone_y(skeleton: Skeleton3D, bone: StringName) -> float:
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin.y

func test_player_color_material_exists() -> void:
	var body := _open("characters/thief").find_child("Body") as MeshInstance3D
	var names := range(body.mesh.get_surface_count()).map(
			func(i: int) -> String: return body.mesh.surface_get_material(i).resource_name)
	check("player_color malzemesi var", "player_color" in names)
