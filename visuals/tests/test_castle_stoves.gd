extends TestCase
## Her şatonun kendi mutfak ocağı ile şöminesi: görünüşü şatoya göredir; yeri, üstü, alevi ve çarpışması planınkidir.

const KINDS: Dictionary[StringName, String] = { PieceLooks.STOVE: "stove", PieceLooks.HEARTH: "hearth" }
const HEARTHS := 7       # şöminesi olan şato
const ROOM: Dictionary[StringName, AABB] = {   # üstünde boş kalan yer, m
	PieceLooks.STOVE: AABB(Vector3(-0.44, 0.965, 0.03), Vector3(0.88, 0.60, 0.24)),
	PieceLooks.HEARTH: AABB(Vector3(-0.90, 1.677, 0.305), Vector3(1.80, 0.28, 0.03)),
}
const OUT := 0.02        # m, diz hizasından yukarıda ne kadar taşabilir
const FEET := 0.16       # m, yerdeki patiler ne kadar
const LOW := 0.45        # m

func _pieces(root: Node, model: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return PieceLooks.name_of(n) == model))
	return out

func _body(piece: Node3D) -> MeshInstance3D:
	return piece.find_children("*", "MeshInstance3D", true, false)[0]

func test_every_castle_cooks_on_its_own_stove() -> void:
	var seen: Array[Mesh] = []
	var hearths := 0
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		PieceLooks.warm(castle, theme)
		check("%d. şatoda ocak yok" % day, not _pieces(castle, PieceLooks.STOVE).is_empty())
		hearths += int(not _pieces(castle, PieceLooks.HEARTH).is_empty())
		for model in KINDS:
			var found := _pieces(castle, model)
			if found.is_empty():
				continue
			var own := LowPoly.model(StringName("furniture/%s_%s" % [KINDS[model], theme.door]))
			check("%d. şatonun %s başkasınınki" % [day, model], own not in seen)
			seen.append(own)
			for piece in found:
				equal("%d. şatoda başka %s" % [day, model], _body(piece).mesh, own)
				check("%s çarpışmasını kaybetti" % model, not piece.find_children("*", "CollisionShape3D", true, false).is_empty())
				if model == PieceLooks.HEARTH:
					check("%d. şatonun şöminesinde alev yok" % day, piece.find_child("fire", true, false) is MeshInstance3D)
		castle.free()
	equal("şöminesi olan şato", hearths, HEARTHS)

func test_the_hideout_keeps_its_own_hearth() -> void:
	var room := Node3D.new()
	add_child(room)
	for model in KINDS:
		room.add_child(LevelKit.create(model))
	PieceLooks.warm(room, CastleThemes.for_day(Castles.HIDEOUT))
	for model in KINDS:
		equal("üssün %s değişti" % model, _body(_pieces(room, model)[0]).mesh, LowPoly.model(model))
	room.free()

## Oyuncu çarpışmaya dayanınca süsün içine girmesin; üstüne konan eşyaya da yer kalsın.
func test_ornaments_stay_near_the_plain_shape() -> void:
	for day in range(1, Castles.count() + 1):
		var door := CastleThemes.for_day(day).door
		for model in KINDS:
			var path := PieceLooks.MODELS + "furniture/%s_%s.glb" % [KINDS[model], door]
			if not ResourceLoader.exists(path):
				continue
			var plain := LevelKit.bounds(model)
			var faces := LowPoly.model(StringName("furniture/%s_%s" % [KINDS[model], door])).get_faces()
			var room := ROOM[model]
			var front := plain.end.z if model == PieceLooks.STOVE else plain.end.z + 0.06
			var what := "%s_%s" % [KINDS[model], door]
			var inside := 0
			var ahead := 0.0
			var aside := 0.0
			var feet := 0.0
			var behind := INF
			for v in faces:
				inside += int(room.has_point(v))
				behind = minf(behind, v.z)
				aside = maxf(aside, absf(v.x))
				if v.y > LOW:
					ahead = maxf(ahead, v.z)
				else:
					feet = maxf(feet, v.z)
			equal("%s: üstünde duran bir şey var" % what, inside, 0)
			check("%s: öne %.3f m taşıyor" % [what, ahead - front], ahead < front + OUT + 0.02)
			check("%s: patisi %.3f m öne taşıyor" % [what, feet - front], feet < front + FEET)
			check("%s: yana %.3f m taşıyor" % [what, aside - plain.end.x], aside < plain.end.x + 0.04)
			check("%s: duvarın içinde: %.3f" % [what, behind], behind > plain.position.z - 0.01)
			near("%s: boyu" % what, LowPoly.model(StringName("furniture/%s_%s" % [KINDS[model], door])).get_aabb().end.y, plain.end.y, 0.01)
