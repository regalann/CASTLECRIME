class_name ThiefHead
extends Node3D
## Hırsızın gövdesiz başı: yüzü, göz kapakları, ağzı ve şapkası. Başlangıcı boynudur, +Z'ye bakar.
## Saklananın dışarıdan görünen başında ve "aranıyor" afişlerinde kullanılır.

var hat: Node3D
## Şapkanın, başın tepesinden yukarıda kalan boyu (m).
var hat_height := 0.0
var face: FaceParts

static var _mesh: ArrayMesh

## `hat_name`: assets/characters içindeki şapka; boşsa şapkasızdır.
static func make(hat_name: String) -> ThiefHead:
	var head := ThiefHead.new()
	var skin := MeshInstance3D.new()
	skin.mesh = mesh()
	head.add_child(skin)
	# Göz kapaklarını ve ağzı animation/ çizer; tek kemikli bir iskelet onlara yeter.
	var bone := Skeleton3D.new()
	bone.add_bone("Head")
	head.add_child(bone)
	head.face = FaceParts.attach(bone, Vector3(0.075, 0.25, 0.162), Vector3(0.062, 0.072, 0.052), Color("c98a63"),
			Vector3(0.01, 0.072, 0.166), Vector3(0.055, 0.045, 0.012))
	if hat_name != "":
		head.hat = (load("res://assets/characters/%s.glb" % hat_name) as PackedScene).instantiate()
		head.hat_height = ItemCatalog.bounds(head.hat).end.y
		head.hat.position.y = BodyStretch.HEAD
		head.add_child(head.hat)
	return head

## Hırsız modelinin yalnızca başı, boynunun üstünden. Bütün başlarda ortaktır.
static func mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var model := ThiefView.MODEL.instantiate()
	var bones: Skeleton3D = model.find_children("*", "Skeleton3D")[0]
	var body: MeshInstance3D = bones.get_node(^"Body")
	var neck := bones.get_bone_global_rest(bones.find_bone(&"Head")).origin
	var bind := -1
	for i in body.skin.get_bind_count():
		if body.skin.get_bind_name(i) == &"Head":
			bind = i
	_mesh = ArrayMesh.new()
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var owners: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var per := owners.size() / points.size()
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var kept := 0
		for t in range(0, corners.size(), 3):
			var whole := true
			for k in 3:
				var share := 0.0
				for w in range(corners[t + k] * per, corners[t + k] * per + per):
					share += weights[w] if owners[w] == bind else 0.0
				whole = whole and share > 0.5
			if not whole:
				continue
			kept += 1
			for k in 3:
				tool.set_normal(normals[corners[t + k]])
				tool.set_uv(uvs[corners[t + k]])
				tool.add_vertex(points[corners[t + k]] - neck)
		if kept:
			tool.commit(_mesh)
			_mesh.surface_set_material(_mesh.get_surface_count() - 1, body.mesh.surface_get_material(surface))
	model.free()
	return _mesh
