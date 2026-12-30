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
const SEED := 11
const TINTED: Array[CastleTheme.Litter] = [CastleTheme.Litter.BLOCK, CastleTheme.Litter.SPLAT]

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var den := MouseHouse.place(layout, theme.id).origin
	var spots := places(layout, random).filter(func(spot: Transform3D) -> bool: return spot.origin.distance_to(den) > MouseHouse.YARD)
	var by_kind: Dictionary[CastleTheme.Litter, Array] = {}
	for spot: Transform3D in spots:
		var kind := RoomSets.litter_of(layout.room_by_id(layout.room_at(spot.origin + Vector3.UP * 0.3)), theme)
		if not by_kind.has(kind):
			by_kind[kind] = []
		by_kind[kind].append(spot)
	for kind: CastleTheme.Litter in by_kind:
		var at: Array[Transform3D] = []
		at.assign(by_kind[kind])
		var tints: Array[Color] = []
		for spot in at:
			tints.append(theme.petals[random.randi() % theme.petals.size()] if kind in TINTED else Color.WHITE.darkened(random.randf_range(0.0, 0.22)))
		add_child(LowPoly.many(LitterMesh.build(kind), at, LowPoly.paint(), [], false, tints))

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
			var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.85, 1.25))
			out.append(Transform3D(turn, at))
	return out
