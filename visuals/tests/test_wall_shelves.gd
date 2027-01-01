extends TestCase
## Her şatonun kendi duvar rafı: görünüşü şatoya göredir, ganimetin durduğu yüz bütün raflarda aynı düzlüktedir.

const FRONT := 0.018     # m, ön kenarın süsü çarpışmadan en çok bu kadar taşar
const SIDE := 0.007      # m
const FLAT := 0.0015     # m, tahtanın damarı ancak bu kadar yükselir
const EDGE := 0.03       # m, tahtanın pahlı kenarı

func _pieces(root: Node, model: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return PieceLooks.name_of(n) == model))
	return out

func _parts(piece: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	out.assign(piece.find_children("*", "MeshInstance3D", true, false))
	return out

## Her modelden birer tane, şatonun rafıyla değişmiş.
func _shelved(theme: CastleTheme) -> Node3D:
	var room := Node3D.new()
	add_child(room)
	for model in PieceLooks.SHELVES:
		room.add_child(LevelKit.create(model))
	PieceLooks.shelve(room, theme)
	return room

func test_every_castle_hangs_its_own_shelves() -> void:
	var seen: Array[Mesh] = []
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		PieceLooks.shelve(castle, theme)
		for model in PieceLooks.SHELVES:
			var own := LowPoly.model(StringName("furniture/shelf_%s%s" % [theme.door, PieceLooks.SHELVES[model]]))
			if model != PieceLooks.TIERS:
				check("%d. şatonun rafı başkasınınki" % day, own not in seen)
				seen.append(own)
			for piece in _pieces(castle, model):
				for part in _parts(piece):
					equal("%d. şatoda başka raf" % day, part.mesh, own)
		check("%d. şatoda raf yok" % day, not _pieces(castle, &"furniture/shelf_small").is_empty())
		castle.free()

func test_the_hideout_keeps_its_plain_shelves() -> void:
	var room := _shelved(CastleThemes.for_day(Castles.HIDEOUT))
	for model in PieceLooks.SHELVES:
		for piece in _pieces(room, model):
			equal("üssün rafı değişti", _parts(piece)[0].mesh, LowPoly.model(model))
	room.free()

## Ganimet planın yüksekliğinde durur: rafın üstü orada, dümdüz ve boş olmalı.
func test_loot_stands_flat_on_every_shelf() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var room := _shelved(theme)
		for model in PieceLooks.SHELVES:
			var piece := _pieces(room, model)[0]
			var plain := LevelKit.bounds(model)
			var tops: Array = LevelKit.SURFACES[model]
			var parts := _parts(piece)
			equal("%s, %s: kat sayısı" % [theme.door, model], parts.size(), tops.size())
			for tier in mini(parts.size(), tops.size()):
				var place := piece.global_transform.affine_inverse() * parts[tier].global_transform
				var box := place * parts[tier].mesh.get_aabb()
				var top: float = tops[tier]
				var what := "%s, %s, %d. kat" % [theme.door, model, tier + 1]
				check("%s: rafın üstüne taşan süs: %.4f" % [what, box.end.y - top], box.end.y < top + FLAT)
				check("%s: duvarın içinde" % what, box.position.z > plain.position.z - 0.001)
				check("%s: planın kutusundan taşıyor: %s" % [what, box], box.end.z < plain.end.z + FRONT and box.position.x > plain.position.x - SIDE and box.end.x < plain.end.x + SIDE)
				check("%s: altı fazla aşağıda: %.3f" % [what, box.position.y], box.position.y > top - 0.364)
				var skin := parts[tier].mesh.generate_triangle_mesh()
				for i in 9:
					for k in 6:   # iki tahtanın arasındaki ince boşluk ortadadır, sıralar ona denk gelmez
						var at := Vector3(lerpf(plain.position.x + EDGE, plain.end.x - EDGE, i / 8.0), top + 0.5, lerpf(plain.position.z + EDGE, plain.end.z - 2.0 * EDGE, k / 5.0))
						var hit := skin.intersect_ray(place.affine_inverse() * at, Vector3.DOWN)
						check("%s: tahtada delik: %s" % [what, at], not hit.is_empty())
						if not hit.is_empty():
							near("%s: üstü düz değil: %s" % [what, at], (place * (hit.position as Vector3)).y, top, FLAT)
		room.free()
