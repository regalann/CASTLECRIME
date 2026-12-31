class_name CastleOccluders
extends RefCounted
## Dolu duvarların, döşemelerin ve tavanların içine görünmez örtü koyar: arkalarındaki odalar çizilmez.
## Kapılı ve pencereli parçada örtünün deliği vardır, içinden bakılır. Parmaklık ve geniş geçit örtülmez.

const WALLS: Array[StringName] = [&"wall", &"wall_arched", &"wall_cracked", &"wall_scaffold"]
const DOORWAY := Rect2(-1.1, 0.0, 2.2, 3.3)
const WINDOW := Rect2(-1.1, 0.9, 2.2, 2.1)
## Duvardaki açıklık (m, parçanın ortasından; y yerden). Gerçeğinden geniştir: motor örtüyü seyrek noktalardan yoklar,
## uzaktan bakınca dar bir delik iki noktanın arasında kalır, ardındaki eşya kaybolup belirirdi.
const HOLES: Dictionary[StringName, Rect2] = {
	&"wall_doorway": DOORWAY, &"wall_doorway_scaffold": DOORWAY, &"wall_gap": DOORWAY,
	&"wall_archedwindow_open": WINDOW, &"wall_archedwindow_gated": WINDOW, &"wall_archedwindow_gated_scaffold": WINDOW,
	&"wall_window_open": WINDOW, &"wall_window_open_scaffold": WINDOW,
	&"wall_crawl": Rect2(-2.0, 0.0, 4.0, 1.4),
}
const HALF := CastlePaint.TILE / 2.0

## Örtülecek parçası olmayan şatoda null döner.
static func build(castle: Node) -> OccluderInstance3D:
	var points := PackedVector3Array()
	var faces := PackedInt32Array()
	for part: Node3D in castle.find_children("*", "Node3D", true, false):
		if not part.scene_file_path.begins_with(CastlePaint.FOLDER):
			continue
		var model := part.scene_file_path.get_file().get_basename()
		for quad in _panels(model):
			var first := points.size()
			for corner in quad:
				points.append(part.global_transform * corner)
			faces.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	if points.is_empty():
		return null
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(points, faces)
	var node := OccluderInstance3D.new()
	node.occluder = shape
	return node

## Modelin örtülecek yerleri, dörder köşe.
static func _panels(model: String) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	if (model.begins_with("floor_") or model.begins_with("ceiling_")) and model.contains("_large"):
		out.append(PackedVector3Array([Vector3(-HALF, 0, -HALF), Vector3(HALF, 0, -HALF), Vector3(HALF, 0, HALF), Vector3(-HALF, 0, HALF)]))
	elif model in WALLS or HOLES.has(model):
		for pane in panes(HOLES.get(model, Rect2())):
			var to := pane.end
			out.append(PackedVector3Array([Vector3(pane.position.x, pane.position.y, 0), Vector3(to.x, pane.position.y, 0), Vector3(to.x, to.y, 0), Vector3(pane.position.x, to.y, 0)]))
	return out

## Delikten arta kalan duvar: iki yanı, altı ve üstü.
static func panes(hole: Rect2) -> Array[Rect2]:
	const WALL := Rect2(-HALF, 0.0, CastlePaint.TILE, CastlePaint.TILE)
	if not hole.has_area():
		return [WALL]
	var out: Array[Rect2] = [
		Rect2(WALL.position, Vector2(hole.position.x - WALL.position.x, WALL.size.y)),
		Rect2(hole.end.x, 0.0, WALL.end.x - hole.end.x, WALL.size.y),
		Rect2(hole.position.x, 0.0, hole.size.x, hole.position.y),
		Rect2(hole.position.x, hole.end.y, hole.size.x, WALL.end.y - hole.end.y),
	]
	return out.filter(func(pane: Rect2) -> bool: return pane.has_area())
