extends TestCase
## Avlulardaki çiçek tarhı: her şatoda kendi hayvanı yazılı, yolun, kamyonetin ve eşyanın uzağında.

const COLORS := 3          # bir resimde en az bu kadar başka renk
const DRAWN := 0.16        # resmin, tarhın çiçeklerinden en az aldığı pay
const MOST := 2000         # çiçek

func test_every_castle_has_a_bed_on_free_ground() -> void:
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		var layout := castle.layout
		var beds := FlowerBeds.places(layout)
		check("%d. şatoda tarh yok" % day, not beds.is_empty())
		for spot in beds:
			var reach := FlowerBeds.RADIUS * spot.basis.x.length()
			var at := Vector2(spot.origin.x, spot.origin.z)
			var yard := layout.room_by_id(layout.room_at(spot.origin + Vector3.UP * 0.3))
			var what := "%d. şato, %s" % [day, yard.id]
			check(what + ": açık hava değil", yard.open_sky)
			check(what + ": duvara giriyor", yard.rect.grow(-0.3).encloses(Rect2(at, Vector2.ZERO).grow(reach)))
			for road in YardMeadow.paths(layout, yard) if yard.floor_model == LevelLayout.GRASS else []:
				check(what + ": patikanın üstünde", Array(road).all(func(p: Vector3) -> bool: return at.distance_to(Vector2(p.x, p.z)) > reach + p.y / 2.0))
			for p in layout.pieces:
				if p.room == yard.id:
					var box := p.box()
					var near_by := at.clamp(Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.end.z))
					check("%s: %s ile iç içe" % [what, p.model], at.distance_to(near_by) > reach)
			var loading := Rect2(layout.extraction.position.x, layout.extraction.position.z, layout.extraction.size.x, layout.extraction.size.z)
			check(what + ": kamyonetin önünde", at.distance_to(at.clamp(loading.position, loading.end)) > reach)
			if yard.floor_model == LevelLayout.GRASS:
				check(what + ": içinde çim bitiyor", TrailMap.of(layout).depth(at) > 0.0)
		castle.free()

func test_every_castle_writes_its_own_picture() -> void:
	var seen: Array[PackedColorArray] = []
	for day in range(1, Castles.count() + 1):
		var door := CastleThemes.for_day(day).door
		check("%s için resim yok" % door, FlowerFigures.has(door) and FlowerFigures.RIMS.has(door))
		var flowers: Array[Transform3D] = []
		var colors: Array[Color] = []
		FlowerBeds.plant(door, flowers, colors)
		equal("%s: rengi eksik çiçek" % door, colors.size(), flowers.size())
		check("%s: %d çiçek çok" % [door, flowers.size()], flowers.size() < MOST)
		var figure := FlowerFigures.new(door)
		var ground := FlowerFigures.GROUNDS[door]
		var own := PackedColorArray()
		var used: Dictionary[Color, int] = {}
		for spot in flowers:
			if Vector2(spot.origin.x, spot.origin.z).length() < FlowerBeds.PLANTED:
				var color := figure.color_at(Vector2(spot.origin.x, -spot.origin.z), ground)
				own.append(color)
				if color != ground:
					used[color] = used.get(color, 0) + 1
			check("%s: çiçek taşların dışında" % door, Vector2(spot.origin.x, spot.origin.z).length() < FlowerBeds.RADIUS - 0.2)
		var drawn := 0
		for color in used:
			drawn += used[color]
		check("%s: resim %d çiçek, küçük" % [door, drawn], drawn > own.size() * DRAWN)
		check("%s: %d renk" % [door, used.size()], used.size() >= (2 if door == &"frost" else COLORS))
		check("%s: resmi başkasınınki" % door, own not in seen)
		seen.append(own)

func test_the_hideout_has_no_bed() -> void:
	var view := FlowerBeds.new()
	add_child(view)
	view.setup(LevelLayout.new(), CastleThemes.for_day(Castles.HIDEOUT))
	equal("üsteki tarh", view.get_child_count(), 0)
	view.free()
