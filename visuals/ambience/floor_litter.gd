class_name FloorLitter
extends MultiMeshInstance3D
## Duvar diplerine dökülmüş küçük şeyler: balık kılçığı, tüy, yırtık sayfa, denizyıldızı, kemik... Ne olduğu temadadır.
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
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = LitterMesh.build(theme.litter)
	multimesh.instance_count = spots.size()
	for i in spots.size():
		multimesh.set_instance_transform(i, spots[i])
		var tint: Color = theme.petals[random.randi() % theme.petals.size()] if theme.litter in TINTED else Color.WHITE.darkened(random.randf_range(0.0, 0.22))
		multimesh.set_instance_color(i, tint)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.9
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func places(layout: LevelLayout, random: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var rugs := FloorRugs.places(layout)
	var walls: Dictionary[LevelLayout.Room, Array] = {}
	for face in CastleWalls.faces(layout):
		if face.front and not face.front.open_sky and face.key.x == face.front.level:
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
