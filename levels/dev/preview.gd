extends Node3D
## Yalnızca bölüm sahnesi tek başına açılınca eklenir: geçici ışık, etiketler, deneme oyuncusu.

var walker: DevWalker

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
		if not r.open_sky:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(center.x, minf(r.height - 0.8, 4.5), center.y)
			lamp.omni_range = maxf(r.rect.size.x, r.rect.size.y)
			lamp.light_color = Color(1.0, 0.86, 0.66)
			lamp.light_energy = 1.4
			add_child(lamp)
		_label(r.title, Vector3(center.x, 3.6, center.y), 96)
	for m in level.markers(LevelMarker.Kind.LOOT):
		_ball(m.position, 0.12, Color(1.0, 0.8, 0.1))
		_label("%s\n%.2f m boy" % [m.tag, m.needed_height()], m.position + Vector3.UP * 0.35, 28)
	for m in level.markers(LevelMarker.Kind.MILK):
		_ball(m.position, 0.1, Color.WHITE)
	for m in level.markers(LevelMarker.Kind.CAT_BED):
		_ball(m.position + Vector3.UP * 0.2, 0.3, Color(1.0, 0.45, 0.1))
	for m in level.markers(LevelMarker.Kind.OWNER_BED):
		_ball(m.position + Vector3.UP * 0.9, 0.4, Color(0.8, 0.1, 0.1))
	walker = DevWalker.new()
	var spawn := level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0]
	walker.position = spawn.position + Vector3.UP * 0.1
	walker.rotation.y = spawn.rotation.y + PI
	add_child(walker)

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

func _label(text: String, pos: Vector3, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.outline_size = size / 4
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = pos
	add_child(label)
