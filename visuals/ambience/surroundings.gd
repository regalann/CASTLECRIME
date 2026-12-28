class_name CastleSurroundings
extends Node3D
## Şatonun dışı: duvarların üstünden ve pencerelerden görünen orman ya da deniz. Çarpışması yoktur.

const REACH := 70.0        # m, zeminin şatodan taştığı uzaklık
const TREE := preload("res://assets/structure/tree.glb")
const TREES := 130
const NEAR := 5.0          # m, duvara en yakın ağaç
const FAR := 34.0
const GROUND_Y := -0.15
const SEA_Y := -0.7
const SEA_CELL := 1.6      # m

func setup(theme: CastleTheme, bounds: AABB) -> void:
	var center := Vector3(bounds.get_center().x, 0, bounds.get_center().z)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(bounds.size.x, bounds.size.z) + Vector2.ONE * REACH * 2.0
	ground.mesh = plane
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	if theme.outside == CastleTheme.Outside.SEA:
		plane.subdivide_width = ceili(plane.size.x / SEA_CELL)
		plane.subdivide_depth = ceili(plane.size.y / SEA_CELL)
		var sea := TideWater.paint(theme)
		sea.set_shader_parameter(&"wave_height", 0.22)
		sea.set_shader_parameter(&"wave_scale", 0.45)
		ground.material_override = sea
		ground.position = center + Vector3.UP * SEA_Y
		return
	var soil := StandardMaterial3D.new()
	soil.albedo_color = theme.grass.darkened(0.35)
	soil.roughness = 1.0
	soil.metallic_specular = 0.0
	ground.material_override = soil
	ground.position = center + Vector3.UP * GROUND_Y
	_plant(theme, bounds)

## Ağaçlar her makinede aynı yerdedir, tohumu temanın adıdır.
func _plant(theme: CastleTheme, bounds: AABB) -> void:
	var source := TREE.instantiate()
	var model := source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var forest := MultiMesh.new()
	forest.transform_format = MultiMesh.TRANSFORM_3D
	forest.mesh = model.mesh
	forest.instance_count = TREES
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.id.hash()
	var center := bounds.get_center()
	for i in TREES:
		# Dikdörtgenin çevresinde rastgele bir yön, duvardan rastgele bir uzaklık.
		var angle := rng.randf() * TAU
		var way := Vector2(cos(angle), sin(angle))
		var edge := minf(bounds.size.x / 2.0 / maxf(absf(way.x), 0.001), bounds.size.z / 2.0 / maxf(absf(way.y), 0.001))
		var at := way * (edge + rng.randf_range(NEAR, FAR) / maxf(absf(way.x), absf(way.y)))
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 2.1))
		forest.set_instance_transform(i, Transform3D(turn, Vector3(center.x + at.x, GROUND_Y, center.z + at.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = forest
	var own := model.mesh.surface_get_material(0) as BaseMaterial3D
	if own and own.albedo_texture:
		node.material_override = CastlePaint.material(theme, own.albedo_texture)
	add_child(node)
	source.free()
