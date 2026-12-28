class_name CastlePaint
extends RefCounted
## Şatonun yapı parçalarını temanın rengine boyar. Mesh'lere dokunmaz, üstlerine tek ortak malzeme verir;
## böylece farklı parçalar tek seferde çizilir. Mobilya ve ganimet kendi renginde kalır.

const FOLDER := "res://assets/structure/"
const ATLAS := preload("res://assets/textures/dungeon_texture.png")
const ATLAS_MATERIAL := "texture"

static func material(theme: CastleTheme) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("castle_stone.gdshader")
	m.set_shader_parameter(&"atlas", ATLAS)
	m.set_shader_parameter(&"stone", theme.stone)
	m.set_shader_parameter(&"wood", theme.wood)
	return m

## Boyanan yüzey sayısını döndürür.
static func apply(castle: Node, theme: CastleTheme) -> int:
	var paint := material(theme)
	var count := 0
	for part: Node in [castle] + castle.find_children("*", "Node3D", true, false):
		if not part.scene_file_path.begins_with(FOLDER):
			continue
		for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var own := mesh.mesh.surface_get_material(surface)
				if own and own.resource_name == ATLAS_MATERIAL:
					mesh.set_surface_override_material(surface, paint)
					count += 1
	return count
