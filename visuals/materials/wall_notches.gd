class_name WallNotches
extends RefCounted
## Merdivenin başının altında kalan duvarın üst kenarı sondan ikinci basamağın üstüne taşar; basamağın üstünde koyu bir
## çıta gibi durur. Duvarın basamağın içinde kalan parçası kesilir. Yalnız görüntüdür, çarpışması yerinde kalır.

## Merdivenin kendi ekseninde kesilen yer: sondan ikinci basamağın üstü. Kesiğin yanlarını korkuluğun kirişi ya da
## yandaki duvar örter.
const HOLE := AABB(Vector3(-1.5, 3.79, -2.72), Vector3(3.0, 0.5, 0.6))
const MIDDLE := AABB(Vector3(-0.5, 3.79, -2.72), Vector3(1.0, 0.5, 0.6))   # buraya girmeyen duvar merdivenin yanındadır

## Kesilen duvar sayısını döndürür. Duvarlar giydirildikten sonra çağrılır.
static func cut(castle: Node3D, layout: LevelLayout) -> int:
	var done: Dictionary[String, ArrayMesh] = {}
	var count := 0
	for mesh in RoomWalls.walls(castle):
		var place := castle.global_transform.affine_inverse() * mesh.global_transform
		for stairs in layout.stairs:
			var from_stairs := place.affine_inverse() * Transform3D(Basis(Vector3.UP, deg_to_rad(stairs.yaw)), stairs.pos)
			if not (from_stairs * MIDDLE).intersects(mesh.mesh.get_aabb()):
				continue
			var hole := from_stairs * HOLE
			var key := "%s%s" % [mesh.mesh.resource_path, hole.position.snappedf(0.01)]
			if not done.has(key):
				done[key] = carved(mesh.mesh, hole)
			var coat := mesh.get_surface_override_material(0)
			mesh.mesh = done[key]
			mesh.set_surface_override_material(0, coat)
			count += 1
			break
	return count

## Kutunun içinde kalan yeri çıkarılmış mesh.
static func carved(mesh: Mesh, hole: AABB) -> ArrayMesh:
	var sides: Array[Plane] = []
	for axis in 3:
		var way := Vector3.ZERO
		way[axis] = 1.0
		sides.append(Plane(way, hole.end[axis]))
		sides.append(Plane(-way, -hole.position[axis]))
	var out := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var data := MeshDataTool.new()
		var whole := ArrayMesh.new()
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(surface))
		data.create_from_surface(whole, 0)
		var pen := SurfaceTool.new()
		pen.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in data.get_face_count():
			var ends: Array[int] = [data.get_face_vertex(face, 0), data.get_face_vertex(face, 1), data.get_face_vertex(face, 2)]
			var left := PackedVector3Array(ends.map(data.get_vertex))
			for side in sides:
				_fan(pen, data, ends, Geometry3D.clip_polygon(left, -side))
				left = Geometry3D.clip_polygon(left, side)
				if left.size() < 3:
					break
		pen.index()
		pen.commit(out)
		out.surface_set_material(surface, mesh.surface_get_material(surface))
	return out

## Üçgenden kalan çokgen; köşelerin dokusu ve yönü üçgenin köşelerinden karışır.
static func _fan(pen: SurfaceTool, data: MeshDataTool, ends: Array[int], points: PackedVector3Array) -> void:
	for i in range(1, points.size() - 1):
		for at: Vector3 in [points[0], points[i], points[i + 1]]:
			var share := Geometry3D.get_triangle_barycentric_coords(at, data.get_vertex(ends[0]), data.get_vertex(ends[1]), data.get_vertex(ends[2]))
			var normal := Vector3.ZERO
			var uv := Vector2.ZERO
			for k in 3:
				normal += data.get_vertex_normal(ends[k]) * share[k]
				uv += data.get_vertex_uv(ends[k]) * share[k]
			pen.set_normal(normal.normalized())
			pen.set_uv(uv)
			pen.set_uv2(data.get_vertex_uv2(ends[0]))   # öne taşan taşın gözü; taşın her köşesinde aynıdır
			pen.add_vertex(at)
