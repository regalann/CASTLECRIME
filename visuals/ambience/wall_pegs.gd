class_name WallPegs
extends Node3D
## Boş duvarlara odasına uygun gündelik şeyler: mutfakta kepçe ve tava, kilerde soğan ve sucuk, girişte atkı ve
## şapka, nöbetçi odasında pano, cephanelikte ve uzun geçitlerde okçu hedefi, salonda av hatırası, çocuk odasında bayrak ipi. Çarpışmaları yoktur, toplanmazlar.
## Yerlerini plandan bulur; flamanın, afişin, mobilyanın ve eşyanın duvarına asılmaz.

enum Kind { LADLES, HERBS, HATS, SHEETS, TOOLS, TROPHY, BUNTING, MIRROR, WIGS, MAPS, CHEESES, WHISKS, BUSBIES, CRYSTALS, CUPS, ARCHERY }

## Odanın kaplamasına göre sırayla asılanlar.
const BY_COAT: Dictionary[RoomWalls.Coat, Array] = {
	RoomWalls.Coat.PANEL: [Kind.TROPHY, Kind.HATS],
	RoomWalls.Coat.PAPER: [Kind.HATS],
	RoomWalls.Coat.TILES: [Kind.LADLES, Kind.HERBS],
	RoomWalls.Coat.BAND: [Kind.SHEETS, Kind.TOOLS, Kind.HATS],
	RoomWalls.Coat.DAMP: [Kind.TOOLS, Kind.HERBS],
	RoomWalls.Coat.BARE: [Kind.TOOLS],
	RoomWalls.Coat.RICH: [],
}
## Adında bu sözcük geçen oda.
const BY_NAME: Dictionary[String, Array] = {
	"pantry": [Kind.HERBS, Kind.TOOLS], "library": [Kind.SHEETS, Kind.TROPHY], "study": [Kind.SHEETS, Kind.TROPHY],
	"nursery": [Kind.BUNTING, Kind.SHEETS], "dollhouse": [Kind.BUNTING], "playroom": [Kind.BUNTING, Kind.SHEETS],
	"laboratory": [Kind.SHEETS, Kind.HERBS], "music": [Kind.BUNTING, Kind.HATS], "workshop": [Kind.TOOLS, Kind.SHEETS],
	"armory": [Kind.ARCHERY, Kind.TOOLS], "barn": [Kind.ARCHERY, Kind.TOOLS], "passage": [Kind.ARCHERY, Kind.HATS, Kind.TOOLS],
	"tunnel": [Kind.ARCHERY, Kind.TOOLS, Kind.HERBS], "understage": [Kind.ARCHERY, Kind.TOOLS, Kind.HERBS], "machine": [Kind.TOOLS, Kind.SHEETS],
}
const WALLS: Array[StringName] = [&"wall", &"wall_arched"]
const EVERY := 40.0           # m², odada bir tane daha
const MOST := 3
const SMOOTH := 0.265         # m, duvarın yüzünün ortasından uzaklığı
const ROUGH := 0.335          # m, taşları çıkıntılı duvarda
const NICHE := 0.135          # m, kemerli nişin taşlarında
const NEAR := 2.0             # m, aynı duvardaki flama ve afişten
const SIZE := 1.25            # duvar 4 m enindedir, küçük kalan süs kaybolur

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spots := places(layout, theme)
	var paint: ShaderMaterial
	for kind: Kind in spots:
		var mesh := WallPegsMesh.build(kind, theme)
		if paint == null:
			paint = WallPegsMesh.paint(theme, mesh)
		for spot: Transform3D in spots[kind]:
			# Her biri ayrı durur: bakılmayan odadaki çizilmez.
			var one := MeshInstance3D.new()
			one.mesh = mesh
			one.material_override = paint
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			one.transform = spot * Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.UP * WallPegsMesh.RAIL_Y * (1.0 - SIZE))
			add_child(one)
			if kind == Kind.MIRROR:
				add_child(MirrorGlass.sheet(one.transform * WallPegsMesh.leaning().translated_local(WallPegsMesh.GLASS_AT), WallPegsMesh.GLASS * SIZE))

static func kinds_of(room: LevelLayout.Room) -> Array:
	if room.open_sky or room.dead_end or room.id in Treasury.ROOMS:
		return []
	var own := RoomSets.pegs_of(room)
	for word: String in String(room.id).split("_"):
		if BY_NAME.has(word):
			return own + BY_NAME[word]
	return own + BY_COAT[RoomWalls.coat_of(room)]

static func places(layout: LevelLayout, theme: CastleTheme) -> Dictionary[Kind, Array]:
	var out: Dictionary[Kind, Array] = {}
	var hung: Dictionary[StringName, int] = {}
	var taken := WallHangings.kept_clear(layout)
	for at in Murals.places(layout, theme):
		taken.append(at * Murals.ON_WALL)
	var busy := _near(layout, theme)
	for face in _walls(layout):
		var kinds := kinds_of(face.front)
		var count: int = hung.get(face.front.id, 0)
		if count >= mini(1 + floori(face.front.rect.get_area() / EVERY), MOST):
			continue
		var kind: Kind = kinds[count % kinds.size()]
		if not _fits(face, kind, taken, busy):
			continue
		var spot := _spot(face)
		hung[face.front.id] = count + 1
		busy.append(spot.origin)
		if not out.has(kind):
			out[kind] = []
		out[kind].append(spot)
	return out

## Duvar resimlerinin boş bırakacağı yerler: her odanın ilk askısı. Salonda tek boş duvar varsa resmindir.
static func kept(layout: LevelLayout, theme: CastleTheme) -> Array[AABB]:
	var taken := WallHangings.kept_clear(layout)
	var busy := _near(layout, theme)
	var free: Dictionary[LevelLayout.Room, Array] = {}
	for face in _walls(layout):
		var kind: Kind = kinds_of(face.front)[0]
		if _fits(face, kind, taken, busy):
			if not free.has(face.front):
				free[face.front] = []
			free[face.front].append(_spot(face) * reach(kind))
	var out: Array[AABB] = []
	for room in free:
		if free[room].size() > 1 or room.rect.get_area() < Murals.HALL:
			out.append(free[room][0])
	return out

## Askısı olan odaların alt kattaki uygun duvarları.
static func _walls(layout: LevelLayout) -> Array[CastleWalls.Face]:
	return CastleWalls.faces(layout).filter(func(face: CastleWalls.Face) -> bool:
		return face.model in WALLS and not CastleWalls.is_outdoors(face.front) and face.at.origin.y <= face.front.floor_y() + 0.1 and not kinds_of(face.front).is_empty())

## Yanına askı gelmeyen flamalar ve afişler.
static func _near(layout: LevelLayout, theme: CastleTheme) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for flag in WallHangings.banner_spots(layout, LevelKit.bounds(StringName("props/%s" % theme.banner))):
		out.append(flag.origin)
	for row in WantedPosters.places(layout, theme):
		for poster: Transform3D in row:
			out.append(poster.origin * Vector3(1, 0, 1) + Vector3.UP * floorf(poster.origin.y / LevelLayout.STOREY) * LevelLayout.STOREY)
	return out

static func _spot(face: CastleWalls.Face) -> Transform3D:
	return face.at.translated_local(Vector3(0, 0, surface(face)))

static func _fits(face: CastleWalls.Face, kind: Kind, taken: Array[AABB], busy: Array[Vector3]) -> bool:
	var spot := _spot(face)
	if busy.any(func(other: Vector3) -> bool: return other.distance_to(spot.origin) < NEAR):
		return false
	return not taken.any((spot * reach(kind)).intersects)

## Duvarın yüzünün, ortasından uzaklığı (m).
static func surface(face: CastleWalls.Face) -> float:
	var smooth := RoomWalls.coat_of(face.front) == RoomWalls.Coat.PAPER
	if face.model == &"wall_arched":
		return NICHE - (ROUGH - SMOOTH if smooth else 0.0)
	return SMOOTH if smooth else ROUGH

## Önünde boş kalması gereken yer.
static func reach(kind: Kind) -> AABB:
	var half := 1.75 if kind == Kind.BUNTING else 1.3  # yanındaki tabloyla arasında duvar görünsün
	return AABB(Vector3(-half, 1.1, 0.0), Vector3(half * 2.0, 1.9, 0.40))
