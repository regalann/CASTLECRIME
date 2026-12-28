class_name ItemIcon
extends SubViewport
## Eşyanın gerçek modelinden küçük resim. Bir kez çizilir, sonra yalnızca dokusu kullanılır.

const _FOLDERS: Array[String] = ["res://assets/loot/", "res://assets/props/"]
## Adı dosya adından farklı olanlar.
const _FILES := { &"ITEM_MILK": "milk_bottle", &"ITEM_CLOTH": "cloth_folded", &"ITEM_WET_RAG": "cloth_wet" }
const _PIXELS := 160


## key: "ITEM_CROWN" gibi. Modeli yoksa null döner.
static func create(key: StringName) -> ItemIcon:
	var file := String(_FILES.get(key, String(key).trim_prefix("ITEM_").to_lower())) + ".glb"
	for folder in _FOLDERS:
		if ResourceLoader.exists(folder + file):
			var icon := ItemIcon.new()
			icon._show(load(folder + file) as PackedScene)
			return icon
	return null


func _show(scene: PackedScene) -> void:
	size = Vector2i(_PIXELS, _PIXELS)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var model := scene.instantiate() as Node3D
	add_child(model)
	var bounds := _bounds(model, Transform3D.IDENTITY)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(bounds.size.length() * 0.86, 0.05)
	var from := Vector3(0.55, 0.45, 1.0).normalized() * (bounds.size.length() + 1.0)
	add_child(camera)
	camera.look_at_from_position(bounds.get_center() + from, bounds.get_center())
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	add_child(world)


static func _bounds(node: Node, place: Transform3D) -> AABB:
	var out := AABB()
	if node is Node3D:
		place = place * (node as Node3D).transform
	if node is VisualInstance3D:
		out = place * (node as VisualInstance3D).get_aabb()
	for child in node.get_children():
		var inner := _bounds(child, place)
		if inner.size != Vector3.ZERO:
			out = inner if out.size == Vector3.ZERO else out.merge(inner)
	return out
