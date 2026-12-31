class_name RoomHeaps
extends Node3D
## Duvar dibine yığılanlar: kömürlükte kömür, ambarda tahıl, ahırda saman, atölyede talaş, kum saati odasında kum.
## Çarpışmaları yoktur; alçak ve gevşektirler, basanın ayağı içine batar. Yerlerini plandan bulurlar.

const EVERY := 9.0                       # m², bir yığın
const MOST := 5
const FROM_WALL := 0.62                  # m, yığının ortası duvarın ortasından; arka yarısı duvarın dibindedir
const ALONG := 1.2                       # m, duvar parçasının ortasından iki yana
const SIZE := Vector2(0.85, 1.4)
const SMALLEST := 0.55                   # yer bulunamadıkça bu boya kadar küçülür
const FROM_DOOR := 1.55                  # m
const APART := 1.6                       # m
const SEED := 23
const TRIES := 160

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spots := places(layout, theme)
	for kind: RoomSets.Heap in spots:
		var mesh := RoomHeapMesh.build(kind)
		for at: Array[Transform3D] in LowPoly.by_room(layout, spots[kind]):
			add_child(LowPoly.many(mesh, at, mesh.surface_get_material(0)))

static func places(layout: LevelLayout, theme: CastleTheme) -> Dictionary[RoomSets.Heap, Array]:
	var out: Dictionary[RoomSets.Heap, Array] = {}
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var den := MouseHouse.place(layout, theme.id).origin
	var rugs := FloorRugs.places(layout)
	var walls := CastleWalls.faces(layout)
	for room in layout.rooms:
		var kind := RoomSets.heap_of(room, theme)
		if kind == RoomSets.Heap.NONE:
			continue
		# Halının serildiği masa altına yığın dökülmez.
		var taken := FloorRugs.taken(layout, room)
		for p in layout.pieces:
			if p.room == room.id and p.pos.y < room.floor_y() + 0.5:
				var box := p.box()
				taken.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
		var own := walls.filter(func(f: CastleWalls.Face) -> bool: return f.front == room and f.key.x == room.level)
		var found: Array[Transform3D] = []
		for i in TRIES:
			if own.is_empty() or found.size() >= clampi(floori(room.rect.get_area() / EVERY), 2, MOST):
				break
			var face: CastleWalls.Face = own[random.randi() % own.size()]
			var size := lerpf(random.randf_range(SIZE.x, SIZE.y), SMALLEST, float(i) / TRIES)
			var at := face.at * Vector3(random.randf_range(-ALONG, ALONG), LevelLayout.FLOOR_TOP, FROM_WALL)
			var spot := Transform3D(face.at.basis * Basis(Vector3.UP, random.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(size, random.randf_range(0.8, 1.15), 1.0)), at)
			var covers := spot * RoomHeapMesh.BOX
			var flat := Rect2(covers.position.x, covers.position.z, covers.size.x, covers.size.z)
			if not FloorRugs.is_floor(layout, room, Rect2(at.x, at.z, 0.0, 0.0).grow(0.3)) or taken.any(flat.intersects) or at.distance_to(den) < MouseHouse.YARD + 0.8:
				continue
			if layout.openings.any(func(o: LevelLayout.Opening) -> bool: return o.pos.distance_to(at) < FROM_DOOR):
				continue
			if found.any(func(other: Transform3D) -> bool: return other.origin.distance_to(at) < APART):
				continue
			if rugs.any(func(rug: Transform3D) -> bool: return (rug * AABB(Vector3(-0.5, -1, -0.5), Vector3(1, 2, 1))).intersects(covers)):
				continue
			found.append(spot)
		if not out.has(kind):
			out[kind] = []
		out[kind].append_array(found)
	return out
