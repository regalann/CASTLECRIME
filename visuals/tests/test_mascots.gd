extends TestCase
## Koltukta, kitaplıkta ve tezgâhta duran hayvanlar: her şatoda kendininki, hiçbir eşyanın ve tavanın içinde değil.

const MOST_MISSED := 0.35        # yeri dar olduğu için süssüz kalabilenlerin payı
const KEPT: Dictionary[String, AABB] = {   # hayvanın giremeyeceği yer, m: oturanın ve tezgâha konan eşyanın yeri
	"seat": AABB(Vector3(-0.45, 0.42, -0.30), Vector3(0.90, 1.20, 0.90)),
	"splash": AABB(Vector3(-0.95, 0.945, -0.210), Vector3(1.90, 0.60, 0.56)),
}

func test_every_castle_wears_its_own_animal() -> void:
	var seen: Array[Mesh] = []
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		var spots := Mascots.places(castle.layout, theme)
		var homes := castle.layout.pieces.filter(func(p: LevelLayout.Piece) -> bool: return p.model in Mascots.KINDS).size()
		var worn := 0
		var full: Array[AABB] = []
		for p in castle.layout.pieces:
			full.append(p.transform() * LevelKit.bounds(p.model))
		for kind in spots:
			var mesh := Mascots.part(theme, kind)
			check("%d. şatonun %s süsü başkasınınki" % [day, kind], mesh not in seen)
			seen.append(mesh)
			for spot: Transform3D in spots[kind]:
				worn += 1
				var at := spot * mesh.get_aabb().get_center()
				check("%d. şato: %s süsü bir eşyanın içinde: %s" % [day, kind, at], not full.any(func(box: AABB) -> bool: return box.has_point(at) and not box.has_point(spot.origin + Vector3.UP * 0.1)))
		check("%d. şatoda %d mobilyanın yalnız %d tanesi süslü" % [day, homes, worn], worn >= homes * (1.0 - MOST_MISSED))
		var view := Mascots.new()
		add_child(view)
		view.setup(castle.layout, theme)
		equal("%d. şatoda takılan" % day, view.get_child_count(), worn)
		view.free()
		castle.free()

func test_the_hideout_has_none() -> void:
	var view := Mascots.new()
	add_child(view)
	view.setup(LevelLayout.new(), CastleThemes.for_day(Castles.HIDEOUT))
	equal("üsteki süs", view.get_child_count(), 0)
	view.free()

func test_animals_leave_room_for_players_and_things() -> void:
	for day in range(1, Castles.count() + 1):
		for kind in KEPT:
			var inside := 0
			for v in Mascots.part(CastleThemes.for_day(day), kind).get_faces():
				inside += int(KEPT[kind].has_point(v))
			equal("%d. şato: %s, boş kalacak yerdeki köşe" % [day, kind], inside, 0)
