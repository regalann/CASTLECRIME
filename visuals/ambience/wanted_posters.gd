class_name WantedPosters
extends Node3D
## Ekibin "aranıyor" afişleri: bir takımı arabadan inince görülen duvarda, bir takımı nöbetçi odasında. Üstlerinde
## oyuncunun kendi yüzü, şapkası, adı ve o güne kadar çaldıklarıyla büyüyen ödülü (Bounties) durur.
## Yerleri plandan bulunur; önü dolu duvara asılmazlar, çarpışmaları yoktur.

const CELL := LevelLayout.CELL
## Afişin asılabildiği duvarlar ve orada duvarın ortasından uzaklığı (m); çıkıntılı taşlar kâğıdı delmesin.
const WALLS: Dictionary[StringName, float] = { &"wall": 0.345, &"wall_scaffold": 0.36, &"wall_cracked": 0.39, &"wall_arched": 0.15 }
const SIZE := Vector2(0.71, 0.954)    # m
const STEP := 0.78                    # m, yan yana iki afişin ortaları arası
const SIDES: Array[int] = [0, -1, 1, -2, 2]
const HEIGHT := 1.62                  # m, ortasının yerden yüksekliği
const JITTER := Vector2(0.055, 0.05)  # radyan ve m; elle asılmış gibi
const ROOM := 0.75                    # m, önünde boş kalması gereken
const CURL := 0.05                    # m, alt ucunun duvardan kalkması

var _nodes: Array[MultiMeshInstance3D] = []
var _paint := ShaderMaterial.new()
var _shown := ""                      # basılmış olan ekip

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_paint.shader = preload("../materials/poster.gdshader")
	_paint.set_shader_parameter(&"columns", float(Tuning.MAX_PLAYERS))
	for spots in places(layout, theme):
		var node := FlyerMesh.swarm(self, _sheet(), spots.size())
		node.material_override = _paint
		node.visible = false
		for i in spots.size():
			node.multimesh.set_instance_transform(i, spots[i])
		_nodes.append(node)
	EventBus.lobby_changed.connect(_refresh)
	_refresh()

func _notification(what: int) -> void:
	# Haber ağaçta dolaşırken düğüm eklenemez, baskı sonraya kalır.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh.call_deferred()

## Her takım için afişlerin ortaları, asılma sırasıyla; +Z'leri odaya bakar.
static func places(layout: LevelLayout, theme: CastleTheme) -> Array[Array]:
	var taken := _taken(layout, theme)
	var start := Vector3.ZERO
	var spawns := layout.points.filter(func(p: LevelLayout.Point) -> bool: return p.kind == LevelMarker.Kind.PLAYER_SPAWN)
	for p: LevelLayout.Point in spawns:
		start += p.pos / spawns.size()
	var yard := layout.occupant(0, floori(start.x / CELL), floori(start.z / CELL))
	var rows: Array[Array] = [_row(_free(layout, yard, taken), start)]
	for room in layout.rooms:
		if room.id == &"guard":
			rows.append(_row(_free(layout, room, taken), Vector3.INF))
	return rows

## `near` noktasına en yakın, birbirine komşu yerler. INF ise en çok yeri olan duvarın önünden başlar.
static func _row(spots: Array[Transform3D], near: Vector3) -> Array[Transform3D]:
	var most := -1
	for spot in spots if near == Vector3.INF else []:
		var beside := spots.filter(func(other: Transform3D) -> bool: return other.origin.distance_to(spot.origin) < STEP * 2.6).size()
		if beside > most:
			most = beside
			near = spot.origin
	spots.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.distance_to(near) < b.origin.distance_to(near))
	return spots.slice(0, Tuning.MAX_PLAYERS)

static func _free(layout: LevelLayout, room: LevelLayout.Room, taken: Array[AABB]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var walls := layout.wall_boxes(room.id)
	for face in CastleWalls.faces(layout):
		if face.front != room or face.key.x != room.level or not WALLS.has(face.model):
			continue
		for side in SIDES:
			# Kemerli duvarın yalnızca nişi düzdür.
			if face.model == &"wall_arched" and absi(side) > 1:
				continue
			var odd := absi(hash([face.key, side]))
			var tilt := JITTER * Vector2(odd % 100 / 50.0 - 1.0, odd / 100 % 100 / 50.0 - 1.0)
			var spot := face.at * Transform3D(Basis(Vector3.BACK, tilt.x), Vector3(side * STEP, HEIGHT + tilt.y, WALLS[face.model]))
			var needed := spot * AABB(Vector3(-SIZE.x / 2.0, -SIZE.y / 2.0, -0.05), Vector3(SIZE.x, SIZE.y, ROOM))
			var ahead := spot * AABB(Vector3(-SIZE.x / 2.0, 0.0, LevelLayout.WALL), Vector3(SIZE.x, 0.1, 0.1))
			if not taken.any(needed.intersects) and not walls.any(ahead.intersects):
				out.append(spot)
	return out

## Mobilyanın, aynanın, duvardaki ışığın, kolun, rafın, flamanın ve açık kapı kanadının tuttuğu yerler.
static func _taken(layout: LevelLayout, theme: CastleTheme) -> Array[AABB]:
	var out := DoorLeaf.when_open(layout)
	for p in layout.pieces:
		out.append(p.box())
	for stand in Mirrors.stands(layout):
		out.append(stand.box())
	for p in layout.points:
		if p.kind in [LevelMarker.Kind.LIGHT, LevelMarker.Kind.SWITCH, LevelMarker.Kind.LOOT, LevelMarker.Kind.HAZARD]:
			out.append(AABB(p.pos, Vector3.ZERO).grow(0.35))
	var banner := LevelKit.bounds(StringName("props/%s" % theme.banner))
	for spot in WallHangings.banner_spots(layout, banner):
		out.append(spot * banner)
	return out

## Ekip, adlar, şapkalar, ödüller veya dil değiştiyse yeniden basar.
func _refresh() -> void:
	var crew: Array[NetPlayer] = []
	crew.assign(Net.players.values())
	crew.sort_custom(func(a: NetPlayer, b: NetPlayer) -> bool: return a.slot < b.slot)
	var book := get_tree().get_first_node_in_group(Bounties.GROUP) as Bounties
	var worth: Array[int] = []
	var wanted := TranslationServer.get_locale()
	for thief in crew:
		worth.append(book.of(thief.name) if book else Bounties.START)
		wanted += "|%d %d %s %d" % [thief.slot, thief.hat, thief.name, worth[-1]]
	if wanted == _shown:
		return
	_shown = wanted
	for node in _nodes:
		node.multimesh.visible_instance_count = mini(crew.size(), node.multimesh.instance_count)
		for i in node.multimesh.visible_instance_count:
			node.multimesh.set_instance_custom_data(i, Color(crew[i].slot, i / 7.0 + crew[i].slot / 13.0, 0.0))
	if crew.is_empty():
		return
	var sheet := WantedSheet.make(crew, worth)
	sheet.printed.connect(_hang)
	add_child(sheet)

func _hang(picture: ImageTexture) -> void:
	_paint.set_shader_parameter(&"print", picture)
	for node in _nodes:
		node.visible = true

## Üst kenarı duvarda, alt ucu öne kıvrık kâğıt; ortası başlangıçtadır.
static func _sheet() -> ArrayMesh:
	const ROWS := 6
	const COLUMNS := 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in ROWS + 1:
		for column in COLUMNS + 1:
			var at := Vector2(column / float(COLUMNS), row / float(ROWS))
			var lift := CURL * (at.y ** 3.0) * (0.55 + 0.45 * (2.0 * at.x - 1.0) ** 2.0)
			tool.set_uv(at)
			tool.add_vertex(Vector3((at.x - 0.5) * SIZE.x, (0.5 - at.y) * SIZE.y, lift))
	for row in ROWS:
		for column in COLUMNS:
			var a := row * (COLUMNS + 1) + column
			for corner: int in [a, a + 1, a + COLUMNS + 2, a, a + COLUMNS + 2, a + COLUMNS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()
