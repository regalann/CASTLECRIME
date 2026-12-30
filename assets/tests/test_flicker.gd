extends TestCase
## Hiçbir modelde iki renk aynı düzlemde üst üste binmez. Binerse ekran kartı hangisinin önde olduğunu seçemez,
## oyuncu yürürken yüzey kırpışır. Kalırsa: assets/_build içinde parçalardan birini birkaç mm öne, içeri ya da kısaya al.

const NEAR := 0.0005      # m, birbirine bundan yakın paralel yüzeyler uzaktan aynı düzlemde görünür
const SMALLEST := 0.0001  # m², bundan küçük binme göze çarpmaz
const SAME_COLOR := 0.05  # kırmızı, yeşil ve mavinin toplam farkı; bunun altındaki iki renk ayırt edilmez
const SLICE := 0.001      # m, düzlemlerin başlangıç noktasına uzaklığına göre ayrıldığı dilim

## Bir modelin bütün üçgenleri; her üçgenin üç köşesi art arda durur.
class Triangles:
	var corners := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var boxes: Array[AABB] = []
	var materials: Array[BaseMaterial3D] = []
	var slices: Dictionary[int, PackedInt32Array] = {}

var _images: Dictionary[Texture2D, Image] = {}

func test_no_two_colors_share_a_plane() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json"))
	for key: String in catalog:
		var model := (load("res://assets/%s.glb" % key) as PackedScene).instantiate() as Node3D
		add_child(model)
		var worst := _worst_overlap(model)
		check("%s: %s" % [key, worst], worst == "")
		model.free()

## Görünen en büyük binmenin yeri ve alanı; yoksa boş.
func _worst_overlap(model: Node3D) -> String:
	var meshes: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(mesh)
	if model is MeshInstance3D:
		meshes.append(model)
	var all := _collect(meshes)
	var solids: Array[TriangleMesh] = []
	var largest := SMALLEST
	var worst := ""
	for slice: int in all.slices:
		var here := all.slices[slice]
		var next: PackedInt32Array = all.slices.get(slice + 1, PackedInt32Array())
		var near_by := here + next
		for i in here.size():
			var a := here[i]
			var normal := all.normals[a]
			for k in range(i + 1, near_by.size()):
				var b := near_by[k]
				if normal.dot(all.normals[b]) < 0.9998 or not all.boxes[a].intersects(all.boxes[b]):
					continue
				if absf(normal.dot(all.corners[b * 3] - all.corners[a * 3])) > NEAR:
					continue
				var shared := _shared_area(all, a, b)
				if shared.w <= largest:
					continue
				var at := Vector3(shared.x, shared.y, shared.z)
				if _color_gap(all, a, b, at) < SAME_COLOR:
					continue
				if solids.is_empty():
					for mesh in meshes:
						solids.append(mesh.mesh.generate_triangle_mesh())
				if _is_seen(meshes, solids, at, normal):
					largest = shared.w
					worst = "%s ile %s %s noktasında %.0f cm² üst üste" % [
							all.materials[a].resource_name, all.materials[b].resource_name, at.snappedf(0.01), shared.w * 10000.0]
	return worst

func _collect(meshes: Array[MeshInstance3D]) -> Triangles:
	var all := Triangles.new()
	for mesh in meshes:
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = mesh.global_transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var material := mesh.get_active_material(surface) as BaseMaterial3D
			for t in range(0, index.size(), 3):
				var a := points[index[t]]
				var b := points[index[t + 1]]
				var c := points[index[t + 2]]
				var cross := (c - a).cross(b - a)
				if cross.length() < 0.02 * SMALLEST:  # çizgi kadar ince üçgen
					continue
				var normal := cross.normalized()
				var slice := roundi(normal.dot(a) / SLICE)
				if slice not in all.slices:
					all.slices[slice] = PackedInt32Array()
				all.slices[slice].append(all.normals.size())
				all.normals.append(normal)
				all.corners.append_array([a, b, c])
				all.uvs.append_array([uvs[index[t]], uvs[index[t + 1]], uvs[index[t + 2]]])
				all.boxes.append(AABB(a, Vector3.ZERO).expand(b).expand(c).grow(NEAR))
				all.materials.append(material)
	return all

## İki üçgenin ortak bölümünün ortası (xyz) ve alanı (w).
func _shared_area(all: Triangles, a: int, b: int) -> Vector4:
	var origin := all.corners[a * 3]
	var right := (all.corners[a * 3 + 1] - origin).normalized()
	var up := all.normals[a].cross(right)
	var flat: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	for side in 2:
		for k in 3:
			var way := all.corners[(b if side else a) * 3 + k] - origin
			flat[side].append(Vector2(way.dot(right), way.dot(up)))
	var area := 0.0
	var middle := Vector2.ZERO
	for shape in Geometry2D.intersect_polygons(flat[0], flat[1]):
		for k in shape.size():
			area += shape[k - 1].cross(shape[k]) * 0.5
			middle += shape[k] / shape.size()
	var at := origin + right * middle.x + up * middle.y
	return Vector4(at.x, at.y, at.z, absf(area))

## Renk ve cila farkının toplamı: yaldızla kumaş aynı renkte olsa da ışıkta ayrı görünür.
func _color_gap(all: Triangles, a: int, b: int, at: Vector3) -> float:
	var material := all.materials[a]
	if material != all.materials[b]:
		return INF
	var gap := 0.0
	for texture: Texture2D in [material.albedo_texture, material.roughness_texture]:
		if texture:
			var first := _color_at(all, texture, a, at)
			var second := _color_at(all, texture, b, at)
			gap += absf(first.r - second.r) + absf(first.g - second.g) + absf(first.b - second.b)
	return gap

func _color_at(all: Triangles, texture: Texture2D, triangle: int, at: Vector3) -> Color:
	if texture not in _images:
		_images[texture] = texture.get_image()
		if _images[texture].is_compressed():
			_images[texture].decompress()
	var share := Geometry3D.get_triangle_barycentric_coords(
			at, all.corners[triangle * 3], all.corners[triangle * 3 + 1], all.corners[triangle * 3 + 2])
	var uv := all.uvs[triangle * 3] * share.x + all.uvs[triangle * 3 + 1] * share.y + all.uvs[triangle * 3 + 2] * share.z
	var image := _images[texture]
	return image.get_pixelv((uv.posmod(1.0) * Vector2(image.get_size())).floor())

## Nokta en az bir yönden görünüyor mu? Başka parçanın içinde kalan binmeler zararsızdır.
func _is_seen(meshes: Array[MeshInstance3D], solids: Array[TriangleMesh], at: Vector3, normal: Vector3) -> bool:
	var side := normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	for tilt: float in [0.0, 0.9, 1.3]:
		for turn in 6 if tilt else 1:
			var way := normal.rotated(side, tilt).rotated(normal, turn * TAU / 6.0)
			var free := true
			for i in meshes.size():
				var inverse := meshes[i].global_transform.affine_inverse()
				free = free and solids[i].intersect_ray(inverse * (at + normal * 2.0 * NEAR), inverse.basis * way).is_empty()
			if free:
				return true
	return false
