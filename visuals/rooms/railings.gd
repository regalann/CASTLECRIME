class_name Railings
extends Node3D
## Balkonların ve merdivenlerin korkuluğu her şatoda ayrıdır: kaz malikânesinde çapraz tahta, saat kulesinde dişliler,
## operada altın lirler, korsanda dümen, oyuncakta kalemler ve abaküs. Hangisi olduğu temada yazar (`CastleTheme.rail`).
## Bölümün kurduğu korkulukların yalnız görünüşü değişir, yerleri ve çarpışmaları olduğu gibi kalır. Boşta kalan uçlarına
## ve köşelerine, başında küçük bir süs duran direk eklenir. Modelleri assets/_build/railings.py çizer.

const E := LevelLayout.Edge
## Bölümün koyduğu parça: yerine geçenin adının sonu. Yarım parça yalnız operanın prova odasındadır, bale barı olur.
const KINDS: Dictionary[StringName, String] = {
	&"structure/barrier": "",
	&"structure/stairs_rail_4m": "_stairs",
	&"structure/barrier_half": "_half",
}
const POST := "_post"
const FINE := 0.5          # uzaktaki, başka parçaların yarı uzaklığında sadeleşir; bir salonda otuz tane olabilir

## Korkulukları değişecek şato.
var castle: Node3D

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	if theme.rail == &"":
		return
	var skin := paint(theme, LowPoly.model(part(theme, "")))
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		var model := PieceLooks.name_of(piece)
		if model in KINDS:
			_wear(piece.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D, LowPoly.model(part(theme, KINDS[model])), skin)
	for spot in posts(layout):
		var post := MeshInstance3D.new()
		_wear(post, LowPoly.model(part(theme, POST)), skin)
		post.transform = spot
		add_child(post)

static func part(theme: CastleTheme, kind: String) -> StringName:
	return StringName("decor/rail_%s%s" % [theme.rail, kind])

## Korkuluğun ve kapının boyası: taşı şatonun taşı, kumaşı halısı, ipi ipi olur. Bütün parçalar aynısını giyer.
static func paint(theme: CastleTheme, mesh: Mesh) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("../materials/railing.gdshader")
	LowPoly.wear(skin, mesh)
	skin.set_shader_parameter(&"glow", (mesh.surface_get_material(0) as BaseMaterial3D).emission_texture)
	skin.set_shader_parameter(&"cloth", WallPegsMesh.soft(theme.rug if theme.rug.a > 0.0 else theme.cloth))
	skin.set_shader_parameter(&"thread", theme.thread)
	skin.set_shader_parameter(&"stone", theme.stone)
	return skin

static func _wear(piece: MeshInstance3D, mesh: Mesh, skin: Material) -> void:
	piece.mesh = mesh
	piece.material_override = skin
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	piece.lod_bias = FINE

## Direklerin yeri: korkuluğun duvara dayanmadan bittiği ve köşe yaptığı yerler. Başındaki süs korkuluğun bittiği yöne bakar.
static func posts(layout: LevelLayout) -> Array[Transform3D]:
	# (kat, x, z) köşesinden çıkan korkulukların yönlerinin toplamı; dümdüz giden yerde sıfırdır.
	var ways: Dictionary[Vector3i, Vector3i] = {}
	var walled: Dictionary[Vector3i, bool] = {}
	for key in layout.edges:
		var edge := layout.edges[key]
		if edge == E.OPEN:
			continue
		var from := Vector3i(key.x, key.w, key.z) if key.y == 0 else Vector3i(key.x, key.z, key.w)
		var step := Vector3i(0, 1, 0) if key.y == 0 else Vector3i(0, 0, 1)
		if edge == E.RAIL:
			ways[from] = ways.get(from, Vector3i.ZERO) + step
			ways[from + step] = ways.get(from + step, Vector3i.ZERO) - step
		else:
			walled[from] = true
			walled[from + step] = true
	var out: Array[Transform3D] = []
	for at in ways:
		if walled.has(at) or ways[at] == Vector3i.ZERO:
			continue
		var turn := atan2(-ways[at].y, -ways[at].z)
		out.append(Transform3D(Basis(Vector3.UP, turn), Vector3(at.y, at.x, at.z) * Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)))
	return out
