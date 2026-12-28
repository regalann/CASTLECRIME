class_name CastlePaint
extends RefCounted
## Şatonun yapı parçalarını temanın rengine boyar. Mesh'lere dokunmaz, üstlerine tek ortak malzeme verir;
## böylece farklı parçalar tek seferde çizilir. Mobilya ve ganimet kendi renginde kalır.

const FOLDER := "res://assets/structure/"
const TILE := 4.0          # m, bir duvar ya da döşeme parçasının kenarı
## Tavanların çizim katmanı. Ay bu katmanı aydınlatmaz: gölgesinin payı yüzünden kirişlere testere dişi gibi sızıyordu.
const CEILING_LAYER := 1 << 9
## Bütün şatoyu kaplayan tek parça örneklerin (kuleler, çatı örtüsü, kirişler) çizim katmanı. Alevlerin gölgesi bu
## katmanı saymaz: sayarsa her meşale her karede şatonun bütün kulelerini gölge haritasına yeniden çizer.
const OUTER_LAYER := 1 << 10
## Bunlar kendi parlaklığını korur.
const KEEP: Array[String] = ["metal", "glow", "gem"]

static func material(theme: CastleTheme, atlas: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("castle_stone.gdshader")
	m.set_shader_parameter(&"atlas", atlas)
	m.set_shader_parameter(&"stone", theme.stone)
	m.set_shader_parameter(&"wood", theme.wood)
	m.set_shader_parameter(&"grass", theme.grass)
	return m

## Ay ışığı tavan tahtalarının arasından sızmasın diye tavanların üstüne konan, yalnızca gölgesi olan örtü.
## Tavanı olmayan şatoda null döner.
static func roof(castle: Node) -> MultiMeshInstance3D:
	var ceilings := castle.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return n.scene_file_path.begins_with(FOLDER + "ceiling"))
	if ceilings.is_empty():
		return null
	var slab := BoxMesh.new()
	slab.size = Vector3(4.1, 0.05, 4.1)
	var cover := MultiMesh.new()
	cover.transform_format = MultiMesh.TRANSFORM_3D
	cover.mesh = slab
	cover.instance_count = ceilings.size()
	for i in ceilings.size():
		cover.set_instance_transform(i, (ceilings[i] as Node3D).global_transform.translated(Vector3.UP * 0.16))
	var node := MultiMeshInstance3D.new()
	node.multimesh = cover
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.layers = OUTER_LAYER
	return node

## Boyanan yüzey sayısını döndürür.
static func apply(castle: Node, theme: CastleTheme) -> int:
	var paints: Dictionary[Texture2D, ShaderMaterial] = {}
	var count := 0
	for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or not mesh.mesh.resource_path.begins_with(FOLDER):
			continue
		# Tek yüzlü parçalar da gölge düşürsün.
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		if mesh.mesh.resource_path.begins_with(FOLDER + "ceiling"):
			mesh.layers = CEILING_LAYER
		for surface in mesh.mesh.get_surface_count():
			var own := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if own == null or own.albedo_texture == null or own.resource_name in KEEP:
				continue
			if not paints.has(own.albedo_texture):
				paints[own.albedo_texture] = material(theme, own.albedo_texture)
			mesh.set_surface_override_material(surface, paints[own.albedo_texture])
			count += 1
	return count
