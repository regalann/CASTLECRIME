class_name RoomFloors
extends RefCounted
## Her döşemenin ve tavanın ayrıntısı: tahtanın damarı ve çivisi, taşın çatlağı, mutfağın çinisi, bodrumun yosunu, duvar dibinin tozu.
## Hepsini gölgelendirici çizer (`room_floor.gdshaderinc`); burası parçaya odasının kaplamasını ve hangi yanında duvar
## olduğunu söyler. Duvarla aynı kaplamayı ve boyayı kullanır (`RoomWalls`).

const E := LevelLayout.Edge
const SIZE := Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)
const LAWN := 5
const CEILING := 6
const PLAIN := preload("castle_floor.gdshader")
## Kendi gölgelendiricisi olanlar.
const SHADERS: Dictionary[int, Shader] = {LAWN: preload("castle_lawn.gdshader"), CEILING: preload("castle_ceiling.gdshader")}
## Sırası gölgelendiricidekiyle aynıdır.
const BEDS: Dictionary[StringName, int] = {
	LevelLayout.WOOD: 1, LevelLayout.DARK_WOOD: 1, LevelLayout.TILE: 2, LevelLayout.DIRT: 3, &"structure/stairs_4m": 4,
	LevelLayout.GRASS: LAWN, &"structure/ceiling_wood_large": CEILING,
}
## Toprak modelinin üstündeki taşlar: karenin ortasından (x, z), yarıçapları. Sırası gölgelendiricideki `ROCKS` ile aynıdır.
const STONES: Array[Vector3] = [
	Vector3(1.07, -1.29, 0.22), Vector3(-1.4, -0.85, 0.24), Vector3(0.44, 0.4, 0.09), Vector3(-1.0, -1.32, 0.17),
	Vector3(1.29, 1.55, 0.1), Vector3(1.1, 1.23, 0.18), Vector3(0.75, -1.17, 0.1), Vector3(-0.83, 1.25, 0.1),
]
const GROUPS: Array[NodePath] = [^"Floors", ^"Stairs", ^"Ceilings"]
## Dibinde toz birikmeyen kenarlar: içinden geçilir ya da duvar değildir.
const CLEAR: Array[LevelLayout.Edge] = [E.OPEN, E.RAIL, E.FENCE, E.ROAD, E.WIDE, E.BARS, E.CELL]
## Karenin kenarları (-x, +x, -z, +z) ve köşeleri; sırası gölgelendiricidekiyle aynıdır.
const SIDES: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const CORNERS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]

## Boyanan parça sayısını döndürür. `CastlePaint.apply`dan sonra çağrılır.
static func apply(castle: Node3D, layout: LevelLayout, theme: CastleTheme) -> int:
	var tones := RoomWalls.paints(layout, theme)
	var coats: Dictionary[String, ShaderMaterial] = {}
	var count := 0
	for group in GROUPS:
		for piece: Node3D in castle.get_node(group).get_children():
			var cell := Vector3i((piece.position / SIZE + Vector3.UP * 0.02).floor())
			var room := layout.occupant(cell.y, cell.x, cell.z)
			if room:
				count += _lay(piece, RoomWalls.coat_of(room), rim_of(layout, cell.y, Vector2i(cell.x, cell.z)), tones[room.id], coats, theme)
	for coat: ShaderMaterial in coats.values():
		if coat.shader == SHADERS[LAWN]:
			TrailMap.of(layout).wear(coat)
	return count

## Toprağın, üstünde eşya duran ya da bir şey serili olan taşları gömülür ki içlerinden çıkmasın. `laid`: serilenlerin
## kutuları (`FloorWorks.boxes`). Gömülen taş sayısını döndürür.
static func clear_ground(castle: Node3D, layout: LevelLayout, laid: Array[AABB]) -> int:
	var full := laid.duplicate()
	for p in layout.pieces:
		if layout.room_by_id(p.room).floor_model == LevelLayout.DIRT:
			full.append(p.box())
	for s in layout.stairs:
		full.append(s.box())
	var count := 0
	for piece: Node3D in castle.get_node(^"Floors").get_children():
		if PieceLooks.name_of(piece) != LevelLayout.DIRT:
			continue
		var sunk := 0
		for i in STONES.size():
			if is_covered(piece.position + Vector3(STONES[i].x, LevelLayout.FLOOR_TOP, STONES[i].y), STONES[i].z, full):
				sunk |= 1 << i
				count += 1
		for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			mesh.set_instance_shader_parameter(&"sunk", sunk)
	return count

## `at` noktasındaki `reach` yarıçaplı taşa kutulardan biri değiyor mu?
static func is_covered(at: Vector3, reach: float, full: Array[AABB]) -> bool:
	return full.any(func(box: AABB) -> bool:
		if box.position.y > at.y + 0.06 or box.end.y < at.y:
			return false
		var near := at.clamp(box.position, box.end)
		return Vector2(near.x - at.x, near.z - at.z).length() < reach)

## Planı olmayan sahnenin (film) döşemesi: hepsi aynı kaplamayı giyer.
static func apply_plain(root: Node, coat: RoomWalls.Coat, theme: CastleTheme) -> void:
	var coats: Dictionary[String, ShaderMaterial] = {}
	for piece in root.get_children():
		_lay(piece, coat, 0, theme.stone, coats, theme)

static func _lay(piece: Node, coat: RoomWalls.Coat, rim: int, paint: Color, coats: Dictionary[String, ShaderMaterial], theme: CastleTheme) -> int:
	var bed: int = BEDS.get(PieceLooks.name_of(piece), 0)
	var count := 0
	if bed == 0:
		return count
	for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		var plain := mesh.get_surface_override_material(0) as ShaderMaterial
		if plain == null:
			continue
		var shader: Shader = SHADERS.get(bed, PLAIN)
		var key := "%d %d" % [plain.get_instance_id(), shader.get_instance_id()]
		if not coats.has(key):
			coats[key] = _material(plain, theme, shader)
		mesh.set_surface_override_material(0, coats[key])
		mesh.set_instance_shader_parameter(&"laid", Vector2i(bed, coat))
		mesh.set_instance_shader_parameter(&"rim", rim)
		mesh.set_instance_shader_parameter(&"paint", paint)
		count += 1
	return count

## Karenin duvarlı kenarları ve köşeleri, ikili sayı olarak. Köşe, duvarı yalnızca komşu karedeyse sayılır.
static func rim_of(layout: LevelLayout, level: int, cell: Vector2i) -> int:
	var rim := 0
	for i in 4:
		if _is_walled(layout, level, cell, SIDES[i]):
			rim |= 1 << i
	for i in 4:
		var x := Vector2i(CORNERS[i].x, 0)
		var z := Vector2i(0, CORNERS[i].y)
		if _is_walled(layout, level, cell, x) or _is_walled(layout, level, cell, z):
			continue
		if _is_walled(layout, level, cell + x, z) or _is_walled(layout, level, cell + z, x):
			rim |= 16 << i
	return rim

static func _is_walled(layout: LevelLayout, level: int, cell: Vector2i, way: Vector2i) -> bool:
	var key := Vector4i(level, 1, cell.x + maxi(way.x, 0), cell.y) if way.x != 0 else Vector4i(level, 0, cell.y + maxi(way.y, 0), cell.x)
	return layout.edges.get(key, E.OPEN) not in CLEAR

static func _material(plain: ShaderMaterial, theme: CastleTheme, shader: Shader) -> ShaderMaterial:
	var m := plain.duplicate() as ShaderMaterial
	m.shader = shader
	if shader == SHADERS[LAWN]:
		m.set_shader_parameter(&"soil", YardMeadow.soil(theme))
		m.set_shader_parameter(&"buds", Color(theme.petals[0], 1.0 if theme.bloom in YardMeadow.FLOWERS else 0.0))
		return m
	m.set_shader_parameter(&"thread", theme.thread)
	m.set_shader_parameter(&"carpet", theme.rug if theme.rug.a > 0.0 else theme.cloth)
	m.set_shader_parameter(&"growth", RoomWalls.FROST if theme.cold else RoomWalls.MOSS)
	if shader == SHADERS[CEILING] and theme.door != &"":
		m.set_shader_parameter(&"folk", load("res://visuals/materials/beams/%s.png" % theme.door))
		m.set_shader_parameter(&"accent", theme.petals[0])
	return m
