extends TestCase
## Üssün modelleri: üstüne bir şey konan yerler, dart tahtası, kâğıtlar, hatıralar ve kapı açan özel eşyalar.

## Model -> [yer adı, kaç tane, iki yerin arası en az (m)].
const PLACES: Dictionary[String, Array] = {
	"map_table": ["slot_", 10, 0.4], "workbench": ["slot_", 4, 0.4], "tool_shelf": ["slot_", 8, 0.5], "van_shelf": ["slot_", 5, 0.3],
	"hat_rack": ["slot_", 5, 0.4], "trophy_wall": ["slot_", 10, 0.55], "card_table": ["hand_", 4, 0.6],
}
const TURNING: Dictionary[String, Dictionary] = {
	"mill_gears": { "main_shaft": Vector3.ZERO, "wind_shaft": Vector3(0, 10.0, 0), "lay_shaft": Vector3(0, 3.1, 0) },
	"millstones": { "runner_stone": Vector3(0, 0.8, 0) },
}
## Ejderha anahtarının parçaları bu arayla yan yana konunca tek anahtar olur.
const KEY_PITCH := 0.36

func _open(key: String) -> Node3D:
	var model := (load("res://assets/%s.glb" % key) as PackedScene).instantiate() as Node3D
	add_child(model)
	return model

func _bounds(model: Node3D) -> AABB:
	var out := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		out = box if out.size == Vector3.ZERO else out.merge(box)
	return out

func test_places_stand_on_the_model() -> void:
	for name: String in PLACES:
		var model := _open("hideout/" + name)
		var solids := {}
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			solids[mesh] = mesh.mesh.generate_triangle_mesh()
		var places: Array[Vector3] = []
		for i: int in PLACES[name][1]:
			var place := model.find_child("%s%d" % [PLACES[name][0], i + 1], true, false) as Node3D
			check("%s içinde %s%d yok" % [name, PLACES[name][0], i + 1], place != null)
			if place == null:
				continue
			var at := place.global_position
			check("%s dik durur" % place.name, place.global_basis.y.is_equal_approx(Vector3.UP))
			var gap := INF
			for mesh: MeshInstance3D in solids:
				var inverse := mesh.global_transform.affine_inverse()
				var hit: Dictionary = (solids[mesh] as TriangleMesh).intersect_ray(inverse * (at + Vector3.UP * 0.05), inverse.basis * Vector3.DOWN)
				if hit:
					gap = minf(gap, absf((mesh.global_transform * (hit.position as Vector3)).y - at.y))
			check("%s/%s yüzeyden %.3f m uzakta" % [name, place.name, gap], gap < 0.012)
			for other in places:
				check("%s: %s ile arası %.2f m" % [name, place.name, at.distance_to(other)], at.distance_to(other) >= PLACES[name][2])
			places.append(at)
		model.free()

func test_chairs_face_the_table() -> void:
	var table := _open("hideout/card_table")
	for i in 4:
		var seat := table.find_child("seat_%d" % (i + 1), true, false) as Node3D
		near("sandalye %d yerde" % (i + 1), seat.position.y, 0.0)
		check("sandalye %d masaya bakar" % (i + 1), seat.basis.z.dot(-seat.position.normalized()) > 0.999)
	var first := (table.find_child("seat_1", true, false) as Node3D).position
	check("ilk sandalye öndedir", first.z > 1.0 and absf(first.x) < 0.001)

func test_turning_parts() -> void:
	for name: String in TURNING:
		var model := _open("hideout/" + name)
		for part: String in TURNING[name]:
			var node := model.find_child(part, true, false) as MeshInstance3D
			check("%s içinde %s yok" % [name, part], node != null)
			if node:
				check("%s dönme noktası %s" % [part, node.position], node.position.is_equal_approx(TURNING[name][part]))

func test_long_chandelier_hangs_four_meters_lower() -> void:
	var short := _open("props/chandelier")
	var long := _open("props/chandelier_long")
	near("asıldığı yer", _bounds(long).end.y, _bounds(short).end.y, 0.001)
	near("alt ucu", _bounds(long).position.y, _bounds(short).position.y - 4.0, 0.001)
	near("alevler", (long.find_child("flames") as MeshInstance3D).get_aabb().position.y, (short.find_child("flames") as MeshInstance3D).get_aabb().position.y - 4.0, 0.001)

# --- Dart ---

## Tahtadaki her üçgen tek bir gözün içindedir ve o gözün rengindedir.
func test_dart_face_matches_the_drawing() -> void:
	var board := _open("hideout/dart_board") as Node3D
	var bull := (board.find_child("bull", true, false) as Node3D).global_position
	var colors: Dictionary[String, Color] = {}
	var seen := 0
	for mesh: MeshInstance3D in board.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var image := (mesh.mesh.surface_get_material(surface) as BaseMaterial3D).albedo_texture.get_image()
			for t in range(0, index.size(), 3):
				var corners: Array[Vector2] = []
				for k in 3:
					var at := points[index[t + k]] - bull
					if absf(at.z) < 0.0005:
						corners.append(Vector2(at.x, at.y))
				if corners.size() < 3:
					continue
				var middle := (corners[0] + corners[1] + corners[2]) / 3.0
				if middle.length() > DartFace.RIM:
					continue
				seen += 1
				for corner in corners:
					equal("%s ile %s aynı gözde" % [middle, corner], DartFace.score(middle.lerp(corner, 0.97)), DartFace.score(middle))
				var pixel := image.get_pixelv(uvs[index[t]] * Vector2(image.get_size()))
				var kind := _dart_kind(middle)
				if kind not in colors:
					colors[kind] = pixel
				check("%s: %s tek renk" % [middle, kind], colors[kind].is_equal_approx(pixel))
	check("tahtanın yüzü bulundu: %d üçgen" % seen, seen >= 60 * 12)
	check("komşu dilimler ayrı renk", colors["tek siyah"] != colors["tek krem"] and colors["çok siyah"] != colors["çok krem"])

## Gözün türü: ortası, halkaları ve komşusundan ayrılan dilimleri.
func _dart_kind(at: Vector2) -> String:
	var score := DartFace.score(at)
	if score in [50, 25] and at.length() <= DartFace.OUTER_BULL:
		return str(score)
	if score == 0:
		return "kenar"
	var side := "siyah" if DartFace.SECTORS.find(DartFace.sector(at)) % 2 == 0 else "krem"
	return ("tek " if score == DartFace.sector(at) else "çok ") + side

func test_dart_scores() -> void:
	var up := Vector2.UP * -1.0
	equal("ortası", DartFace.score(Vector2.ZERO), 50)
	equal("ortasının çevresi", DartFace.score(up * 0.05), 25)
	equal("tepedeki dilim", DartFace.score(up * 0.12), 20)
	equal("üçlü 20", DartFace.score(up * 0.20), 60)
	equal("ikili 20", DartFace.score(up * 0.32), 40)
	equal("rakamların yazdığı kenar", DartFace.score(up * 0.40), 0)
	equal("sağdaki dilim", DartFace.sector(Vector2(0.2, 0.0)), 6)
	equal("alttaki dilim", DartFace.sector(Vector2(0.0, -0.2)), 3)
	equal("soldaki dilim", DartFace.sector(Vector2(-0.2, 0.0)), 11)

## Oku durduran yüzey, çizilen yüzdür.
func test_a_dart_stops_at_the_painted_face() -> void:
	var board := _open("hideout/dart_board")
	var bull := (board.find_child("bull", true, false) as Node3D).global_position
	await frames(2)
	var space := board.get_world_3d().direct_space_state
	for at: Vector2 in [Vector2.ZERO, Vector2(0.3, 0.1), Vector2(-0.2, -0.38)]:
		var spot := bull + Vector3(at.x, at.y, 0.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.BACK, spot + Vector3.FORWARD))
		check("ok bir şeye çarpar", not hit.is_empty())
		if hit:
			near("okun durduğu yer", hit.position.z, bull.z, 0.002)

# --- Kâğıtlar ---

func test_every_card_has_its_own_face() -> void:
	var sheet := Rect2(Vector2.ZERO, CardFace.SHEET.get_size())
	var used: Array[Rect2] = [CardFace.back_region()]
	for suit in CardFace.SUITS:
		for rank in range(1, CardFace.RANKS + 1):
			var region := CardFace.region(rank, suit)
			check("%d/%d dokunun içinde" % [rank, suit], sheet.encloses(region) and region not in used)
			used.append(region)
		equal("as iki sayıyla da çağrılır", CardFace.region(14, suit), CardFace.region(1, suit))

func test_card_shows_the_asked_face() -> void:
	var card := _open("hideout/card")
	var other := _open("hideout/card")
	var paper := card.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var face := range(paper.mesh.get_surface_count()).filter(
			func(i: int) -> bool: return paper.mesh.surface_get_material(i).resource_name == "card_face")[0] as int
	var uvs: PackedVector2Array = paper.mesh.surface_get_arrays(face)[Mesh.ARRAY_TEX_UV]
	for ask: Vector2i in [Vector2i(1, 0), Vector2i(7, 1), Vector2i(12, 2), Vector2i(13, 3), Vector2i(14, 3)]:
		CardFace.apply(card, ask.x, ask.y)
		var material := paper.get_active_material(face) as BaseMaterial3D
		var region := CardFace.region(ask.x, ask.y).grow(1.0)
		for uv in uvs:
			var at := (uv + Vector2(material.uv1_offset.x, material.uv1_offset.y)) * CardFace.SHEET.get_size()
			check("%s yüzü %s, dokuda %s" % [ask, region, at], region.has_point(at))
	CardFace.apply(other, 14, 3)
	var twin := other.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	check("aynı kâğıt aynı malzemeyi kullanır", twin.get_active_material(face) == paper.get_active_material(face))
	check("arka yüz değişmez", range(paper.mesh.get_surface_count()).all(
			func(i: int) -> bool: return i == face or paper.get_surface_override_material(i) == null))

# --- Hatıralar, geliştirmeler, özel eşyalar ---

func test_every_castle_has_a_trophy() -> void:
	for castle in Castles.LIST:
		var path := "hideout/trophy_%s" % castle.id
		check("%s yok" % path, ResourceLoader.exists("res://assets/%s.glb" % path))
		if not ResourceLoader.exists("res://assets/%s.glb" % path):
			continue
		var box := _bounds(_open(path))
		near("%s yerde durur" % path, box.position.y, 0.0, 0.003)
		# Hatıra duvarının gözü 0,55 m eninde, 0,65 m boyunda; arkada 0,126 m yer vardır
		check("%s göze sığar: %s" % [path, box], maxf(-box.position.x, box.end.x) < 0.24 and box.end.y < 0.55 and box.position.z > -0.126 and box.end.z < 0.14)

func test_every_upgrade_has_a_model() -> void:
	for id: StringName in HideoutCatalog.UPGRADES.keys() + [&"snow_chain"]:
		var path := "hideout/upgrade_%s" % id
		check("%s yok" % path, ResourceLoader.exists("res://assets/%s.glb" % path))
		if ResourceLoader.exists("res://assets/%s.glb" % path):
			var size := _bounds(_open(path)).size
			check("%s tezgâhtaki yerine sığar: %s" % [path, size], size.x < 0.46 and size.y < 0.45 and size.z < 0.34)

func test_entry_items_fit_their_shelf() -> void:
	for name in HideoutCatalog.TREASURES:
		var box := _bounds(_open("loot/" + name))
		near("%s yerde durur" % name, box.position.y, 0.0, 0.003)
		check("%s ortada: %s" % [name, box], absf(box.get_center().x) < 0.01 and absf(box.get_center().z) < 0.01)
		check("%s rafa sığar: %s" % [name, box.size], box.size.x <= 0.5 and box.size.y <= 0.45 and box.size.z <= 0.3)

func test_dragon_key_parts_join() -> void:
	for i in 3:
		var box := _bounds(_open("loot/dragon_key_%d" % (i + 1)))
		# Kırığın dişleri komşunun dişlerinin arasına girer
		check("%d. parçanın eni %.3f m" % [i + 1, box.size.x], box.size.x > KEY_PITCH + 0.03 and box.size.x < KEY_PITCH + 0.05)
