class_name SteppingStones
extends Node3D
## Çimdeki patikalara gömülü basamak taşları: kedi patisi, kütük dilimi, kadran, tabut, yıldız, fıçı kapağı, yapboz parçası,
## simya işareti, çatlağından köz sızan bazalt... Hangileri olduğu temada yazar (`CastleTheme.steps`); modellerini
## assets/_build/steps.py çizer. Patikada bir sağa bir sola, adım adım dizilir, kapıya doğru yürüyen resmi düz görür.
## Çarpışmaları yoktur; üstleri oyuncunun bastığı yerle aynı hizadadır, kimse içlerine batmaz.

const STRIDE := 0.66           # m, iki taşın arası
const ASIDE := 0.19            # m, patikanın ortasından
const SIZE := 1.0
const SMALL := 0.66            # alçak geçide giden dar patikada
const REACH := 0.27            # m, tam boy taşın yarısı
const FROM_DOOR := 0.42        # m, ilk taş
const APART := 0.53            # m, kesişen patikaların taşları arasında, tam boyda
const FROM_LOADING := 0.34     # m, yükleme alanının çizgisinden
const SHIFT := 5               # taşta bir
const LEAN := 0.016            # en çok eğimleri: kenarı 4 mm oynar

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	if theme.steps.is_empty():
		return
	var spots := places(layout)
	var paint: ShaderMaterial
	for k in theme.steps.size():
		var own: Array[Transform3D] = []
		for i in spots.size():
			# Arada bir sıra kayar: aynı taşlar hep yolun bir yanına düşmesin.
			if (i + i / SHIFT) % theme.steps.size() == k:
				own.append(spots[i])
		var mesh := LowPoly.model(StringName("decor/%s" % theme.steps[k]))
		if paint == null:
			paint = Railings.paint(theme, mesh)
		for patch in LowPoly.many_by_room(layout, mesh, own, paint):
			add_child(patch)

## Taşların yerleri, patika patika. -Z'leri kapıya bakar.
static func places(layout: LevelLayout) -> Array[Transform3D]:
	var random := RandomNumberGenerator.new()
	random.seed = layout.rooms.size() * 37 + 5
	var out: Array[Transform3D] = []
	var loading := Rect2(layout.extraction.position.x, layout.extraction.position.z, layout.extraction.size.x, layout.extraction.size.z).grow(FROM_LOADING)
	for yard in YardMeadow.yards(layout):
		if yard.floor_model != LevelLayout.GRASS:
			continue
		for road in YardMeadow.paths(layout, yard):
			var narrow := road[0].y < YardMeadow.PATH * 0.9
			var side := 1.0
			var next := FROM_DOOR
			var gone := 0.0
			for i in road.size() - 1:
				var from := Vector2(road[i].x, road[i].z)
				var way := Vector2(road[i + 1].x, road[i + 1].z) - from
				while next <= gone + way.length():
					var size := (SMALL if narrow else SIZE) * random.randf_range(0.92, 1.06)
					var spot := from + way.normalized() * (next - gone) + way.orthogonal().normalized() * side * (0.0 if narrow else ASIDE + random.randf_range(-0.03, 0.03))
					var turn := Basis(Vector3.UP, atan2(way.x, way.y) + random.randf_range(-0.24, 0.24))
					var lean := Basis(Vector3(random.randf_range(-1.0, 1.0), 0.0, random.randf_range(-1.0, 1.0)).normalized(), random.randf() * LEAN)
					next += STRIDE * (0.82 if narrow else 1.0)
					side = -side
					if loading.has_point(spot) or not YardMeadow.is_free(layout, yard, spot, [], REACH * size):
						continue
					if out.any(func(o: Transform3D) -> bool: return Vector2(o.origin.x, o.origin.z).distance_to(spot) < APART * (o.basis.x.length() + size) / 2.0):
						continue
					out.append(Transform3D(lean * turn * Basis.from_scale(Vector3(size, 1.0, size)), Vector3(spot.x, yard.floor_y() + YardMeadow.GROUND, spot.y)))
				gone += way.length()
	return out
