extends Node3D
## Bütün modelleri bölüm bölüm gösterir. Sağ/sol ok: bölüm. Yukarı/aşağı ok: oyuncunun boyu.

const CATALOG := "res://assets/catalog.json"
const GAP := 0.6
const COLORS: Array[Color] = [
	Color("d8433f"), Color("3f7fc4"), Color("4c9a58"), Color("f2b632"), Color("8a55b5"),
]
const HATS: Array[String] = ["hat_beanie", "hat_bowler", "hat_top", "hat_bandana", "hat_propeller"]

@export var section := 0
@export_range(1.0, 2.7) var player_height := 1.85

var _catalog: Dictionary
var _sections: Array[String] = []
var _players: Array[Skeleton3D] = []

@onready var _items: Node3D = $Items
@onready var _camera: Camera3D = $Camera
@onready var _title: Label = $Title

func _ready() -> void:
	_catalog = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	for key: String in _catalog:
		var folder := key.get_slice("/", 0)
		if folder not in _sections:
			_sections.append(folder)
	show_section(section)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	match (event as InputEventKey).keycode:
		KEY_RIGHT: show_section(section + 1)
		KEY_LEFT: show_section(section - 1)
		KEY_UP: set_player_height(player_height + 0.05)
		KEY_DOWN: set_player_height(player_height - 0.05)

func set_player_height(value: float) -> void:
	player_height = clampf(value, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
	for skeleton in _players:
		BodyStretch.apply(skeleton, player_height)
	_title.text = "%s   |   boy %.2f m" % [_sections[section], player_height]

func show_section(index: int) -> void:
	section = posmod(index, _sections.size())
	_players.clear()
	for child in _items.get_children():
		child.free()
	var keys: Array = _catalog.keys().filter(func(k: String) -> bool: return k.begins_with(_sections[section] + "/"))
	keys.sort_custom(func(a: String, b: String) -> bool: return _catalog[a].size[1] < _catalog[b].size[1])
	var bounds := _lay_out(keys)
	if _sections[section] == "characters":
		bounds = bounds.merge(_add_players(bounds))
	set_player_height(player_height)
	_frame(bounds)

## Alçaklar önde, yüksekler arkada olacak şekilde satırlara dizer. Sıra genişliği toplam alandan seçilir.
func _lay_out(keys: Array) -> AABB:
	var area := 0.0
	for key: String in keys:
		var s: Array = _catalog[key].size
		area += (s[0] + GAP) * (s[2] + GAP)
	var row_width := maxf(sqrt(area) * 1.7, 5.0)
	var at := Vector3.ZERO
	var depth := 0.0
	var bounds := AABB()
	for key: String in keys:
		var info: Dictionary = _catalog[key]
		var size := Vector3(info.size[0], info.size[1], info.size[2])
		if at.x + size.x > row_width and at.x > 0.0:
			at = Vector3(0.0, 0.0, at.z - depth - GAP)
			depth = 0.0
		var model := (load("res://assets/%s.glb" % key) as PackedScene).instantiate() as Node3D
		_items.add_child(model)
		model.position = at + Vector3(size.x * 0.5, -float(info.bottom), -size.z * 0.5)
		var label := Label3D.new()
		label.text = key.get_file()
		label.pixel_size = 0.00022 * row_width
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = at + Vector3(size.x * 0.5, 0.05, 0.2)
		_items.add_child(label)
		depth = maxf(depth, size.z)
		at.x += size.x + GAP
		bounds = bounds.merge(AABB(at - Vector3(0.0, 0.0, size.z), size))
	return bounds

## Beş oyuncu rengi ve şapkası, en arkada yan yana.
func _add_players(behind: AABB) -> AABB:
	for i in COLORS.size():
		var player := preload("res://assets/characters/thief.glb").instantiate() as Node3D
		_items.add_child(player)
		player.position = Vector3(behind.get_center().x + (i - 2) * 1.2, 0.0, behind.position.z - 1.2)
		var skeleton := player.find_children("*", "Skeleton3D")[0] as Skeleton3D
		_players.append(skeleton)
		_lower_arm(skeleton, &"LeftUpperArm", -1.2)
		_lower_arm(skeleton, &"RightUpperArm", 1.2)
		_paint(skeleton.get_node("Body") as MeshInstance3D, COLORS[i])
		var head := BoneAttachment3D.new()
		head.bone_name = "Head"
		skeleton.add_child(head)
		var hat := (load("res://assets/characters/%s.glb" % HATS[i]) as PackedScene).instantiate() as Node3D
		head.add_child(hat)
		hat.position.y = BodyStretch.HEAD
	return AABB(Vector3(behind.get_center().x - 3.0, 0.0, behind.position.z - 1.4), Vector3(6.0, 2.3, 0.4))

## T duruşundaki kolu, gövdenin ön-arka ekseninde döndürerek indirir.
func _lower_arm(skeleton: Skeleton3D, bone: StringName, angle: float) -> void:
	var index := skeleton.find_bone(bone)
	var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(index)).basis
	var turn := Basis(parent.inverse() * Vector3.BACK, angle)
	skeleton.set_bone_pose_rotation(index, (turn * skeleton.get_bone_rest(index).basis).get_rotation_quaternion())

func _paint(body: MeshInstance3D, color: Color) -> void:
	for i in body.mesh.get_surface_count():
		var material := body.mesh.surface_get_material(i) as StandardMaterial3D
		if material.resource_name == "player_color":
			material = material.duplicate()
			material.albedo_color = color
			body.set_surface_override_material(i, material)

func _frame(bounds: AABB) -> void:
	var center := bounds.get_center()
	var away := Vector3(0.0, 0.62, 1.0).normalized() * maxf(bounds.size.x, bounds.size.z * 1.6) * 0.95
	_camera.position = center + away
	_camera.look_at(center)
