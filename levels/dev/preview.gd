extends Node3D
## Yalnızca bölüm sahnesi tek başına açılınca eklenir: geçici ışık, etiketler, deneme oyuncusu ve arkadaşı.

var walker: DevWalker
var _friend_mesh := MeshInstance3D.new()

func _ready() -> void:
	var level: Level = get_parent()
	name = "Preview"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.12, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.80, 1.0)
	env.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 35, 0)
	moon.light_color = Color(0.75, 0.82, 1.0)
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	add_child(moon)
	for r in level.layout.rooms:
		var center := r.rect.get_center()
		_label(r.title, Vector3(center.x, r.floor_y() + 3.2, center.y), 72)
	for m in level.markers(LevelMarker.Kind.LIGHT):
		var lamp := OmniLight3D.new()
		lamp.position = m.position
		lamp.omni_range = 13.0 if m.tag == &"chandelier" else 8.0
		lamp.light_color = Color(1.0, 0.76, 0.48)
		lamp.light_energy = 3.0 if m.tag == &"chandelier" else 2.0
		add_child(lamp)
	for m in level.markers(LevelMarker.Kind.LOOT) + level.markers(LevelMarker.Kind.TREASURE):
		var item := LevelKit.create(StringName("loot/%s" % m.tag))
		item.transform = m.transform.translated(Vector3.DOWN * LevelMarker.GRIP)
		add_child(item)
		if m.needs_transfer():
			_label("%.2f m boy" % m.needed_height(), m.position + Vector3.UP * 0.6, 24)
	for m in level.markers(LevelMarker.Kind.TOOL) + level.markers(LevelMarker.Kind.SWITCH):
		_ball(m.position, 0.12, Color(0.4, 0.8, 1.0))
		_label(m.tag, m.position + Vector3.UP * 0.35, 24)
	for m in level.markers(LevelMarker.Kind.STATION):
		_ball(m.position, 0.08, Color(1.0, 0.6, 0.2))
		_label(m.tag, m.position + Vector3.UP * 0.5, 32)
	for m in level.markers(LevelMarker.Kind.HAZARD):
		if m.tag == &"cat":
			var cat := LevelKit.create(&"characters/cat_sleeping")
			cat.transform = m.transform
			add_child(cat)
		else:
			_ball(m.position + Vector3.UP * 0.3, 0.3, Color(1.0, 0.3, 0.2))
			_label(m.tag, m.position + Vector3.UP * 0.9, 32)
		if m.zone.has_volume():
			_zone(m.zone)
	var spawn := level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0]
	var friend := DevWalker.new()
	friend.position = spawn.position + Vector3(1.2, 0.1, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.5, 0.9)
	_friend_mesh.mesh = CapsuleMesh.new()
	_friend_mesh.material_override = material
	friend.add_child(_friend_mesh)
	add_child(friend)
	walker = DevWalker.new()
	walker.friend = friend
	walker.position = spawn.position + Vector3.UP * 0.1
	walker.rotation.y = spawn.rotation.y + PI
	add_child(walker)

## Arkadaşın görünen gövdesi boyuyla birlikte uzar.
func _process(_delta: float) -> void:
	(_friend_mesh.mesh as CapsuleMesh).height = walker.friend.height
	_friend_mesh.position.y = walker.friend.height / 2.0

func _ball(pos: Vector3, radius: float, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.5
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	add_child(node)

func _zone(box: AABB) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box.size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.3, 0.2, 0.18)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = box.get_center()
	add_child(node)

func _label(text: String, pos: Vector3, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.outline_size = size / 4
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos
	add_child(label)
