class_name CastleLedges
extends MultiMeshInstance3D
## Altı boşta kalan üst kat duvarlarını ve korkulukları taşıyan taş kirişler. Duvar modelinin altı açıktır:
## kiriş olmasa aşağıdan bakan, duvarın içinden üst kattaki odayı görürdü.

const E := LevelLayout.Edge
## Kirişin duvarın ortasından boşluğa doğru eni (m). Yazılmayan her kenar duvardır.
const DEPTHS: Dictionary[LevelLayout.Edge, float] = { E.OPEN: 0.04, E.RAIL: 0.27 }
const WALL_DEPTH := 0.52
const HEIGHT := 0.28          # m, üst katın döşemesinden tavan tahtalarının az altına
const INSIDE := 0.03          # m, tavanın kenarına giren pay
const STONE := Vector2(0.058, 0.120)     # duvar süpürgeliğinin atlastaki yeri

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var beams := spots(layout)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _block()
	multimesh.instance_count = beams.size()
	for i in beams.size():
		multimesh.set_instance_transform(i, beams[i])
	var wall := LevelKit.create(&"structure/wall")
	var own := (wall.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
	material_override = CastlePaint.material(theme, own.albedo_texture)
	wall.free()
	layers = CastlePaint.OUTER_LAYER

## Kirişlerin yeri ve ölçüsü; 1 m'lik küp bununla çarpılır.
static func spots(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for key in layout.edges:
		if layout.edges.get(key - Vector4i(1, 0, 0, 0), E.OPEN) not in CastleWalls.SEE_THROUGH:
			continue
		var cells := layout.edge_cells(key)
		var hanging: Array[bool] = []
		for cell in cells:
			hanging.append(CastleWalls.is_over_void(layout, key.x, cell))
		# İki yanı da boşluk olan açık kenarda kapatılacak bir şey yoktur.
		if layout.edges[key] == E.OPEN and hanging[0] == hanging[1]:
			continue
		for side in 2:
			if not hanging[side]:
				continue
			var at := CastleWalls.facing(layout, key, side)
			var depth: float = DEPTHS.get(layout.edges[key], WALL_DEPTH)
			var along := Vector2i(roundi(at.basis.x.x), roundi(at.basis.x.z))
			# Boşluk yana doğru da sürüyorsa köşe açık kalmasın diye kiriş kendi eni kadar uzar.
			var right := depth if CastleWalls.is_over_void(layout, key.x, cells[side] + along) else 0.0
			var left := depth if CastleWalls.is_over_void(layout, key.x, cells[side] - along) else 0.0
			var size := Vector3(LevelLayout.CELL + right + left, HEIGHT, depth + INSIDE)
			var middle := Vector3((right - left) / 2.0, -HEIGHT / 2.0, (depth - INSIDE) / 2.0)
			out.append(at * Transform3D(Basis.from_scale(size), middle))
	return out

## Her yanı aynı taş renginde 1 m'lik küp.
static func _block() -> ArrayMesh:
	var arrays := BoxMesh.new().get_mesh_arrays()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	uvs.fill(STONE)
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
