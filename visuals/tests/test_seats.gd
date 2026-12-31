extends TestCase
## Sandalyeler masalarına bakar. Haritalar yönü modelin ilk hâline göre verir; modeli yeniden çizerken önü dönerse
## bütün masaların sandalyeleri birden yan durur. Kalırsa: assets/_build içinde modelin önünü eski yönüne çevir.

const SEAT := 0.55     # m, bunun üstünde kalan köşeler sırtlıktır
const NEAR := 1.0      # m, masanın kenarına bundan yakın sandalye o masanındır
const FACING := 0.7    # önü masaya bu kadar dönük olmalı (1 tam karşısı)

func test_every_chair_faces_its_table() -> void:
	var fronts: Dictionary[StringName, Vector3] = {}
	var seated := 0
	for path: String in CastleList.PATHS + [CastleList.HIDEOUT]:
		var pieces := _pieces(path)
		for chair in pieces:
			if not String(chair.model).begins_with("furniture/chair_"):
				continue
			if not fronts.has(chair.model):
				fronts[chair.model] = _front(chair.model)
			var way := _to_table(chair, pieces)
			var facing := Basis(Vector3.UP, deg_to_rad(chair.yaw)) * fronts[chair.model]
			if way == Vector3.ZERO:
				continue
			seated += 1
			check("%s, %s: %s masasına bakmıyor" % [path.get_file(), chair.room, chair.model], facing.dot(way) > FACING)
	check("masası olan sandalye bulunamadı", seated > 10)

func _pieces(path: String) -> Array[LevelLayout.Piece]:
	var level: Level = (load(path) as PackedScene).instantiate()
	var layout: LevelLayout = level.layout_script.new()
	level.free()
	return layout.pieces

## Sandalyeden en yakın masanın kenarına giden yön; yakınında masa yoksa sıfır.
func _to_table(chair: LevelLayout.Piece, pieces: Array[LevelLayout.Piece]) -> Vector3:
	var best := Vector3.ZERO
	var nearest := NEAR
	for table in pieces:
		if not "table" in String(table.model) or absf(table.pos.y - chair.pos.y) > 0.5:
			continue
		var box := LevelKit.body(table.model)
		var at := table.transform().affine_inverse() * chair.pos
		var edge := Vector3(clampf(at.x, box.position.x, box.end.x), at.y, clampf(at.z, box.position.z, box.end.z))
		if at.distance_to(edge) < nearest:
			nearest = at.distance_to(edge)
			best = Basis(Vector3.UP, deg_to_rad(table.yaw)) * at.direction_to(edge)
	return best

## Modelin önü: sırtlığının tam karşısı.
func _front(model: StringName) -> Vector3:
	var chair := (load("res://assets/%s.glb" % model) as PackedScene).instantiate()
	var back := Vector3.ZERO
	for mesh: MeshInstance3D in chair.find_children("*", "MeshInstance3D", true, false):
		for corner: Vector3 in mesh.mesh.get_faces():
			if corner.y > SEAT:
				back += corner
	chair.free()
	back.y = 0.0
	return -back.normalized()
