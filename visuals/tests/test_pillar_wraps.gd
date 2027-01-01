extends TestCase
## Salon sütunlarının süsü: teması süslü şatonun her sütununda bir tane, sütunun yakınında ve kimsenin yolunda değil.

const REACH := 1.05      # m, sütunun ortasından; oyuncu kaideye dayanınca bu kadar uzakta kalır

func _layout(day: int) -> LevelLayout:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle.layout

func test_every_pillar_wears_what_its_castle_wears() -> void:
	var worn: Dictionary[StringName, int] = {}
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var wraps := PillarWraps.places(layout, theme)
		var spots: Array[Vector3] = []
		for kind: StringName in wraps:
			check("%d. şatonun süsü değil: %s" % [day, kind], kind in [theme.pillar, theme.pillar_above])
			worn[kind] = worn.get(kind, 0) + wraps[kind].size()
			for spot: Transform3D in wraps[kind]:
				check("%d. şatoda bir sütuna iki süs: %s" % [day, spot.origin], spot.origin not in spots)
				spots.append(spot.origin)
		for p in layout.pieces:
			if p.model == PillarWraps.PLAIN:
				var candy := theme.pillar == PillarWraps.UNDER_THE_BANNER
				equal("%d. şatoda %s odasındaki düz sütun" % [day, p.room], p.pos in spots, theme.pillar != &"" and not candy)
			elif p.model == PillarWraps.DECORATED:
				equal("%d. şatoda %s odasındaki sancaklı sütun" % [day, p.room], p.pos in spots, theme.pillar == PillarWraps.UNDER_THE_BANNER)
			else:
				check("%d. şatoda süs %s üstünde" % [day, p.model], p.pos not in spots)
	equal("çizilen sütun süsü", worn.size(), 7)

## Süs sütunun boyundadır; yanından geçen değmez, yanında duran eşyayla iç içe girmez, başka odaya uzanmaz.
func test_wraps_keep_to_their_pillar() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var wraps := PillarWraps.places(layout, CastleThemes.for_day(day))
		for kind: StringName in wraps:
			var box := LowPoly.model(StringName("decor/pillar_%s" % kind)).get_aabb()
			check("%s sütundan uzun: %s" % [kind, box], box.position.y > 0.0 and box.end.y < LevelLayout.STOREY - LevelLayout.FLOOR_TOP)
			for side: float in [-box.position.x, box.end.x, -box.position.z, box.end.z]:
				check("%s yola taşıyor: %.2f" % [kind, side], side < REACH)
			for spot: Transform3D in wraps[kind]:
				var own := spot * box
				for p in layout.pieces:
					if p.pos.distance_to(spot.origin) > 0.2 and p.box().intersects(own):
						check("%d. şatoda %s, %s ile iç içe: %s" % [day, kind, p.model, spot.origin], false)
				check("%d. şatoda %s duvara giriyor: %s" % [day, kind, spot.origin], layout.room_by_id(layout.room_at(spot.origin + Vector3.UP)).rect.grow(-0.3).encloses(Rect2(own.position.x, own.position.z, own.size.x, own.size.z)))
