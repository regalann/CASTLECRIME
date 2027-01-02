class_name RoomWalls
extends RefCounted
## Her odanın kendi duvarı: yatak odasında duvar kâğıdı, salonda ahşap kaplama, mutfakta çini, zindanda yosun.
## Duvar parçasının iki yüzü ayrı odaya bakar; kaplamayı gölgelendirici çizer (`room_wall.gdshaderinc`), burası
## hangi yüze ne geleceğini seçer. Yalnızca plandaki oda adına ve zeminine bakar, koordinat bilmez.

## Sırası gölgelendiricidekiyle aynıdır.
enum Coat { BARE, PANEL, PAPER, TILES, BAND, DAMP, RICH }

const WALL := CastlePaint.FOLDER + "wall"
const BRICK := Vector2(4.0 / 7.0, 1.0 / 3.0)   # m, taş örgüsünün bir gözü; gölgelendiricideki ve masonry.py'deki ile aynı
const NICHED := WALL + "_arched."   # yüzü 20 cm içeride duran kemerli niş
## Odanın adı ya da adındaki bir sözcük (`left_boxes`: `boxes`). Hiçbiri yoksa zemini karar verir.
const BY_NAME: Dictionary[String, Coat] = {
	"treasury": Coat.RICH, "vault": Coat.RICH, "hoard": Coat.RICH,
	"dungeon": Coat.DAMP, "cellar": Coat.DAMP, "cave": Coat.DAMP, "rum": Coat.DAMP, "fog_lab": Coat.DAMP, "crypt": Coat.DAMP,
	"bedroom": Coat.PAPER, "guest": Coat.PAPER, "nursery": Coat.PAPER, "dollhouse": Coat.PAPER, "boxes": Coat.PAPER,
	"music": Coat.PAPER, "costumes": Coat.PAPER, "cloakroom": Coat.PAPER, "salon": Coat.PAPER,
	"kitchen": Coat.TILES, "laboratory": Coat.TILES, "buffet": Coat.TILES, "cold_store": Coat.TILES, "bath": Coat.TILES,
	"barn": Coat.BARE, "coop": Coat.BARE, "loft": Coat.BARE, "belfry": Coat.BARE, "ice_hall": Coat.BARE, "back": Coat.BARE, "backstage": Coat.BARE,
	"corridor": Coat.BAND, "passage": Coat.BAND, "guard": Coat.BAND, "armory": Coat.BAND, "machine": Coat.BAND, "pantry": Coat.BAND,
}

## Bayrağın renginden kaç adım öteye gidildiği, renk çemberinin payı olarak.
const TURNS: Array[float] = [0.0, 0.48, 0.80, 0.30, 0.62]
const PINK_FROM := 0.72    # mor, mum ışığında kırmızıya döner: komşu renkte çivit olur; bayrağı mor olanın kendi rengi kalır
const RED_FROM := 0.955
const RED_TO := 0.085
const WOOD_HUE := 0.06     # ahşap kaplamanın rengi
## Nemli taşın üstünde biten; buz şatosunda kırağı.
const MOSS := Color("637a45")
const FROST := Color("c4dcec")

static func coat_of(room: LevelLayout.Room) -> Coat:
	if CastleWalls.is_outdoors(room):
		return Coat.BARE
	for word: String in [String(room.id)] + Array(String(room.id).split("_")):
		if BY_NAME.has(word):
			return BY_NAME[word]
	if room.level < 0 or room.floor_model == LevelLayout.DIRT:
		return Coat.DAMP
	return Coat.PANEL if room.floor_model in [LevelLayout.WOOD, LevelLayout.DARK_WOOD] else Coat.BAND

## Odaların boyası. Aynı kaplamayı giyen odalar sırayla bayrağın renginden uzaklaşır; ev tek renge boğulmaz. Arasında duvar
## olmayan odalar tek mekândır: rengi düz duvarın ortasında değişmez, içlerinden ahşaba en az benzeyen boyayı giyerler.
static func paints(layout: LevelLayout, theme: CastleTheme) -> Dictionary[StringName, Color]:
	var out: Dictionary[StringName, Color] = {}
	var used: Dictionary[Coat, int] = {}
	for room in layout.rooms:
		var coat := coat_of(room)
		var turn: int = used.get(coat, 0)
		used[coat] = turn + 1
		out[room.id] = gilded(theme) if coat == Coat.RICH else paint(theme, turn + int(coat))
	var off_wood := func(color: Color) -> float: return absf(wrapf(color.h - WOOD_HUE, -0.5, 0.5))
	for space in spaces(layout):
		var best := out[space[0].id]
		for room: LevelLayout.Room in space:
			best = out[room.id] if off_wood.call(out[room.id]) > off_wood.call(best) else best
		for room: LevelLayout.Room in space:
			out[room.id] = best
	return out

## Aynı katta, arasında duvar olmayan ve aynı kaplamayı giyen odalar.
static func spaces(layout: LevelLayout) -> Array[Array]:
	var out: Array[Array] = []
	for key in layout.edges:
		var rooms := layout.edge_rooms(key)
		if layout.edges[key] != LevelLayout.Edge.OPEN or null in rooms or rooms[0].level != rooms[1].level or coat_of(rooms[0]) != coat_of(rooms[1]):
			continue
		var whole: Array = [rooms[0]] if rooms[0] == rooms[1] else [rooms[0], rooms[1]]
		for space: Array in out.duplicate():
			if rooms[0] in space or rooms[1] in space:
				out.erase(space)
				whole += space.filter(func(room: LevelLayout.Room) -> bool: return room not in whole)
		out.append(whole)
	return out

## Hazine odasının kumaşı bayrağın kendi rengindedir; bayrağı siyah olan şatoda kömür rengi.
static func gilded(theme: CastleTheme) -> Color:
	return Color.from_hsv(theme.cloth.h, theme.cloth.s * 0.75, clampf(theme.cloth.v + 0.10, 0.30, 0.56)) * theme.stone

## Duvar büyüktür: rengi kısılır ki eşya ve oyuncular önünde seçilsin. Saklanılan perde ve yatak kırmızı olduğu
## için kırmızı duvar olmaz, toprak rengine döner.
static func paint(theme: CastleTheme, turn: int) -> Color:
	var away := TURNS[turn % TURNS.size()]
	var hue := fposmod(theme.cloth.h + away, 1.0)
	if hue < RED_TO or hue > RED_FROM:
		hue = RED_TO
	elif away > 0.0:
		hue = minf(hue, PINK_FROM)
	# Fıstık yeşili öbür renklerden çok bağırır.
	var loud := 0.6 if hue > 0.14 and hue < 0.31 else 1.0
	return Color.from_hsv(hue, clampf(theme.cloth.s * 0.75, 0.28, 0.50) * loud, 0.56) * theme.stone

## Giydirilen duvar sayısını döndürür. `CastlePaint.apply`dan sonra çağrılır.
static func apply(castle: Node3D, layout: LevelLayout, theme: CastleTheme) -> int:
	var coats: Dictionary[String, ShaderMaterial] = {}
	var tones := paints(layout, theme)
	var told: Dictionary[Vector4i, int] = {}
	var stories := Murals.places(layout, theme)
	for at in stories:
		told[Murals.name_of(at)] = stories[at]
	var count := 0
	for mesh in walls(castle):
		var place := castle.global_transform.affine_inverse() * mesh.global_transform
		var front := _room(layout, place * Vector3(0.0, 0.5, 1.0))
		var back := _room(layout, place * Vector3(0.0, 0.5, -1.0))
		_wear(mesh, Vector4(coat_of(front), _lift(front, place), coat_of(back), _lift(back, place)), coats, theme)
		if front:
			mesh.set_instance_shader_parameter(&"paint_front", tones[front.id])
		if back:
			mesh.set_instance_shader_parameter(&"paint_back", tones[back.id])
		var story := Vector2i(told.get(Murals.name_of(place), 0), told.get(Murals.name_of(place.rotated_local(Vector3.UP, PI)), 0))
		if story != Vector2i.ZERO:
			mesh.set_instance_shader_parameter(&"story_on", story)
		count += 1
	return count

## Planı olmayan sahnenin (film) duvarları: iki yüzü de aynı kaplamayı giyer.
static func apply_plain(root: Node3D, coat: Coat, theme: CastleTheme) -> void:
	var coats: Dictionary[String, ShaderMaterial] = {}
	for mesh in walls(root):
		_wear(mesh, Vector4(coat, 0.0, coat, 0.0), coats, theme)

## Modeli elle dizilen dış duvarın boyası: `apply`ın çıplak taşıyla birdir.
static func outer(theme: CastleTheme, atlas: Texture2D) -> ShaderMaterial:
	return _material(CastlePaint.material(theme, atlas), theme, false)

## Öne taşan taşın dolaşabileceği gözler, duvar parçasının kendi ölçüsünde. `home`: modelde durduğu gözün ortası (ikinci doku
## koordinatı). Gölgelendiricideki `set_stone` ile aynı hesap.
static func reach(home: Vector2) -> Rect2:
	var row := floorf(home.y / BRICK.y)
	var odd := fposmod(row, 2.0)
	var own := floorf((home.x + 2.0) / BRICK.x + 0.5 * odd + 0.25)
	var far := own > 2.5 + odd
	var first := 3.0 + odd if far else odd
	return Rect2(-2.0 + (first - 0.5 * odd) * BRICK.x, row * BRICK.y, (4.0 if far and odd < 0.5 else 3.0) * BRICK.x, BRICK.y)

static func walls(root: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh and mesh.mesh.resource_path.begins_with(WALL) and mesh.get_surface_override_material(0) is ShaderMaterial:
			out.append(mesh)
	return out

static func _wear(mesh: MeshInstance3D, sides: Vector4, coats: Dictionary[String, ShaderMaterial], theme: CastleTheme) -> void:
	var plain: ShaderMaterial = mesh.get_surface_override_material(0)
	var arched := mesh.mesh.resource_path.begins_with(NICHED)
	var key := "%d%s" % [plain.get_instance_id(), arched]
	if not coats.has(key):
		coats[key] = _material(plain, theme, arched)
	mesh.set_surface_override_material(0, coats[key])
	mesh.set_instance_shader_parameter(&"sides", sides)

static func _room(layout: LevelLayout, at: Vector3) -> LevelLayout.Room:
	return layout.occupant(floori(at.y / LevelLayout.STOREY), floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))

## Parçanın dibi odanın zemininden ne kadar yukarıda.
static func _lift(room: LevelLayout.Room, place: Transform3D) -> float:
	return place.origin.y - room.floor_y() if room else 0.0

static func _material(plain: ShaderMaterial, theme: CastleTheme, arched: bool) -> ShaderMaterial:
	var m := plain.duplicate() as ShaderMaterial
	m.shader = preload("castle_wall.gdshader")
	m.set_shader_parameter(&"arched", arched)
	m.set_shader_parameter(&"thread", theme.thread)
	m.set_shader_parameter(&"growth", FROST if theme.cold else MOSS)
	m.set_shader_parameter(&"emblem", load("res://visuals/materials/emblems/%s.svg" % theme.emblem))
	m.set_shader_parameter(&"stories", Murals.sheet(theme))
	return m
