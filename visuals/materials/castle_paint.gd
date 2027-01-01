class_name CastlePaint
extends RefCounted
## Şatonun yapı parçalarını temanın rengine boyar. Mesh'lere dokunmaz, üstlerine tek ortak malzeme verir;
## böylece farklı parçalar tek seferde çizilir. Mobilyanın yalnızca kumaşı boyanır, ganimet kendi renginde kalır.

const FOLDER := "res://assets/structure/"
const FURNITURE := "res://assets/furniture/"
## Tahtası damarlanan modellerin klasörleri.
const TIMBERED: Array[String] = [FURNITURE, "res://assets/hide_spots/", "res://assets/hideout/"]
## Tahtasının damarı çizilen boya (assets/_build/treasure_art.py).
const JOINERY := "treasure"
## Kumaşı mavi olan mobilyalar; hepsi aynı dokuyu kullanır.
const SOFT: Array[String] = ["couch", "armchair", "bed_double", "bed_single", "chair_a"]
## Dikdörtgen kilimlerin ucundaki saçağın boyu, m (assets/_build/rugs.py).
const FRINGE := 0.10
const TILE := 4.0          # m, bir duvar ya da döşeme parçasının kenarı
## Tavanların çizim katmanı. Ay bu katmanı aydınlatmaz: gölgesinin payı yüzünden kirişlere testere dişi gibi sızıyordu.
const CEILING_LAYER := 1 << 9
## Bütün şatoyu kaplayan tek parça örneklerin (kuleler, çatı örtüsü, kirişler) çizim katmanı. Alevlerin gölgesi bu
## katmanı saymaz: sayarsa her meşale her karede şatonun bütün kulelerini gölge haritasına yeniden çizer.
const OUTER_LAYER := 1 << 10
## Yaprakları rüzgârda salınan modeller.
const LEAFY: Array[String] = ["tree", "hedge"]
## Bunlar kendi parlaklığını korur.
const KEEP: Array[String] = ["metal", "glow", "gem", "treasure"]

static func material(theme: CastleTheme, atlas: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("castle_stone.gdshader")
	m.set_shader_parameter(&"atlas", atlas)
	m.set_shader_parameter(&"swatches", swatches(atlas))
	m.set_shader_parameter(&"stone", theme.stone)
	m.set_shader_parameter(&"wood", theme.wood)
	m.set_shader_parameter(&"grass", theme.grass)
	return m

## Boya dokusundaki renk hücreleri, yan yana ve alt alta: kare olan KayKit'in, uzun olan hazinenin, ince şerit paletindir.
static func swatches(atlas: Texture2D) -> Vector2:
	if atlas.get_width() == atlas.get_height():
		return Vector2(8, 4)
	return Vector2(32, 8 if atlas.get_height() > atlas.get_width() else 1)

## Ağaçların yaprak rengi.
static func leaf(theme: CastleTheme) -> Color:
	return theme.canopy if theme.canopy.a > 0.0 else theme.grass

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

## Mobilyanın kumaşını şatonun renginde dokur: hazır kilimler, koltuklar, yatak örtüleri; tahtasına damar verir. Saklanılan
## yatak ve perde uzaktan tanınsın diye her şatoda aynı kırmızıda kalır.
static func upholster(castle: Node, theme: CastleTheme) -> void:
	var cloth := theme.rug if theme.rug.a > 0.0 else theme.cloth
	var braid := ShaderMaterial.new()
	braid.shader = preload("braid.gdshader")
	braid.set_shader_parameter(&"cloth", cloth)
	braid.set_shader_parameter(&"thread", theme.thread)
	braid.set_shader_parameter(&"accent", theme.petals[0])
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("upholstery.gdshader")
	fabric.set_shader_parameter(&"cloth", theme.fabric if theme.fabric.a > 0.0 else cloth)
	var wood: ShaderMaterial
	for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or not TIMBERED.any(mesh.mesh.resource_path.begins_with):
			continue
		var model := mesh.mesh.resource_path.trim_prefix(FURNITURE)
		if model.begins_with("rug_"):
			var half := mesh.mesh.get_aabb().size / 2.0
			if "rectangle" in model:
				half.x -= FRINGE
			mesh.material_override = braid
			mesh.set_instance_shader_parameter(&"shape", Vector3(half.x, half.z, half.z * 0.62 if "oval" in model else 0.02))
		elif SOFT.any(model.begins_with):
			var own := mesh.mesh.surface_get_material(0) as BaseMaterial3D
			fabric.set_shader_parameter(&"atlas", own.albedo_texture)
			fabric.set_shader_parameter(&"finish", own.roughness_texture)
			mesh.material_override = fabric
		elif mesh.material_override == null:
			for surface in mesh.mesh.get_surface_count():
				var own := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
				if own and own.resource_name == JOINERY and mesh.get_surface_override_material(surface) == null:
					if wood == null:
						wood = timber(own)
					mesh.set_surface_override_material(surface, wood)

## Modelin kendi boyasının, tahtasında damar görüneni.
static func timber(own: BaseMaterial3D, shader: Shader = preload("joinery.gdshader")) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter(&"atlas", own.albedo_texture)
	m.set_shader_parameter(&"finish", own.roughness_texture)
	m.set_shader_parameter(&"glow", own.emission_texture)
	return m

## Boyanan yüzey sayısını döndürür.
static func apply(castle: Node, theme: CastleTheme) -> int:
	var paints: Dictionary[Texture2D, ShaderMaterial] = {}
	var leaves: Dictionary[Color, ShaderMaterial] = {}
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
			if LEAFY.any(mesh.mesh.resource_path.get_file().begins_with):
				var green := leaf(theme) if mesh.mesh.resource_path.get_file().begins_with("tree") else theme.grass
				if not leaves.has(green):
					leaves[green] = paints[own.albedo_texture].duplicate()
					leaves[green].shader = preload("castle_leaves.gdshader")
					leaves[green].set_shader_parameter(&"grass", green)
				mesh.set_surface_override_material(surface, leaves[green])
			else:
				mesh.set_surface_override_material(surface, paints[own.albedo_texture])
			count += 1
	return count
