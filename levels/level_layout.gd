class_name LevelLayout
extends RefCounted
## Bir şatonun planı: katlar, odalar, geçişler, eşyalar ve engeller. Sahneyi `Level` kurar.
##
## Kat planı harflerle çizilir, her harf 4 x 4 m'lik bir karedir. Büyük harf o odanın zeminidir,
## küçük harf aynı odanın üst kattaki boşluğudur (yüksek tavan, merdiven boşluğu), nokta dışarısıdır.
## Farklı odalar arasına duvar kendiliğinden gelir.
##
## Konumlar metredir ve odanın kuzeybatı köşesinden ölçülür. X doğu, Z güney.
## Yeni şato için bunu genişletip `_define` yaz.

const CELL := 4.0
const STOREY := 4.0
const WALL := 0.5               # duvarın odaya taşan yarısı
const FLOOR_TOP := 0.05         # döşeme modellerinin üst yüzü
const CEILING := 3.75           # tavan tahtalarının alt yüzü; kirişler 18 cm daha sarkar
const UNDER_FLOOR := -0.1       # 4 m'lik sütunun tepesi üst katın döşemesinden görünmesin
const TORCH_HEIGHT := 1.9

enum Wall { N, E, S, W }
enum Edge { WALL, DOOR, WIDE, CRAWL, GAP, CELL, BARS, WINDOW, RAIL, OPEN, FENCE, ROAD }

const EDGE_MODELS: Dictionary[Edge, StringName] = {
	Edge.DOOR: &"structure/wall_doorway",
	Edge.WIDE: &"structure/wall_open_scaffold",
	Edge.CRAWL: &"structure/wall_crawl",
	Edge.GAP: &"structure/wall_gap",
	Edge.CELL: &"structure/dungeon_cell_door",
	Edge.BARS: &"structure/wall_gated",
	Edge.WINDOW: &"structure/wall_archedwindow_open",
	Edge.RAIL: &"structure/barrier",
}
## Geçilebilen kenarlar: etiketi ve net açıklığı (en, zeminden yükseklik).
## Çömelen oyuncu boyunun %60'ına iner; alçak geçide 1,60 m ve altı sığar, 1,85 m sığmaz.
## Kediyi korkutmak için arkadaşına 35 cm veren (1,50 m) alçak geçidi de açmış olur.
const PASSAGES: Dictionary[Edge, Array] = {
	Edge.DOOR: [&"door", Vector2(1.9, 3.0)],
	Edge.WIDE: [&"wide", Vector2(3.4, 3.2)],
	Edge.CRAWL: [&"crawl", Vector2(1.0, 1.0)],
	Edge.GAP: [&"gap", Vector2(0.5, 3.0)],
	Edge.CELL: [&"cell", Vector2(1.4, 3.0)],
}

const WOOD := &"structure/floor_wood_large"
const DARK_WOOD := &"structure/floor_wood_large_dark"
const TILE := &"structure/floor_tile_large"
const DIRT := &"structure/floor_dirt_large"
const GRASS := &"structure/floor_grass_large"

## Balkonun altındaki duvarda en yüksek tutma yeri; bundan yükseğine balkondan uzanılır.
const BELOW_BALCONY := 3.0
## Özel eşyanın modeli en çok bu kadar yüksektir.
const TREASURE_HEIGHT := 0.45

## Eşyaların 1. gündeki değeri; `Level.day` ile büyür.
const LOOT_VALUES: Dictionary[StringName, int] = {
	&"coin_stack_small": 10, &"tray_silver": 15, &"hand_mirror": 15, &"coin_pouch": 15, &"teapot_silver": 20,
	&"candelabra_silver": 20, &"spice_box": 20, &"coin_stack_medium": 25, &"vase_porcelain": 25,
	&"helmet_knight": 25, &"golden_ladle": 25, &"silver_jug": 25, &"goblet_gold": 30, &"globe": 30, &"dagger": 30,
	&"necklace": 35, &"mantel_clock": 35, &"figurine": 35, &"bust_marble": 40, &"painting_cat": 40,
	&"vase_tall": 40, &"ring_box": 45, &"coin_stack_large": 45, &"gem_ruby": 50, &"gem_emerald": 50,
	&"gem_sapphire": 50, &"gramophone": 50, &"painting_landscape": 55, &"grandfather_clock": 55,
	&"jewelry_box": 55, &"gold_bar": 60, &"painting_portrait": 60, &"jewel_egg": 65, &"suit_of_armor": 65,
	&"egg_golden": 65, &"sword_jeweled": 70, &"scepter": 75, &"golden_mask": 75, &"sword_shield_gold": 80,
	&"chest_gold": 90, &"statue_golden_cat": 90, &"crown": 110,
}
## Sahibin kasasının içindeki. Değeri LOOT_VALUES'ten değil, CastleTuning.SAFE_SHARE'den gelir.
const SAFE_LOOT := &"gold_stack"
const FRAGILE: Array[StringName] = [
	&"vase_porcelain", &"vase_tall", &"globe", &"hand_mirror", &"mantel_clock", &"grandfather_clock",
	&"bust_marble", &"jewel_egg", &"figurine",
]
## Gecenin gözdesinin değeri, LOOT_VALUES ile aynı ölçekte: şatonun en pahalı parçası odur.
const STAR_VALUE := 150
## Plandaki tutma yüksekliği bundan az olmayan eşyalar en üst kattandır; gözde onlardan seçilir.
const TOP_TIER := 2.75
## İki elle taşınanlar.
const LARGE: Array[StringName] = [
	&"chest_gold", &"statue_golden_cat", &"grandfather_clock", &"sword_shield_gold", &"vase_tall",
	&"painting_landscape", &"gramophone", &"suit_of_armor", SAFE_LOOT,
]

class Room:
	var key: String
	var id: StringName
	var title: String
	var floor_model: StringName
	## Üstü açık: tavanı yoktur.
	var open_sky := false
	## Bilerek tek çıkışlı.
	var dead_end := false
	var level: int
	var cells: Array[Vector2i] = []
	var voids: Array[Vector3i] = []
	## Kapladığı alan, metre.
	var rect: Rect2
	## Zeminden tavana; üst katta boşluğu olan oda yüksektir.
	var height: float:
		get:
			return CEILING + STOREY * (voids.reduce(func(top: int, v: Vector3i) -> int: return maxi(top, v.x), level) - level)

	func floor_y() -> float:
		return level * STOREY

class Opening:
	var a: StringName
	var b: StringName
	var edge: Edge
	var key: Vector4i
	var pos: Vector3
	var yaw: float
	## Kapıyı kilitli tutan engelin etiketi; boşsa kilitsizdir.
	var lock := &""

	func tag() -> StringName:
		return PASSAGES[edge][0]

	func size() -> Vector2:
		return PASSAGES[edge][1]

	## Boş kalması gereken yer: `a` tarafında kapı kanadının süpürdüğü alan, `b` tarafında bir adım.
	func clearance() -> Array[AABB]:
		var w := size().x
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos + Vector3.UP * FLOOR_TOP)
		var swing := 1.75 if edge == Edge.DOOR or edge == Edge.CELL else 1.2
		return [at * AABB(Vector3(-w / 2.0, 0.1, WALL), Vector3(w, 2.0, swing)),
			at * AABB(Vector3(-w / 2.0, 0.1, -WALL - 1.2), Vector3(w, 2.0, 1.2))]

class Piece:
	var model: StringName
	var room: StringName
	var pos: Vector3
	var yaw: float
	## Başka bir mobilyanın üstünde duruyor.
	var stacked := false

	func transform() -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos)

	func box() -> AABB:
		return transform() * LevelKit.body(model)

class Stairs:
	var room: StringName
	var pos: Vector3
	var yaw: float
	## Alt ve üst ucun ortası.
	var bottom: Vector3
	var top: Vector3
	## Korkuluk konacak yanlar: -1 sol, 1 sağ (çıkana göre).
	var rails: Array[int] = []

	func box() -> AABB:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos) * LevelKit.bounds(&"structure/stairs_4m")

class Point:
	var kind: LevelMarker.Kind
	var tag: StringName
	var room: StringName
	var pos: Vector3
	var yaw: float
	var floor_y: float
	var piece: Piece
	## Eşyanın üstünde durduğu mobilya veya raf; asılı ya da yerdeyse null.
	var support: Piece
	## Cam vitrinin içinde.
	var cased := false
	## Sahibin kasasının içinde.
	var locked := false
	## Gecenin gözdesi: şatonun en değerli parçası.
	var star := false
	## Oyuncu sayısına göre yükselen eşyada, iki kişilik tutma yüksekliği (zeminden); diğerlerinde 0.
	var base := 0.0
	## Eşya tavana değmeden tutma yerinin çıkabileceği en yüksek nokta (zeminden).
	var top := 0.0
	## Eşyanın üst ucunun ve tutma yerinin çıkabileceği en yüksek noktalar (zeminden); eşya değişince `top` bunlardan bulunur.
	var tip_limit := INF
	var grip_limit := INF
	var path := PackedVector3Array()
	var zone := AABB()
	var settings := {}

var title := ""
var floors: Dictionary[int, PackedStringArray] = {}
var rooms: Array[Room] = []
var openings: Array[Opening] = []
var pieces: Array[Piece] = []
var stairs: Array[Stairs] = []
var points: Array[Point] = []
## (kat, eksen, çizgi, sıra) -> kenar. Eksen 0: duvar X boyunca; 1: Z boyunca.
var edges: Dictionary[Vector4i, Edge] = {}
## Yalnızca aşağı atlanan kenarlar.
var drops: Array[Vector4i] = []
## Dış ve iç duvarların görünüşleri; kenarın yerine göre seçilir.
var facades: Array[StringName] = [&"structure/wall", &"structure/wall_window_open", &"structure/wall", &"structure/wall_archedwindow_open"]
var inner_walls: Array[StringName] = [&"structure/wall", &"structure/wall", &"structure/wall_arched"]
## Eşyaların bırakıldığı araba alanı.
var extraction := AABB()
## Arabanın şoför kapısının dibi, yerde. Araba yoksa INF.
var driver_door := Vector3.INF

var _by_key: Dictionary[String, Room] = {}
var _by_id: Dictionary[StringName, Room] = {}
var _busy: Dictionary[Vector4i, bool] = {}

func _init() -> void:
	_define()

func _define() -> void:
	pass

# ---- Plan -------------------------------------------------------------------------

## Önce odalar, sonra katlar yazılır.
func room(key: String, id: StringName, room_title: String, floor_model := WOOD) -> Room:
	var r := Room.new()
	r.key = key
	r.id = id
	r.title = room_title
	r.floor_model = floor_model
	rooms.append(r)
	_by_key[key] = r
	_by_id[id] = r
	return r

func floor_plan(level: int, rows: PackedStringArray) -> void:
	floors[level] = rows
	for z in rows.size():
		for x in rows[z].length():
			var c := rows[z][x]
			if c == ".":
				continue
			var r := _by_key[c.to_upper()]
			if c == c.to_upper():
				r.level = level
				r.cells.append(Vector2i(x, z))
			else:
				r.voids.append(Vector3i(level, x, z))
	for r in rooms:
		if r.level != level or r.cells.is_empty():
			continue
		r.rect = Rect2(Vector2(r.cells[0]) * CELL, Vector2.ZERO)
		for c in r.cells:
			r.rect = r.rect.merge(Rect2(Vector2(c) * CELL, Vector2(CELL, CELL)))
	for key in _edges_of_level(level):
		var sides := edge_rooms(key)
		if sides[0] != sides[1]:
			edges[key] = Edge.WALL

func room_by_id(id: StringName) -> Room:
	return _by_id[id]

## Karedeki oda; dışarısı null. Üst kat boşluğunda alttaki oda döner.
func occupant(level: int, x: int, z: int) -> Room:
	var c := _cell(level, x, z)
	return null if c == "." else _by_key[c.to_upper()]

func has_floor(level: int, x: int, z: int) -> bool:
	var c := _cell(level, x, z)
	return c != "." and c == c.to_upper()

## Boşluk, açık havaya açılıyor mu (avludaki merdiven ağzı)? Üstüne tavan konmaz.
func opens_to_sky(v: Vector3i) -> bool:
	for key: Vector4i in [Vector4i(v.x, 0, v.z, v.y), Vector4i(v.x, 0, v.z + 1, v.y), Vector4i(v.x, 1, v.y, v.z), Vector4i(v.x, 1, v.y + 1, v.z)]:
		if edges.get(key, Edge.WALL) in [Edge.RAIL, Edge.OPEN]:
			for r in edge_rooms(key):
				if r and r.open_sky:
					return true
	return false

func room_at(pos: Vector3) -> StringName:
	var r := occupant(floori((pos.y + 0.2) / STOREY), floori(pos.x / CELL), floori(pos.z / CELL))
	return r.id if r else &""

## Duvara asılan eşya mı (altında yüzey yoktur)?
func is_hung(tag: StringName) -> bool:
	return String(tag).begins_with("painting") or tag == &"sword_shield_gold"

func on_stairs(pos: Vector3) -> bool:
	return stairs.any(func(s: Stairs) -> bool: return s.box().grow(0.6).has_point(pos))

## Odanın çevresindeki dolu kenarların kutuları.
func wall_boxes(id: StringName) -> Array[AABB]:
	var out: Array[AABB] = []
	for key in edges:
		if edges[key] != Edge.OPEN and _by_id[id] in edge_rooms(key):
			var half := Vector3(CELL / 2.0, 0, WALL) if key.y == 0 else Vector3(WALL, 0, CELL / 2.0)
			out.append(AABB(edge_position(key) - half, half * 2.0 + Vector3.UP * STOREY))
	return out

func _cell(level: int, x: int, z: int) -> String:
	if not floors.has(level) or z < 0 or z >= floors[level].size() or x < 0 or x >= floors[level][z].length():
		return "."
	return floors[level][z][x]

func _edges_of_level(level: int) -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	var rows := floors[level]
	for z in rows.size() + 1:
		for x in rows[0].length():
			out.append(Vector4i(level, 0, z, x))
	for x in rows[0].length() + 1:
		for z in rows.size():
			out.append(Vector4i(level, 1, x, z))
	return out

## Kenarın iki yanı: [kuzey veya batı, güney veya doğu].
func edge_cells(key: Vector4i) -> Array[Vector2i]:
	if key.y == 0:
		return [Vector2i(key.w, key.z - 1), Vector2i(key.w, key.z)]
	return [Vector2i(key.z - 1, key.w), Vector2i(key.z, key.w)]

func edge_rooms(key: Vector4i) -> Array[Room]:
	var c := edge_cells(key)
	return [occupant(key.x, c[0].x, c[0].y), occupant(key.x, c[1].x, c[1].y)]

func edge_position(key: Vector4i) -> Vector3:
	var along := (key.w + 0.5) * CELL
	return Vector3(along, key.x * STOREY, key.z * CELL) if key.y == 0 else Vector3(key.z * CELL, key.x * STOREY, along)

## Kenarda duran modelin yönü: +Z yüzü `front` odasına bakar.
func edge_yaw(key: Vector4i, front: Room) -> float:
	var second := edge_rooms(key)[1] == front
	if key.y == 0:
		return 0.0 if second else 180.0
	return 90.0 if second else -90.0

## İki odanın ortak kenarları, kuzeybatıdan güneydoğuya.
func shared_edges(a: StringName, b: StringName, with_floor: bool) -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	var wanted := [_by_id[a], _by_id[b]]
	for key in edges:
		var sides := edge_rooms(key)
		if sides != wanted and sides != [wanted[1], wanted[0]]:
			continue
		var c := edge_cells(key)
		var walkable := has_floor(key.x, c[0].x, c[0].y) and has_floor(key.x, c[1].x, c[1].y)
		if walkable == with_floor:
			out.append(key)
	return out

# ---- Geçişler ---------------------------------------------------------------------

## İki oda arasına kapı; `a` tarafına açılır. `nth` ortak kenarların kaçıncısı (batıdan, kuzeyden); boşsa ortadaki.
func door(a: StringName, b: StringName, nth := -1) -> void:
	_passage(a, b, nth, Edge.DOOR)

## Kapısız, geniş geçiş.
func wide(a: StringName, b: StringName, nth := -1) -> void:
	_passage(a, b, nth, Edge.WIDE)

## Yalnızca kısalıp çömelenlerin sığdığı alçak geçit.
func crawl(a: StringName, b: StringName, nth := -1) -> void:
	_passage(a, b, nth, Edge.CRAWL)

## Ayakta yalnızca kısaların sığdığı dar yarık.
func gap(a: StringName, b: StringName, nth := -1) -> void:
	_passage(a, b, nth, Edge.GAP)

## Zindan kapısı; ortak duvarın geri kalanı parmaklık olur.
func cell_door(a: StringName, b: StringName, nth := -1) -> void:
	for key in shared_edges(a, b, true):
		edges[key] = Edge.BARS
	_passage(a, b, nth, Edge.CELL)

## Görülür ama geçilmez.
func window(a: StringName, b: StringName, nth := -1) -> void:
	var shared := shared_edges(a, b, true) + shared_edges(a, b, false)
	edges[shared[_pick(shared.size(), nth)]] = Edge.WINDOW

## Üst kattaki `a` odasından `b` odasının boşluğuna bakan bütün kenarlar korkuluk olur.
func rail(a: StringName, b: StringName) -> void:
	for key in shared_edges(a, b, false):
		if edges[key] == Edge.WALL:
			edges[key] = Edge.RAIL

## Yan yana iki açık alanı alçak çitle ayırır.
func fence(a: StringName, b: StringName) -> void:
	for key in shared_edges(a, b, true):
		if edges[key] == Edge.WALL:
			edges[key] = Edge.RAIL

## Açık alanın dışarı bakan kenarları alçak çit olur, kır görünür. Ardında görünmez duvar vardır: kimse dışarı düşmez.
func open_view(id: StringName) -> void:
	for key in edges:
		var sides := edge_rooms(key)
		if edges[key] == Edge.WALL and key.x == _by_id[id].level and null in sides and _by_id[id] in sides:
			edges[key] = Edge.FENCE

## Çitin bir parçasını kaldırır: araba oradan gelir. Görünmez duvar kalır.
func road(id: StringName, side: Wall, along: float) -> void:
	edges[_edge_behind(id, side, along)] = Edge.ROAD

## Odanın bu yüzünde, bütün katlarda, pencere olmaz.
func blank_wall(id: StringName, side: Wall) -> void:
	var r := _by_id[id]
	var length := r.rect.size.y if side == Wall.E or side == Wall.W else r.rect.size.x
	for level in roundi((r.height - CEILING) / STOREY) + 1:
		for i in int(length / CELL):
			_busy[_edge_behind(id, side, i * CELL) + Vector4i(level, 0, 0, 0)] = true

## Korkuluğun bir parçasını kaldırır: aşağı atlanabilir.
func rail_break(a: StringName, b: StringName, nth := -1) -> void:
	var shared := shared_edges(a, b, false)
	var key := shared[_pick(shared.size(), nth)]
	edges[key] = Edge.OPEN
	drops.append(key)

## İki odayı tek mekân yapar. `tall` ise üst katlardaki boşlukları da birleşir: dev, çömelmeden geçer.
func merge(a: StringName, b: StringName, tall := false) -> void:
	for key in shared_edges(a, b, true) + (shared_edges(a, b, false) if tall else []):
		edges[key] = Edge.OPEN

func _passage(a: StringName, b: StringName, nth: int, edge: Edge) -> void:
	var shared := shared_edges(a, b, true)
	assert(not shared.is_empty(), "%s ile %s komşu değil" % [a, b])
	var o := Opening.new()
	o.a = a
	o.b = b
	o.edge = edge
	o.key = shared[_pick(shared.size(), nth)]
	o.pos = edge_position(o.key)
	o.yaw = edge_yaw(o.key, _by_id[a])
	edges[o.key] = edge
	openings.append(o)

func _pick(size: int, nth: int) -> int:
	return clampi(nth, 0, size - 1) if nth >= 0 else size / 2

## `cell` karesinden `dir` yönüne iki kare boyunca bir kat çıkan merdiven. Üst katta bu iki kare
## odanın boşluğu (küçük harf), üçüncü kare zemin olmalıdır.
func stairs_up(id: StringName, cell: Vector2i, dir: Vector2i) -> void:
	var r := _by_id[id]
	var s := Stairs.new()
	s.room = id
	s.yaw = rad_to_deg(atan2(-dir.x, -dir.y))
	var y := r.floor_y() + FLOOR_TOP
	var center := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	var forward := Vector2(dir)
	# Üst basamak ikinci karenin sonunda biter; model 6 m, ortası uçtan 3 m içeride.
	var origin := center + forward * (CELL * 1.5 - 3.0)
	s.pos = Vector3(origin.x, y, origin.y)
	var low := center + forward * (CELL * 1.5 - 6.8)
	var high := center + forward * (CELL * 1.5 + 0.8)
	s.bottom = Vector3(low.x, r.floor_y(), low.y)
	s.top = Vector3(high.x, r.floor_y() + STOREY, high.y)
	for side: int in [-1, 1]:
		var next := cell + Vector2i(-dir.y, dir.x) * side
		if occupant(r.level, next.x, next.y) == r:
			s.rails.append(side)
	stairs.append(s)
	for key in edges:
		if key.x == r.level + 1 and cell + dir in edge_cells(key) and cell + dir * 2 in edge_cells(key):
			edges[key] = Edge.OPEN

# ---- Eşya ve mobilya ----------------------------------------------------------------

## Odanın içinde serbest duran model.
func place(model: StringName, id: StringName, x: float, z: float, yaw := 0.0, y := 0.0) -> Piece:
	var r := _by_id[id]
	var p := Piece.new()
	p.model = model
	p.room = id
	p.pos = Vector3(r.rect.position.x + x, r.floor_y() + FLOOR_TOP + y, r.rect.position.y + z)
	p.yaw = yaw
	pieces.append(p)
	return p

## Arkasını odanın bir duvarına dayar, yüzü odaya bakar. `along` batıdan veya kuzeyden ölçülür.
func against(model: StringName, id: StringName, side: Wall, along: float, y := 0.0) -> Piece:
	var size := _by_id[id].rect.size
	var depth := WALL - LevelKit.bounds(model).position.z
	var p: Piece
	match side:
		Wall.N: p = place(model, id, along, depth, 0.0, y)
		Wall.S: p = place(model, id, along, size.y - depth, 180.0, y)
		Wall.W: p = place(model, id, depth, along, 90.0, y)
		Wall.E: p = place(model, id, size.x - depth, along, -90.0, y)
	_busy[_edge_behind(id, side, along) + Vector4i(floori(y / STOREY), 0, 0, 0)] = true
	return p

## Duvara asılan büyük süs: dişli, kadran, sarkaç. `y` modelin başlangıç noktasınındır, kat sınırını aşabilir.
## Kapladığı duvar parçalarının hiçbiri pencere olmaz.
func hang(model: StringName, id: StringName, side: Wall, along: float, y: float) -> Piece:
	var p := against(model, id, side, along, y)
	var b := LevelKit.bounds(model)
	for x: float in [b.position.x, b.end.x]:
		for h: float in [b.position.y, b.end.y]:
			_busy[_edge_behind(id, side, along + x) + Vector4i(floori((y + h) / STOREY), 0, 0, 0)] = true
	return p

## Bir mobilyanın üstüne süs koyar. `offset` sağa, `depth` öne doğrudur.
func on(base: Piece, model: StringName, offset := 0.0, depth := 0.0, shelf := 0, yaw := 0.0) -> Piece:
	var p := Piece.new()
	p.model = model
	p.room = base.room
	p.pos = _on_top(base, offset, depth, shelf) - Vector3.UP * minf(LevelKit.bounds(model).position.y, 0.0)
	p.yaw = base.yaw + yaw
	p.stacked = true
	pieces.append(p)
	return p

## Bir mobilyanın üstünde duran çalınacak eşya. `tag`, `assets/loot/` altındaki modelin adıdır.
func loot(tag: StringName, base: Piece, offset := 0.0, depth := 0.0, shelf := 0) -> Point:
	var p := _point(LevelMarker.Kind.LOOT, tag, base.room, _on_top(base, offset, depth, shelf), base.yaw)
	p.support = base
	return p

## Duvardaki rafın üstünde duran eşya. `y` rafın zeminden yüksekliği, yani istenen boyu belirler:
## 2,20 → 2,00 m; 2,40 → 2,20 m; 2,65 → 2,45 m; 2,85 → 2,65 m.
## Bu, iki kişilik yüksekliktir; kalabalık ekipte raf yükselir (`fit`). Yüksek duvarda 4,30 m boya kadar.
func shelf_loot(tag: StringName, id: StringName, side: Wall, along: float, y: float) -> Point:
	var model := &"furniture/shelf_large" if tag in LARGE else &"furniture/shelf_small"
	var p := loot(tag, against(model, id, side, along, y - LevelKit.surface(model)))
	p.piece = pieces[-1]
	return _lift(p, id, side, along, LevelKit.bounds(StringName("loot/%s" % tag)).end.y)

## Bir sonraki şatonun kapısını açan özel eşya (`HideoutCatalog.TREASURES`): en değerli eşyalarla aynı yükseklikte,
## kendi rafında, aşağıdan görünsün diye rafın önüne yakın. Değeri yoktur; üste zaten varsa raf boş kalır.
## Modeli bu kutuya sığar: 0,50 x 0,45 x 0,30 m.
func treasure(tag: StringName, id: StringName, side: Wall, along: float) -> Point:
	var model := &"furniture/shelf_small"
	var y := Tuning.PLAN_TOP_HEIGHT + Tuning.REACH_ABOVE_HEAD - LevelMarker.GRIP
	var shelf := against(model, id, side, along, y - LevelKit.surface(model))
	var p := _point(LevelMarker.Kind.TREASURE, tag, id, _on_top(shelf, 0.0, 0.06, 0), shelf.yaw)
	p.piece = shelf
	return _lift(p, id, side, along, TREASURE_HEIGHT)

## Sahibin kasası: kapağını onun belindeki anahtar açar, içinde külçe yığını durur. Özel eşyalarla aynı yüksekliktedir ve
## onlar gibi ekiple yükselir. Kapağı bakana göre sola açılır: solunda 80 cm boş duvar kalmalıdır.
func safe(id: StringName, side: Wall, along: float) -> Point:
	var model := &"obstacles/wall_safe"
	var floor_ := LevelKit.surface(model)
	var y := Tuning.PLAN_TOP_HEIGHT + Tuning.REACH_ABOVE_HEAD - LevelMarker.GRIP
	var gold := loot(SAFE_LOOT, against(model, id, side, along, y - floor_), 0.0, 0.02)
	gold.locked = true
	_lift(gold, id, side, along, LevelKit.bounds(model).end.y - floor_)
	# Kasa ile külçe birlikte yükselir; modeli kasanın noktası taşır.
	var p := _point(LevelMarker.Kind.SAFE, &"safe", id, gold.pos - Vector3.UP * LevelMarker.GRIP, gold.yaw)
	p.piece = gold.support
	p.base = gold.base
	p.top = gold.top
	p.settings = { "loot": _index_of(gold) }
	return p

## Yerde duran büyük eşya.
func floor_loot(tag: StringName, id: StringName, x: float, z: float, yaw := 0.0) -> Point:
	var r := _by_id[id]
	var at := Vector3(r.rect.position.x + x, r.floor_y() + FLOOR_TOP, r.rect.position.y + z)
	return _point(LevelMarker.Kind.LOOT, tag, id, at, yaw)

## Duvara asılı tablo. `y` alt kenarının zeminden yüksekliğidir.
func wall_loot(tag: StringName, id: StringName, side: Wall, along: float, y: float) -> Point:
	var p := against(StringName("loot/%s" % tag), id, side, along, y)
	pieces.erase(p)
	return _lift(_point(LevelMarker.Kind.LOOT, tag, id, p.pos, p.yaw), id, side, along, LevelKit.bounds(p.model).end.y)

## Rafları ve tabloları oyuncu sayısına göre yükseltir ya da indirir.
func fit(players: int) -> void:
	for p in points:
		if p.base > 0.0:
			var needed := HeightRules.needed_height(p.base - Tuning.REACH_ABOVE_HEAD, players, p.top)
			var step := p.floor_y + needed + Tuning.REACH_ABOVE_HEAD - p.pos.y
			p.pos.y += step
			if p.piece:
				p.piece.pos.y += step

# ---- Her gece başka ganimet -----------------------------------------------------------

## Eşyaların yerini değiştirir ve gecenin gözdesini seçer. Aynı sayı her makinede aynı şatoyu verir; `fit`ten önce çağrılır.
## Noktalar ve sıraları değişmez, yalnızca üstlerindeki eşya değişir. Eşya hep kendi yükseklik katında kalır: boysuz
## alınanların değeri, yani günün dengesi, her gece aynıdır.
func shuffle_loot(night_seed: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = night_seed
	var groups: Dictionary[String, Array] = {}
	for p in points:
		if p.kind == LevelMarker.Kind.LOOT:
			groups.get_or_add(_loot_group(p), []).append(p)
	for group: Array in groups.values():
		# Sığmayan takas geri alınır; birkaç tur, sığanların iyice karışmasına yeter.
		for i in group.size() * 4:
			_try_swap(group[i % group.size()], group[dice.randi() % group.size()])
	_choose_star(dice)

## Eşyalar yalnızca kendi kümesinde yer değiştirir: aynı yükseklik katı ve aynı türden yer.
func _loot_group(p: Point) -> String:
	var place := "floor"
	if p.locked:
		place = "safe"
	elif p.cased:
		place = "case"
	elif p.support:
		place = "large" if p.support.model == &"furniture/shelf_large" else "top"
	elif p.base > 0.0:
		place = "shield" if p.tag == &"sword_shield_gold" else "painting"
	return "%s %d" % [place, _tier(p)]

## 0: normal boyla alınır; 1: bir arkadaşın boyu gerekir; 2: planın en yüksekleri.
func _tier(p: Point) -> int:
	var grip := p.pos.y - p.floor_y
	if grip - Tuning.REACH_ABOVE_HEAD <= Tuning.HEIGHT_BASE:
		return 0
	return 2 if grip >= TOP_TIER else 1

func _try_swap(a: Point, b: Point) -> void:
	if a.tag == b.tag:
		return
	var was_a := a.tag
	var was_b := b.tag
	a.tag = was_b
	b.tag = was_a
	if _fits(a, was_a) and _fits(b, was_b):
		for p: Point in [a, b]:
			if p.base > 0.0:
				_set_top(p, LevelKit.bounds(StringName("loot/%s" % p.tag)).end.y)
	else:
		a.tag = was_a
		b.tag = was_b

## Nokta yeni eşyasını taşır mı? `before` oraya sığdığı bilinen eskisidir; ondan büyük olmayan sorgusuz sığar.
func _fits(p: Point, before: StringName) -> bool:
	var size := LevelKit.bounds(StringName("loot/%s" % p.tag))
	if LevelKit.bounds(StringName("loot/%s" % before)).grow(0.005).encloses(size):
		return true
	if p.support:
		var under := LevelKit.bounds(p.support.model)
		var at := p.support.transform().affine_inverse() * p.pos
		if size.position.x + at.x < under.position.x or size.end.x + at.x > under.end.x \
				or size.position.z + at.z < under.position.z or size.end.z + at.z > under.end.z:
			return false
	var room_needed := _loot_space(p)
	for o in pieces:
		if o != p.support and room_needed.intersects(o.box()):
			return false
	for o in points:
		if o != p and o.kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.TREASURE, LevelMarker.Kind.TOOL] and room_needed.intersects(_loot_space(o)):
			return false
		if o.kind in [LevelMarker.Kind.SWITCH, LevelMarker.Kind.HAZARD] and not p.cased and room_needed.intersects(AABB(o.pos, Vector3.ZERO).grow(0.35)):
			return false
	for box in wall_boxes(p.room):
		if room_needed.intersects(box.grow(-0.05)):
			return false
	for o in openings:
		if o.clearance().any(room_needed.intersects):
			return false
	return true

## Eşyanın kapladığı yer. Raftaki ve duvardaki, ekip kalabalıklaşınca yükselir: üstündeki bütün duvar onundur.
func _loot_space(p: Point) -> AABB:
	var size := AABB(Vector3(-0.25, 0.0, -0.15), Vector3(0.5, TREASURE_HEIGHT, 0.3))
	if p.locked:
		size = AABB(Vector3(-0.5, -0.25, -0.25), Vector3(1.0, 1.0, 0.75))
	elif p.kind == LevelMarker.Kind.LOOT:
		size = LevelKit.bounds(StringName("loot/%s" % p.tag))
	var box := Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)), p.pos - Vector3.UP * LevelMarker.GRIP) * size
	if p.base > 0.0:
		box.size.y += p.top - p.base
	return box

## Gözde en yukarıdakilerden biridir ve şatoda eşi yoktur: adı söylenince hangisi olduğu anlaşılsın.
func _choose_star(dice: RandomNumberGenerator) -> void:
	var tags: Array[StringName] = []
	for p in points:
		if p.kind == LevelMarker.Kind.LOOT:
			tags.append(p.tag)
	var able := points.filter(func(p: Point) -> bool:
		return p.kind == LevelMarker.Kind.LOOT and not p.locked and _tier(p) == 2 and tags.count(p.tag) == 1)
	if not able.is_empty():
		(able[dice.randi() % able.size()] as Point).star = true

## Eşyanın kasanın dışındaki ganimette payı.
func loot_weight(p: Point) -> int:
	if p.locked:
		return 0
	return STAR_VALUE if p.star else LOOT_VALUES[p.tag]

## `tall`: modelin boyu; tavana değmeden ne kadar yükselebileceğini belirler.
func _lift(p: Point, id: StringName, side: Wall, along: float, tall: float) -> Point:
	p.base = p.pos.y - p.floor_y
	p.tip_limit = _wall_top(id, side, along) - FLOOR_TOP
	p.grip_limit = _balcony_limit(id, side, along)
	_set_top(p, tall)
	return p

func _set_top(p: Point, tall: float) -> void:
	# Yassı eşyanın (kolye) tutma yeri modelinden yukarıdadır; o da tavanı geçmesin.
	p.top = maxf(minf(p.tip_limit - maxf(tall - LevelMarker.GRIP, 0.0), p.grip_limit), p.base)

## Duvarın üst sınırı (kat zemininden). Üst katta da duvar varsa iki kat yüksektir.
func _wall_top(id: StringName, side: Wall, along: float) -> float:
	var r := _by_id[id]
	var above := _edge_behind(id, side, along) + Vector4i(1, 0, 0, 0)
	if edges.get(above, Edge.OPEN) != Edge.WALL or not (r.open_sky or r in edge_rooms(above)):
		return CEILING
	_busy[above] = true
	return CEILING + STOREY

func _balcony_limit(id: StringName, side: Wall, along: float) -> float:
	var above := _edge_behind(id, side, along) + Vector4i(1, 0, 0, 0)
	return BELOW_BALCONY if edges.get(above) in [Edge.RAIL, Edge.OPEN] and _by_id[id] in edge_rooms(above) else INF

func hide(tag: StringName, id: StringName, side: Wall, along: float) -> void:
	var p := against(StringName("hide_spots/hide_%s" % tag), id, side, along)
	_point(LevelMarker.Kind.HIDE, tag, id, p.pos, p.yaw).piece = p

## Bir engeli aşmaya yarayan eşya (süt gibi), mobilyanın üstünde.
func tool(tag: StringName, base: Piece, offset := 0.0, depth := 0.0, shelf := 0) -> Point:
	return _point(LevelMarker.Kind.TOOL, tag, base.room, _on_top(base, offset, depth, shelf), base.yaw)

## Engel. `tag`, `core/castles.gd` etiketidir. Yolu, alanı ve ayarları dönen noktaya yazılır (`spot`, `area`).
func hazard(tag: StringName, id: StringName, x: float, z: float, yaw := 0.0, y := 0.0) -> Point:
	return _point(LevelMarker.Kind.HAZARD, tag, id, spot(id, x, z, y), yaw)

## Alanı olan engel: gıcırdayan tahta, su, sis, rüzgâr. Kutu odanın köşesinden ölçülür.
func hazard_area(tag: StringName, id: StringName, box: Rect2, yaw := 0.0, h := 3.0) -> Point:
	var p := hazard(tag, id, box.get_center().x, box.get_center().y, yaw)
	p.zone = area(id, box.position.x, box.position.y, box.size.x, box.size.y, h)
	return p

## Duvara asılı engel: tablo, guguklu saat. `y` ortasının zeminden yüksekliği.
func wall_hazard(tag: StringName, id: StringName, side: Wall, along: float, y: float) -> Point:
	var size := _by_id[id].rect.size
	_busy[_edge_behind(id, side, along)] = true
	match side:
		Wall.N: return hazard(tag, id, along, WALL, 0.0, y)
		Wall.S: return hazard(tag, id, along, size.y - WALL, 180.0, y)
		Wall.W: return hazard(tag, id, WALL, along, 90.0, y)
	return hazard(tag, id, size.x - WALL, along, -90.0, y)

## Kapıyı bir engele çevirir: sesli kapı, boy ölçer kapı. Yüzü `a` odasına bakar.
func locked_door(tag: StringName, a: StringName, b: StringName, nth: int, settings: Dictionary) -> Point:
	door(a, b, nth)
	var o := openings[-1]
	o.lock = tag
	var face := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(o.yaw)) * 0.3
	var p := _point(LevelMarker.Kind.HAZARD, tag, a, o.pos + face + Vector3.UP * FLOOR_TOP, o.yaw)
	var half := Vector3(o.size().x, 0, o.size().x) / 2.0
	p.zone = AABB(p.pos - face - half, half * 2.0 + Vector3.UP * o.size().y)
	p.settings = settings
	return p

## Yüksek kol, sürgü veya kapak: 2,55 m'de tutulur, 2,20 m boy yetişir. `target` bağlı olduğu engeldir.
func switch(target: Point, id: StringName, side: Wall, along: float, settings := {}) -> Point:
	var p := wall_hazard(target.tag, id, side, along, CastleTuning.HIGH_REACH)
	p.kind = LevelMarker.Kind.SWITCH
	p.piece = target.piece
	p.settings = settings
	p.settings["hazard"] = _index_of(target)
	return p

## Noktanın kendi türü içindeki sırası; sahnedeki `id` ile aynıdır.
func _index_of(point: Point) -> int:
	var i := 0
	for p in points:
		if p == point:
			return i
		if p.kind == point.kind:
			i += 1
	return -1

## Kaçış kamyoneti ve önünde doğan oyuncular.
func getaway(id: StringName, x: float, z: float) -> void:
	van(id, x, z)
	for i in 5:
		spawn(id, x + (i - 2) * 1.6, z - 5.6 - absf(i - 2) * 0.4, 180)

## Kasasının ağzı kuzeye bakar, bırakma alanı kasayı ve önünü kaplar. Şoför kapısı doğudadır (sürücünün solu).
func van(id: StringName, x: float, z: float) -> void:
	place(&"vehicles/getaway_van", id, x, z)
	extraction = area(id, x - 2.0, z - 4.4, 4.0, 5.2)
	driver_door = spot(id, x + 1.0, z + 0.93)

## Cam vitrin: kaidenin üstündeki eşyalar cam kırılmadan alınamaz.
func vitrine(id: StringName, x: float, z: float, yaw: float, tags: Array[StringName]) -> Point:
	var base := place(&"furniture/table_medium" if tags.size() > 1 else &"furniture/pedestal", id, x, z, yaw)
	var ids: Array[int] = []
	for i in tags.size():
		var inside := loot(tags[i], base, (i - (tags.size() - 1) / 2.0) * 0.5)
		inside.cased = true
		ids.append(_index_of(inside))
	var p := hazard(&"glass", id, x, z, yaw, LevelKit.surface(base.model))
	p.piece = base
	p.settings = { "loot": ids }
	return p

func spawn(id: StringName, x: float, z: float, yaw := 0.0) -> void:
	_point(LevelMarker.Kind.PLAYER_SPAWN, &"spawn", id, spot(id, x, z), yaw)

func jail(id: StringName, x: float, z: float, yaw := 0.0) -> void:
	_point(LevelMarker.Kind.CELL, &"cell", id, spot(id, x, z), yaw)

## Nokta yatağın ayak ucunda, sahibin kalktığı yerdedir; yatak `model` alanındadır.
func owner_bed(bed: Piece) -> void:
	var foot := bed.transform() * Vector3(0, 0, LevelKit.bounds(bed.model).end.z + 0.7)
	_point(LevelMarker.Kind.OWNER_BED, &"owner", bed.room, foot, bed.yaw).piece = bed

## Üsteki durak: bir mobilyanın üstü (masa, tezgâh, raf). Nokta yüzeyin ortasındadır, +Z oyuncunun durduğu yana
## bakar. `size` üstünde boş kalan yerin eni ve derinliğidir; mobilyanın kendisi `model` alanındadır.
func station(tag: StringName, base: Piece, size: Vector2, shelf := 0) -> Point:
	return _station(tag, base, _on_top(base, 0.0, 0.0, shelf), size)

## Duvara dayalı durak (dart tahtası, hatıralar, şapkalar). `at` boş yerin ortası, modelin eksenlerinde;
## `size` eni ve yüksekliğidir.
func wall_station(tag: StringName, base: Piece, at: Vector3, size: Vector2) -> Point:
	return _station(tag, base, base.transform() * at, size)

func _station(tag: StringName, base: Piece, at: Vector3, size: Vector2) -> Point:
	var p := _point(LevelMarker.Kind.STATION, tag, base.room, at, base.yaw)
	p.piece = base
	p.settings = { "size": size }
	return p

func torch(id: StringName, side: Wall, along: float) -> void:
	var p := against(&"props/torch_mounted", id, side, along, TORCH_HEIGHT)
	light(&"torch", p, Vector3(0, 0.5, 0.35))

## Tavandan sarkan avize. Üç kat yüksek odada zinciri uzundur, mumları iki kat yüksektekilerle aynı yerde yanar.
func chandelier(id: StringName, x: float, z: float) -> void:
	var top := _by_id[id].height
	var long := top > CEILING + STOREY
	var p := place(&"props/chandelier_long" if long else &"props/chandelier", id, x, z, 0.0, top - FLOOR_TOP)
	light(&"chandelier", p, Vector3(0, -5.1 if long else -1.1, 0))

func fireplace(id: StringName, side: Wall, along: float) -> Piece:
	var p := against(&"furniture/fireplace", id, side, along)
	light(&"fireplace", p, Vector3(0, 0.6, 0.5))
	return p

## Alevin yeri, modelin kendi eksenlerinde.
func light(tag: StringName, lamp: Piece, flame: Vector3) -> void:
	_point(LevelMarker.Kind.LIGHT, tag, lamp.room, lamp.transform() * flame, lamp.yaw).piece = lamp

## Şatonun arama turu: verilen odaların en açık noktaları, bu sırayla. Mobilyadan sonra çağrılır.
func patrol(ids: Array[StringName]) -> void:
	for id in ids:
		var at := _clearest_spot(_by_id[id])
		_point(LevelMarker.Kind.PATROL, &"patrol", id, at, 0.0)

## Odanın içindeki bir nokta, bölümün eksenlerinde.
func spot(id: StringName, x: float, z: float, y := 0.0) -> Vector3:
	var r := _by_id[id]
	return Vector3(r.rect.position.x + x, r.floor_y() + FLOOR_TOP + y, r.rect.position.y + z)

func area(id: StringName, x: float, z: float, w: float, d: float, h := 3.0) -> AABB:
	return AABB(spot(id, x, z), Vector3(w, h, d))

func _point(kind: LevelMarker.Kind, tag: StringName, id: StringName, pos: Vector3, yaw: float) -> Point:
	var p := Point.new()
	p.kind = kind
	p.tag = tag
	p.room = id
	p.pos = pos
	if kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.TOOL, LevelMarker.Kind.TREASURE, LevelMarker.Kind.SAFE]:
		p.pos.y += LevelMarker.GRIP
	p.yaw = yaw
	p.floor_y = _by_id[id].floor_y() + FLOOR_TOP
	points.append(p)
	return p

func _on_top(base: Piece, offset: float, depth: float, shelf: int) -> Vector3:
	var middle := LevelKit.bounds(base.model).get_center().z
	return base.transform() * Vector3(offset, LevelKit.surface(base.model, shelf), middle + depth)

func _edge_behind(id: StringName, side: Wall, along: float) -> Vector4i:
	var r := _by_id[id]
	var from := Vector2i(r.rect.position / CELL)
	var to := Vector2i(r.rect.end / CELL)
	match side:
		Wall.N: return Vector4i(r.level, 0, from.y, from.x + floori(along / CELL))
		Wall.S: return Vector4i(r.level, 0, to.y, from.x + floori(along / CELL))
		Wall.W: return Vector4i(r.level, 1, from.x, from.y + floori(along / CELL))
	return Vector4i(r.level, 1, to.x, from.y + floori(along / CELL))

func _clearest_spot(r: Room) -> Vector3:
	var boxes: Array[Rect2] = []
	for p in pieces:
		var b := p.box()
		if p.room == r.id and b.position.y < r.floor_y() + 1.9 and b.end.y > r.floor_y() + 0.2:
			boxes.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	for s in stairs:
		if s.room == r.id:
			var b := s.box()
			boxes.append(Rect2(b.position.x, b.position.z, b.size.x, b.size.z))
	var middle := r.rect.get_center()
	var best := middle
	var best_score := -INF
	for c in r.cells:
		for i in 9:
			var p := (Vector2(c) + Vector2((i % 3 + 1) / 4.0, (i / 3 + 1) / 4.0)) * CELL
			var room_edge := minf(minf(p.x - r.rect.position.x, r.rect.end.x - p.x), minf(p.y - r.rect.position.y, r.rect.end.y - p.y))
			var clear := minf(room_edge - WALL, 1.5)
			for b in boxes:
				clear = minf(clear, p.distance_to(p.clamp(b.position, b.end)))
			var score := clear * 4.0 - p.distance_to(middle) * 0.2
			if score > best_score:
				best_score = score
				best = p
	return Vector3(best.x, r.floor_y() + FLOOR_TOP, best.y)

# ---- Görünüş ------------------------------------------------------------------------

## Kenara konacak model; boş kenarda "" döner.
func edge_model(key: Vector4i) -> StringName:
	var edge := edges[key]
	if edge in EDGE_MODELS:
		return EDGE_MODELS[edge]
	if edge in [Edge.OPEN, Edge.FENCE, Edge.ROAD]:
		return &""
	if _busy.has(key):
		return &"structure/wall"
	var sides := edge_rooms(key)
	# Yerin altında dışarısı topraktır: pencere olmaz.
	var outside: bool = key.x >= 0 and (sides[0] == null or sides[1] == null or sides[0].open_sky or sides[1].open_sky)
	var options := facades if outside else inner_walls
	return options[absi(key.x * 7 + key.y * 13 + key.z * 31 + key.w * 17) % options.size()]
