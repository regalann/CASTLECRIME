class_name FloorLitter
extends Node3D
## Duvar diplerine dökülmüş küçük şeyler: balık kılçığı, tüy, yırtık sayfa, denizyıldızı, kemik... Ne olduğu temada, kendi
## döküntüsü olan odalarda (saman, kömür, çorap) `RoomSets` içindedir.
## Çarpışmaları yoktur, üstüne basılır; eşya sanılmasın diye küçük ve mattır. Cüce onları dev gibi görür.

const EVERY := 7.0                         # m², bir tane
const MOST := 16                           # odada, en çok
const FROM_WALL := Vector2(0.68, 1.45)     # m, duvarın ortasından
const ALONG := 1.35                        # m, duvar parçasının ortasından iki yana
const FROM_DOOR := 1.3                     # m
const APART := 0.45                        # m, iki döküntünün ortası arasında; üst üste binmesinler
## Toprak döşeme modelinin üstündeki taşlar: karenin ortasından (x, z), yarıçapları.
const STONES: Array[Vector3] = [Vector3(1.07, -1.29, 0.22), Vector3(-1.4, -0.85, 0.24), Vector3(0.44, 0.4, 0.09), Vector3(-1.0, -1.32, 0.17), Vector3(1.29, 1.55, 0.1), Vector3(1.1, 1.23, 0.18)]
const SEED := 11
const TINTED: Array[CastleTheme.Litter] = [CastleTheme.Litter.BLOCK, CastleTheme.Litter.SPLAT]

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var den := MouseHouse.place(layout, theme.id).origin
	var heaps := RoomHeaps.places(layout, theme)
	var works := FloorWorks.places(layout, heaps)
	var spots := places(layout, random).filter(func(spot: Transform3D) -> bool:
		return spot.origin.distance_to(den) > MouseHouse.YARD and not in_heap(heaps, spot.origin) and not FloorWorks.covers(works, spot.origin))
	var meshes: Dictionary[CastleTheme.Litter, Mesh] = {}
	for at: Array[Transform3D] in LowPoly.by_room(layout, spots):
		var kind := RoomSets.litter_of(layout.room_by_id(layout.room_at(at[0].origin + Vector3.UP * 0.3)), theme)
		if not meshes.has(kind):
			meshes[kind] = LitterMesh.build(kind)
		var tints: Array[Color] = []
		for spot in at:
			tints.append(theme.petals[random.randi() % theme.petals.size()] if kind in TINTED else Color.WHITE.darkened(random.randf_range(0.0, 0.22)))
		add_child(LowPoly.many(meshes[kind], at, paint(meshes[kind]), [], false, tints))

## Modelin kendi boyası, her tanenin rengiyle çarpılmış.
static func paint(mesh: Mesh) -> StandardMaterial3D:
	return Particles.keep([&"litter"], func() -> Resource:
		var m: StandardMaterial3D = mesh.surface_get_material(0).duplicate()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		return m)

static func places(layout: LevelLayout, random: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var rugs := FloorRugs.places(layout)
	var walls: Dictionary[LevelLayout.Room, Array] = {}
	for face in CastleWalls.faces(layout):
		if face.front and not face.front.open_sky and face.front.id not in Treasury.ROOMS and face.key.x == face.front.level:
			if not walls.has(face.front):
				walls[face.front] = []
			walls[face.front].append(face)
	for room in walls:
		var taken := FloorRugs.taken(layout, room)
		var own: Array[Vector3] = []
		for i in mini(int(room.rect.get_area() / EVERY), MOST):
			var face: CastleWalls.Face = walls[room][random.randi() % walls[room].size()]
			var at := face.at * Vector3(random.randf_range(-ALONG, ALONG), LevelLayout.FLOOR_TOP, random.randf_range(FROM_WALL.x, FROM_WALL.y))
			var spot := Rect2(at.x, at.z, 0.0, 0.0).grow(0.15)
			if not FloorRugs.is_floor(layout, room, spot) or taken.any(spot.intersects):
				continue
			if layout.openings.any(func(o: LevelLayout.Opening) -> bool: return o.pos.distance_to(at) < FROM_DOOR):
				continue
			if rugs.any(func(rug: Transform3D) -> bool: return AABB(Vector3(-0.55, -1, -0.55), Vector3(1.1, 2, 1.1)).has_point(rug.affine_inverse() * at)):
				continue
			if on_stone(room, at) or own.any(func(other: Vector3) -> bool: return other.distance_to(at) < APART):
				continue
			own.append(at)
			var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.85, 1.25))
			out.append(Transform3D(turn, at))
	return out

## Yığının içinde kalan döküntü görünmez.
static func in_heap(heaps: Dictionary[RoomSets.Heap, Array], at: Vector3) -> bool:
	return heaps.values().any(func(own: Array) -> bool:
		return own.any(func(heap: Transform3D) -> bool: return RoomHeapMesh.BOX.grow(0.12).has_point(heap.affine_inverse() * at)))

static func on_stone(room: LevelLayout.Room, at: Vector3) -> bool:
	if room.floor_model != LevelLayout.DIRT:
		return false
	var here := Vector2(fposmod(at.x, LevelLayout.CELL), fposmod(at.z, LevelLayout.CELL)) - Vector2.ONE * LevelLayout.CELL * 0.5
	return STONES.any(func(stone: Vector3) -> bool: return here.distance_to(Vector2(stone.x, stone.y)) < stone.z + APART * 0.4)
