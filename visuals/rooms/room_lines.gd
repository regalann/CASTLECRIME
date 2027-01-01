class_name RoomLines
extends Node3D
## Tavanın altında duvardan duvara gerilen ipler: çamaşırhanede çamaşır, saunada havlu, tren odasında bayrak,
## şekerlemecide şeker, müzik odasında nota. Hangi odaya ne geleceği `RoomSets` içindedir. Çarpışmaları yoktur;
## avizeye, rafa, eşyaya ve merdivene değmezler, altlarından uzamamış oyuncu rahat geçer.

const HIGH := 3.32             # m, ipin duvara bağlandığı yer
const LOW := 1.05              # m, dizilenlerin ipin ucundan en çok indiği
const HALF := 0.35             # m, ipin iki yanında boş kalan
const IN_WALL := 0.26          # m, ipin ucunun duvarın ortasından uzaklığı
const LENGTH := Vector2(3.0, 12.5)
const FROM_SIDE := 1.5         # m, ipe koşut duvardan
const APART := 1.7             # m, yan yana iki ipin arası
const EVERY := 20.0            # m², bir ip
const MOST := 3
const SOLID: Array[LevelLayout.Edge] = [LevelLayout.Edge.WALL, LevelLayout.Edge.DOOR, LevelLayout.Edge.CRAWL, LevelLayout.Edge.GAP]
const BULB_GLOW := 1.5
const OWN_COLORS: Array[RoomSets.Line] = [RoomSets.Line.SWEETS, RoomSets.Line.BULBS]  # şatonun rengini giymezler

class Cord:
	var room: LevelLayout.Room
	var from: Vector3
	var to: Vector3

var _paints: Array[ShaderMaterial] = []

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var cords := places(layout, theme)
	var random := RandomNumberGenerator.new()
	random.seed = RoomLineMesh.SEED
	for room in layout.rooms:
		var own := cords.filter(func(c: Cord) -> bool: return c.room == room)
		if own.is_empty():
			continue
		var kind := RoomSets.line_of(room, theme)
		var paint := ShaderMaterial.new()
		paint.shader = preload("../ambience/hanging.gdshader")
		WallPegsMesh.dye(paint, theme)
		paint.set_shader_parameter(&"dyes", kind not in OWN_COLORS)
		paint.set_shader_parameter(&"glow", BULB_GLOW if kind == RoomSets.Line.BULBS else 0.0)
		_paints.append(paint)
		var group := Node3D.new()
		group.name = room.id
		add_child(group)
		var things := RoomLineMesh.lay(kind, own)
		for thing in things:
			var mesh := RoomLineMesh.build(thing)
			LowPoly.wear(paint, mesh)
			var still := thing in [RoomLineMesh.ROPE, RoomLineMesh.END]
			var odd: Array[Color] = []
			for spot in things[thing]:
				odd.append(Color(random.randf(), random.randf(), random.randf(), 0.0))
			var node := LowPoly.many(mesh, things[thing], mesh.surface_get_material(0) if still else paint, odd)
			node.extra_cull_margin = 0.6
			group.add_child(node)

func _process(_delta: float) -> void:
	if _paints.is_empty():
		return
	var players := CeilingHangings.heads(get_tree())
	for paint in _paints:
		paint.set_shader_parameter(&"players", players)

static func places(layout: LevelLayout, theme: CastleTheme) -> Array[Cord]:
	var out: Array[Cord] = []
	var full := CeilingHangings.taken(layout) + Doorcases.views(layout)
	for room in layout.rooms:
		if RoomSets.line_of(room, theme) == RoomSets.Line.NONE:
			continue
		var short := 0 if room.rect.size.x <= room.rect.size.y else 1
		var found: Array[Cord] = []
		for axis: int in [short, 1 - short]:
			if found.is_empty():
				found = _across(layout, room, axis, full)
		var count := mini(clampi(roundi(room.rect.get_area() / EVERY), 1, MOST), found.size())
		for i in count:
			out.append(found[floori((i + 0.5) * found.size() / count)])
	return out

## Odayı `axis` (0: x, 1: z) boyunca geçen, birbirinden aralıklı ve önü boş bütün ipler.
static func _across(layout: LevelLayout, room: LevelLayout.Room, axis: int, full: Array[AABB]) -> Array[Cord]:
	var out: Array[Cord] = []
	var side := 1 - axis
	var at := room.rect.position[side] + FROM_SIDE
	while at < room.rect.end[side] - FROM_SIDE + 0.01:
		var cord := _cord(layout, room, axis, at)
		if cord and not full.any(_reach(cord).intersects):
			out.append(cord)
			at += APART
		else:
			at += 0.25
	return out

## İpin ve dizilenlerin yeri. Uçları duvardadır: duvarın arkasındaki odanın lambasına, rafına bakılmaz.
static func _reach(cord: Cord) -> AABB:
	var box := AABB(cord.from, cord.to - cord.from)
	var beside := Vector3(0, 0, HALF) if box.size.x > box.size.z else Vector3(HALF, 0, 0)
	return AABB(box.position - beside - Vector3(0, LOW, 0), box.size + beside * 2.0 + Vector3(0, LOW + 0.1, 0))

## `axis` boyunca, öteki eksende `at` metrede iki duvar arasına gerilen ip; iki ucu sağlam duvar değilse null.
static func _cord(layout: LevelLayout, room: LevelLayout.Room, axis: int, at: float) -> Cord:
	var row := floori(at / LevelLayout.CELL)
	var line: Array[int] = []
	for cell in room.cells:
		if cell[1 - axis] == row:
			line.append(cell[axis])
	line.sort()
	if line.is_empty() or line[-1] - line[0] != line.size() - 1:
		return null
	var off := absf(at / LevelLayout.CELL - row - 0.5) * LevelLayout.CELL
	for border: int in [line[0], line[-1] + 1]:
		var key := Vector4i(room.level, 1 - axis, border, row)
		if layout.edges.get(key, LevelLayout.Edge.OPEN) not in SOLID or ("window" in String(layout.edge_model(key)) and off < 1.3):
			return null
	var length := line.size() * LevelLayout.CELL
	if length < LENGTH.x or length > LENGTH.y:
		return null
	var cord := Cord.new()
	cord.room = room
	var y := room.floor_y() + HIGH
	var ends := Vector2(line[0] * LevelLayout.CELL + IN_WALL, (line[-1] + 1) * LevelLayout.CELL - IN_WALL)
	cord.from = Vector3(ends.x, y, at) if axis == 0 else Vector3(at, y, ends.x)
	cord.to = Vector3(ends.y, y, at) if axis == 0 else Vector3(at, y, ends.y)
	return cord
