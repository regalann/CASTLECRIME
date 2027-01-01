class_name Murals
extends RefCounted
## Büyük odaların sıvasına boyanmış masal resimleri: her şatonun kendi iki resmi vardır (`visuals/materials/murals`, çizen
## `assets/_build/murals.py`). Resmi duvarın gölgelendiricisi boyar (`room_wall.gdshaderinc`); parça eklemez, sıvayla birlikte
## dökülür. Burası yerlerini plandan seçer: önünde eşya, mobilya, flama, askı, afiş ya da ayna olmayan duvarlar.

const ON_WALL := AABB(Vector3(-1.80, 1.70, 0.0), Vector3(3.60, 1.40, 0.60))  # m; duvarın dibinin ortasından, +Z'si oda
const SCENES := 2
const HALL := 90.0         # m², bundan büyük oda salondur: tek boş duvarı askının değil resmindir
const EVERY := 45.0        # m², odada bir resim daha
const MOST := 3            # odada
const APART := 7.0         # m, aynı odada iki resmin arası: aynı bakışta yan yana durmasınlar
const CLEAR := 5.0         # m, resme bakacak kadar açık yer
const FOLDER := "res://visuals/materials/murals/%s.png"

static func sheet(theme: CastleTheme) -> Texture2D:
	return load(FOLDER % theme.door) if theme.door else null

## Resimli yüzler: duvar parçasının dibinin ortası (+Z'si oda) ve kaçıncı resim olduğu, 1'den başlar.
static func places(layout: LevelLayout, theme: CastleTheme) -> Dictionary[Transform3D, int]:
	var out: Dictionary[Transform3D, int] = {}
	if theme.door.is_empty():
		return out
	var taken := before(layout, theme)
	taken.append_array(WallPegs.kept(layout, theme))
	var free: Dictionary[LevelLayout.Room, Array] = {}
	for face in CastleWalls.faces(layout):
		if face.model != &"wall" or not suits(face.front) or taken.any((face.at * ON_WALL).intersects):
			continue
		var view := CastleWalls.clear_path(layout, face.at * Vector3(0.0, 1.6, 0.5), face.at.basis.z, 16.0)
		if view >= CLEAR:
			if not free.has(face.front):
				free[face.front] = []
			free[face.front].append([view - face.at.origin.y * 10.0, face.at])
	for room in free:
		# Önce alt kat, orada da en uzaktan görülen duvar.
		free[room].sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var hung: Array[Vector3] = []
		for pair: Array in free[room]:
			var at: Transform3D = pair[1]
			if hung.size() >= mini(1 + floori(room.rect.get_area() / EVERY), MOST):
				break
			if not hung.any(func(other: Vector3) -> bool: return other.distance_to(at.origin) < APART):
				hung.append(at.origin)
				out[at] = 1 + out.size() % SCENES
	return out

## Desenli kâğıdın ve yaldızlı kumaşın üstüne resim yapılmaz.
static func suits(room: LevelLayout.Room) -> bool:
	return not CastleWalls.is_outdoors(room) and not room.dead_end and RoomWalls.coat_of(room) not in [RoomWalls.Coat.PAPER, RoomWalls.Coat.RICH]

## Duvarın bir yüzünün adı: dibinin ortası ve baktığı yön. Plandaki yer de sahnedeki parça da aynı adı bulur.
static func name_of(at: Transform3D) -> Vector4i:
	var way := at.basis.z.round()
	return Vector4i(roundi(at.origin.x * 4.0), roundi(at.origin.y * 4.0), roundi(at.origin.z * 4.0), int(way.x + 3.0 * way.z))

## Planın koydukları ve duvara resimlerden önce asılanlar: meşaleler, flamalar, afişler.
static func before(layout: LevelLayout, theme: CastleTheme) -> Array[AABB]:
	var out := WallHangings.kept_clear(layout)
	for p in layout.points:
		if p.kind == LevelMarker.Kind.LIGHT:
			out.append(AABB(p.pos, Vector3.ZERO).grow(0.35))
	var banner := LevelKit.bounds(StringName("props/%s" % theme.banner))
	for spot in WallHangings.banner_spots(layout, banner):
		out.append(spot * banner)
	for row in WantedPosters.places(layout, theme):
		for poster: Transform3D in row:
			out.append(poster * AABB(Vector3(-WantedPosters.SIZE.x / 2.0, -WantedPosters.SIZE.y / 2.0, -0.1), Vector3(WantedPosters.SIZE.x, WantedPosters.SIZE.y, 0.4)))
	return out
