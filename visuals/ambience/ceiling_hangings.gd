class_name CeilingHangings
extends Node3D
## Tavan kirişlerinden sarkanlar: kurutulan balık, sarımsak, zincir, yıldızlar... Ne olduğu temadadır.
## Çarpışmaları yoktur; devin başı değince yana savrulurlar.

const BEAMS: Array[float] = [-1.5, -0.5, 0.5, 1.5]     # m, kirişlerin hücrenin ortasından uzaklığı
const BEAM := 0.18                    # m, kirişin kalınlığı
const EVERY := 26.0                   # m², bir sıra
const MOST := 4                       # odada, en çok kaç sıra
const CROWD := 12                     # odada, en çok kaç tane
const TRIES := 40                     # odaya hiçbiri sığmadıysa kaç kirişe daha bakılır
const ROW := Vector2i(2, 4)           # bir kirişte yan yana
const GAP := 0.45                     # m, yan yana ikisinin arası
const NEXT := 2.6                     # m, aynı sıradaki ikisi en çok bu kadar ayrıdır
const SIZE := Vector2(1.0, 1.25)
const ROOM := Vector3(0.45, 0.1, 0.45) # m, çevresinde boş kalan pay
const FROM_DOOR := 1.4                # m
const IN_FRONT := 0.9                 # m, saklanılan perdenin kornişinin önünde boş kalan
const PLAYERS := 5
const SEED := 17

var _paint := ShaderMaterial.new()

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	_paint.shader = preload("hanging.gdshader")
	var rooms := rooms_by_kind(layout, theme)
	for kind: CastleTheme.Hanging in rooms:
		var mesh := HangingMesh.build(kind)
		var spots := places(layout, random, mesh.get_aabb().size.z, rooms[kind])
		if spots.is_empty():
			continue
		LowPoly.wear(_paint, mesh)
		for row in rows(spots):
			var node := FlyerMesh.swarm(self, mesh, row.size())
			for i in row.size():
				node.multimesh.set_instance_transform(i, row[i])
				node.multimesh.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), 0.0))
				node.multimesh.set_instance_color(i, Color.WHITE)
			node.extra_cull_margin = 1.0     # savrulan, mesh'inin dışına çıkar
			node.material_override = _paint

func _process(_delta: float) -> void:
	_paint.set_shader_parameter(&"players", heads(get_tree()))

## Oyuncuların ayağının yeri (xyz) ve boyu (w); gölgelendirici başı değen sarkanı yana iter.
static func heads(tree: SceneTree) -> PackedVector4Array:
	var out := PackedVector4Array()
	for who: Node3D in tree.get_nodes_in_group(&"players"):
		var at := who.global_position
		out.append(Vector4(at.x, at.y, at.z, who.get(&"body_height") if &"body_height" in who else Tuning.HEIGHT_BASE))
	while out.size() < PLAYERS:
		out.append(Vector4(0.0, -100.0, 0.0, 0.0))
	return out.slice(0, PLAYERS)

## Hangi odanın kirişinden ne sarkacağı.
static func rooms_by_kind(layout: LevelLayout, theme: CastleTheme) -> Dictionary[CastleTheme.Hanging, Array]:
	var out: Dictionary[CastleTheme.Hanging, Array] = {}
	for room in layout.rooms:
		if room.open_sky or room.dead_end or room.id in Treasury.ROOMS or RoomSets.has_busy_ceiling(room, theme):
			continue
		var kind := RoomSets.hanging_of(room, theme)
		if not out.has(kind):
			out[kind] = []
		out[kind].append(room)
	return out

## `long`: bir sarkanın kiriş boyunca tuttuğu yer (m).
static func places(layout: LevelLayout, random: RandomNumberGenerator, long: float, rooms: Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var full := taken(layout) + Doorcases.views(layout) + HidingLooks.pelmets(layout, IN_FRONT)
	for room: LevelLayout.Room in rooms:
		var top := room.level + roundi(room.height / LevelLayout.STOREY) - 1
		var before := out.size()
		var count := clampi(roundi(room.rect.get_area() / EVERY), 1, MOST)
		for i in count + TRIES:
			if i >= count and out.size() > before:
				break
			var cell := room.cells[random.randi() % room.cells.size()]
			var at := Vector3(cell.x + 0.5, top, cell.y + 0.5) * Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)
			at += Vector3(BEAMS[random.randi() % BEAMS.size()], LevelLayout.CEILING - BEAM, random.randf_range(-1.6, 1.6))
			for k in random.randi_range(ROW.x, ROW.y):
				if out.size() - before < CROWD and _is_free(layout, room, at, long, full) and not out.any(func(other: Transform3D) -> bool: return other.origin.distance_to(at) < long + GAP * 0.8):
					out.append(Transform3D(Basis.from_scale(Vector3.ONE * random.randf_range(SIZE.x, SIZE.y)), at))
				at.z += long + GAP * random.randf_range(1.0, 1.6)
	return out

## Bir kirişte yan yana sarkanlar bir arada çizilir; bakılmayan odadakiler çizilmez.
static func rows(spots: Array[Transform3D]) -> Array[Array]:
	var out: Array[Array] = []
	for spot in spots:
		if out.is_empty() or (out[-1][-1] as Transform3D).origin.distance_to(spot.origin) > NEXT:
			out.append([])
		out[-1].append(spot)
	return out

## Mobilyanın, merdivenin, avizenin, rafa konan eşyanın ve kolun tuttuğu yerler.
static func taken(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for p in layout.pieces:
		out.append(p.box())
	for s in layout.stairs:
		out.append(s.box().grow(0.8))
	for p in layout.points:
		if p.kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.SWITCH, LevelMarker.Kind.LIGHT, LevelMarker.Kind.HAZARD]:
			out.append(AABB(p.pos, Vector3.ZERO).grow(0.9))
	return out

## Odanın o karesinin üstünde kendi tavanı var mı? İki katlı odada tavan boşluğun üstündekidir; boşluk avluya açılıyorsa
## üstü gökyüzüdür.
static func has_roof(layout: LevelLayout, room: LevelLayout.Room, cell: Vector2i) -> bool:
	var top := Vector3i(room.level + roundi(room.height / LevelLayout.STOREY) - 1, cell.x, cell.y)
	return top.x == room.level or room.voids.has(top) and not layout.opens_to_sky(top)

static func _is_free(layout: LevelLayout, room: LevelLayout.Room, at: Vector3, long: float, full: Array[AABB]) -> bool:
	var cell := Vector2i(floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))
	if not FloorRugs.is_floor(layout, room, Rect2(at.x, at.z, 0.0, 0.0).grow(0.6 + long / 2.0)):
		return false
	if not has_roof(layout, room, cell):
		return false
	var deep := HangingMesh.LONGEST * SIZE.y
	var reach := AABB(at - Vector3(ROOM.x, deep + ROOM.y, ROOM.z + long / 2.0), Vector3(ROOM.x * 2.0, deep + ROOM.y, ROOM.z * 2.0 + long))
	return not full.any(reach.intersects) and not DoorLeaf.sweeps(layout, reach) \
			and not layout.openings.any(func(o: LevelLayout.Opening) -> bool: return Vector2(o.pos.x - at.x, o.pos.z - at.z).length() < FROM_DOOR)
