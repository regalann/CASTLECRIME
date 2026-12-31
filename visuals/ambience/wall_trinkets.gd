class_name WallTrinkets
extends Node3D
## Her şatonun yalnız kendinde olan iki duvar süsü: kedi rafı, uçan tahta kazlar, guguklu saat, can simidi, uçurtma...
## Meşalelerin iki yanına ve boş duvarlara, sırayla biri öteki asılır. Hangi ikisi olduğu temada yazar (`CastleTheme.trinkets`).
## Yerlerini plandan bulur; flamanın, askının, afişin, aynanın, mobilyanın ve eşyanın önüne gelmez. Çarpışmaları yoktur.

const ASIDE: Array[float] = [-1.08, 1.08]  # m, duvar parçasının ortasından; meşale çoğu zaman ortadadır
const SIZE := 1.18                         # duvar 4 m enindedir, küçük kalan süs kaybolur
const MIDDLE := 2.08                       # m, süslerin ortasının yüksekliği
## Büyütülmüş süsün sığdığı kutu: başlangıcı duvarın dibi, +Z'si oda.
const REACH := AABB(Vector3(-0.58, 1.35, 0.0), Vector3(1.16, 1.45, 0.40))
const SPARE := 0.10                        # m, yanındakiyle arasında duvar görünsün
const APART := 2.0                         # m, iki süsün ortası arasında
const BY_THE_LAMP := 1.9                   # m, meşaleye bundan yakın olan yer önce dolar: orada görünür
const EVERY := 18.0                        # m², odada bir tane daha
const MOST := 8
const SEEN := 34.0                         # m

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var paint: ShaderMaterial
	var spots := places(layout, theme)
	for kind: StringName in spots:
		var mesh := LowPoly.model(StringName("decor/trinket_%s" % kind))
		if paint == null:
			paint = WallPegsMesh.paint(theme, mesh)
		for spot: Transform3D in spots[kind]:
			# Askılar gibi her biri ayrı durur: bakılmayan odadaki çizilmez.
			var one := MeshInstance3D.new()
			one.mesh = mesh
			one.material_override = paint
			# Meşalenin ışığında duvara gölgesi düşer; ay içeri vurmaz, onun gölgesinden sayılmaz.
			one.layers = MoonShelter.LAYER
			one.visibility_range_end = SEEN
			one.transform = spot * Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.UP * MIDDLE * (1.0 - SIZE))
			add_child(one)

## Süsün adı: duvarın dibindeki yerleri, +Z'leri odaya bakar.
static func places(layout: LevelLayout, theme: CastleTheme) -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	if theme.trinkets.is_empty():
		return out
	var taken := in_use(layout, theme)
	var lamps := layout.points.filter(func(p: LevelLayout.Point) -> bool: return p.kind == LevelMarker.Kind.LIGHT)
	var free: Dictionary[LevelLayout.Room, Array] = {}
	for face in CastleWalls.faces(layout):
		var room := face.front
		if face.model != &"wall" or not _may_hang(room) or face.at.origin.y > room.floor_y() + 0.1:
			continue
		for aside in ASIDE:
			var spot := face.at.translated_local(Vector3(aside, 0, WallPegs.surface(face)))
			var box := spot * REACH.grow(SPARE)
			if not taken.any(box.intersects):
				if not free.has(room):
					free[room] = []
				free[room].append(spot)
	for room in free:
		var near_lamp := func(spot: Transform3D) -> bool:
			return lamps.any(func(p: LevelLayout.Point) -> bool: return p.room == room.id and Vector2(p.pos.x - spot.origin.x, p.pos.z - spot.origin.z).length() < BY_THE_LAMP)
		var ordered: Array = free[room].filter(near_lamp) + free[room].filter(func(spot: Transform3D) -> bool: return not near_lamp.call(spot))
		var hung: Array[Vector3] = []
		for spot: Transform3D in ordered:
			if hung.size() >= mini(1 + floori(room.rect.get_area() / EVERY), MOST):
				break
			if hung.any(func(other: Vector3) -> bool: return other.distance_to(spot.origin) < APART):
				continue
			var kind := theme.trinkets[hung.size() % theme.trinkets.size()]
			hung.append(spot.origin)
			if not out.has(kind):
				out[kind] = []
			out[kind].append(spot)
	return out

static func _may_hang(room: LevelLayout.Room) -> bool:
	return not CastleWalls.is_outdoors(room) and not room.dead_end and RoomWalls.coat_of(room) != RoomWalls.Coat.RICH

## Planın koydukları ve duvara daha önce asılanlar.
static func in_use(layout: LevelLayout, theme: CastleTheme) -> Array[AABB]:
	var out := WallHangings.kept_clear(layout)
	for p in layout.points:
		if p.kind == LevelMarker.Kind.LIGHT:
			out.append(AABB(p.pos, Vector3.ZERO).grow(0.35))
	var banner := LevelKit.bounds(StringName("props/%s" % theme.banner))
	for spot in WallHangings.banner_spots(layout, banner):
		out.append(spot * banner)
	var pegs := WallPegs.places(layout, theme)
	for kind: WallPegs.Kind in pegs:
		for spot: Transform3D in pegs[kind]:
			out.append(spot * WallPegs.reach(kind))
	for row in WantedPosters.places(layout, theme):
		for poster: Transform3D in row:
			out.append(poster * AABB(Vector3(-WantedPosters.SIZE.x / 2.0, -WantedPosters.SIZE.y / 2.0, -0.1), Vector3(WantedPosters.SIZE.x, WantedPosters.SIZE.y, 0.4)))
	return out
