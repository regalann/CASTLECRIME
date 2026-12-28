class_name CeilingHangings
extends Node3D
## Tavan kirişlerinden sarkanlar: kurutulan balık, sarımsak, zincir, yıldızlar... Ne olduğu temadadır.
## Çarpışmaları yoktur; devin başı değince yana savrulurlar.

const BEAMS: Array[float] = [-1.5, -0.5, 0.5, 1.5]     # m, kirişlerin hücrenin ortasından uzaklığı
const BEAM := 0.18                    # m, kirişin kalınlığı
const EVERY := 26.0                   # m², bir sıra
const MOST := 4                       # odada, en çok kaç sıra
const ROW := Vector2i(2, 4)           # bir kirişte yan yana
const GAP := 0.45                     # m, yan yana ikisinin arası
const SIZE := Vector2(1.0, 1.25)
const ROOM := Vector3(0.45, 0.1, 0.45) # m, çevresinde boş kalan pay
const FROM_DOOR := 1.4                # m
const PLAYERS := 5
const SEED := 17

var _paint := ShaderMaterial.new()

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var mesh := HangingMesh.build(theme.hanging)
	var spots := places(layout, random, mesh.get_aabb().size.z)
	var node := FlyerMesh.swarm(self, mesh, spots.size())
	for i in spots.size():
		node.multimesh.set_instance_transform(i, spots[i])
		node.multimesh.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), 0.0))
		node.multimesh.set_instance_color(i, Color.WHITE)
	_paint.shader = preload("hanging.gdshader")
	node.extra_cull_margin = 1.0     # savrulan, mesh'inin dışına çıkar
	node.material_override = _paint

func _process(_delta: float) -> void:
	var players := PackedVector4Array()
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		var at := who.global_position
		players.append(Vector4(at.x, at.y, at.z, who.get(&"body_height") if &"body_height" in who else Tuning.HEIGHT_BASE))
	while players.size() < PLAYERS:
		players.append(Vector4(0.0, -100.0, 0.0, 0.0))
	_paint.set_shader_parameter(&"players", players.slice(0, PLAYERS))

## `long`: bir sarkanın kiriş boyunca tuttuğu yer (m).
static func places(layout: LevelLayout, random: RandomNumberGenerator, long: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var full := _taken(layout)
	for room in layout.rooms:
		if room.open_sky or room.dead_end or room.id in Treasury.ROOMS:
			continue
		var top := room.level + roundi(room.height / LevelLayout.STOREY) - 1
		for i in clampi(roundi(room.rect.get_area() / EVERY), 1, MOST):
			var cell := room.cells[random.randi() % room.cells.size()]
			var at := Vector3(cell.x + 0.5, top, cell.y + 0.5) * Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)
			at += Vector3(BEAMS[random.randi() % BEAMS.size()], LevelLayout.CEILING - BEAM, random.randf_range(-1.6, 1.6))
			for k in random.randi_range(ROW.x, ROW.y):
				if _is_free(layout, room, top, at, long, full) and not out.any(func(other: Transform3D) -> bool: return other.origin.distance_to(at) < long + GAP * 0.8):
					out.append(Transform3D(Basis.from_scale(Vector3.ONE * random.randf_range(SIZE.x, SIZE.y)), at))
				at.z += long + GAP * random.randf_range(1.0, 1.6)
	return out

## Mobilyanın, merdivenin, avizenin, rafa konan eşyanın ve kolun tuttuğu yerler.
static func _taken(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for p in layout.pieces:
		out.append(p.box())
	for s in layout.stairs:
		out.append(s.box().grow(0.8))
	for p in layout.points:
		if p.kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.SWITCH, LevelMarker.Kind.LIGHT, LevelMarker.Kind.HAZARD]:
			out.append(AABB(p.pos, Vector3.ZERO).grow(0.9))
	return out

static func _is_free(layout: LevelLayout, room: LevelLayout.Room, top: int, at: Vector3, long: float, full: Array[AABB]) -> bool:
	var cell := Vector2i(floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))
	if not FloorRugs.is_floor(layout, room, Rect2(at.x, at.z, 0.0, 0.0).grow(0.6 + long / 2.0)):
		return false
	if top > room.level and not room.voids.has(Vector3i(top, cell.x, cell.y)):
		return false
	var deep := HangingMesh.LONGEST * SIZE.y
	var reach := AABB(at - Vector3(ROOM.x, deep + ROOM.y, ROOM.z + long / 2.0), Vector3(ROOM.x * 2.0, deep + ROOM.y, ROOM.z * 2.0 + long))
	return not full.any(reach.intersects) \
			and not layout.openings.any(func(o: LevelLayout.Opening) -> bool: return Vector2(o.pos.x - at.x, o.pos.z - at.z).length() < FROM_DOOR)
