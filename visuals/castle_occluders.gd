class_name CastleOccluders
extends RefCounted
## Dolu duvarların, döşemelerin ve tavanların içine görünmez örtü koyar: arkalarındaki odalar çizilmez.
## Kapılı ve pencereli parçada örtünün deliği vardır, içinden bakılır; kapı kapalıyken deliği `DoorCover` kapatır.
## Parmaklık örtülmez.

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
	&"wall_open_scaffold": Rect2(-2.0, 0.0, 4.0, 3.4),
}
const HALF := CastlePaint.TILE / 2.0
## Duvar, üstünde durduğu döşemenin içine bu kadar iner (m). Yüksek salona bakan üst kat duvarının altı ile alttaki katın
## tavanı arasındaki bu ince aralıktan bütün odalar görünür sayılıyordu.
const SLAB := LevelLayout.STOREY - LevelLayout.CEILING
## Örtüleri yoklayan en az ışın. Motorunki çekirdek sayısına bağlıdır: dört çekirdekte ekranın her noktasına değil otuz
## noktada birine bakar, duvarın arkasındaki eşyanın çoğu çizilirdi.
const RAYS := 8192
const RAYS_SETTING := "rendering/occlusion_culling/occlusion_rays_per_thread"

static func watch(view: Viewport) -> void:
	view.use_occlusion_culling = true
	var usual: int = ProjectSettings.get_setting(RAYS_SETTING)
	RenderingServer.viewport_set_occlusion_rays_per_thread(maxi(usual, ceili(RAYS / float(OS.get_processor_count()))))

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
			var foot := pane.position.y - (SLAB if is_zero_approx(pane.position.y) else 0.0)
			out.append(PackedVector3Array([Vector3(pane.position.x, foot, 0), Vector3(to.x, foot, 0), Vector3(to.x, to.y, 0), Vector3(pane.position.x, to.y, 0)]))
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
