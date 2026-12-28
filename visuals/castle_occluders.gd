class_name CastleOccluders
extends RefCounted
## Dolu duvarların, döşemelerin ve tavanların içine görünmez örtü koyar: arkalarındaki odalar çizilmez.
## Kapı, pencere ve geçit parçalarına konmaz, onların içinden bakılır.

const WALLS: Array[StringName] = [&"wall", &"wall_arched"]
const HALF := CastlePaint.TILE / 2.0

## Örtülecek parçası olmayan şatoda null döner.
static func build(castle: Node) -> OccluderInstance3D:
	var points := PackedVector3Array()
	var faces := PackedInt32Array()
	for part: Node3D in castle.find_children("*", "Node3D", true, false):
		if not part.scene_file_path.begins_with(CastlePaint.FOLDER):
			continue
		var model := part.scene_file_path.get_file().get_basename()
		var corners: Array[Vector3] = []
		if model in WALLS:
			corners = [Vector3(-HALF, 0, 0), Vector3(HALF, 0, 0), Vector3(HALF, CastlePaint.TILE, 0), Vector3(-HALF, CastlePaint.TILE, 0)]
		elif (model.begins_with("floor_") or model.begins_with("ceiling_")) and model.contains("_large"):
			corners = [Vector3(-HALF, 0, -HALF), Vector3(HALF, 0, -HALF), Vector3(HALF, 0, HALF), Vector3(-HALF, 0, HALF)]
		else:
			continue
		var first := points.size()
		for corner in corners:
			points.append(part.global_transform * corner)
		faces.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	if points.is_empty():
		return null
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(points, faces)
	var node := OccluderInstance3D.new()
	node.occluder = shape
	return node
