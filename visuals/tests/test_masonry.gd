extends TestCase
## Sıvanın altından çıkan taşlar: her biri örgünün bir gözüne oturur, ikisi aynı göze geçemez, kapı ve direğin üstüne binmez.
## Duvarı kesen, birleştiren ve uzaktaki hâlini takan her betik taşın gözünü de taşır.

const WALLS: Array[String] = ["wall", "wall_arched", "wall_archedwindow_gated", "wall_archedwindow_open", "wall_cracked", "wall_crawl", "wall_doorway",
	"wall_gap", "wall_scaffold", "wall_window_open", "wall_window_open_scaffold"]
const FIXED := 8.0        # room_wall.gdshaderinc, masonry.py
const DEEPEST := 0.33     # m, duvarın ortasından; afişler, sancaklar ve raflar bunun önüne asılır

class Stone:
	var home: Vector2
	var front: bool
	var box: AABB
	var still: bool
	func reach() -> Rect2:
		return Rect2(home - RoomWalls.BRICK / 2.0, RoomWalls.BRICK) if still else RoomWalls.reach(home)

func _mesh(name_: String) -> Mesh:
	return LowPoly.model(StringName("structure/" + name_))

## Modelin öne taşan taşları ve geri kalan köşeleri.
func _stones(mesh: Mesh, rest: PackedVector3Array = PackedVector3Array()) -> Array[Stone]:
	var found: Dictionary[Vector3, Stone] = {}
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var homes: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for i in points.size():
		if homes.is_empty() or homes[i].y < 0.1:
			rest.append(points[i])
			continue
		var key := Vector3(homes[i].x, homes[i].y, signf(points[i].z)).snappedf(0.02)
		if not found.has(key):
			var stone := Stone.new()
			stone.still = homes[i].y > FIXED * 0.5
			stone.home = homes[i] - Vector2(0.0, FIXED if stone.still else 0.0)
			stone.front = points[i].z > 0.0
			stone.box = AABB(points[i], Vector3.ZERO)
			found[key] = stone
		found[key].box = found[key].box.expand(points[i])
	var out: Array[Stone] = []
	out.assign(found.values())
	return out

func test_the_grid_is_the_same_everywhere() -> void:
	var shader := FileAccess.get_file_as_string("res://visuals/materials/room_wall.gdshaderinc")
	var tool := FileAccess.get_file_as_string("res://assets/_build/masonry.py")
	check("gölgelendiricinin gözü başka boyda", "BRICK = vec2(4.0 / 7.0, 1.0 / 3.0)" in shader and RoomWalls.BRICK.is_equal_approx(Vector2(4.0 / 7.0, 1.0 / 3.0)))
	check("sabit taşın işareti başka", "FIXED = %.1f" % FIXED in shader)
	if tool:   # oyunun paketine girmez
		check("masonry.py'nin gözü başka boyda", "WIDE, TALL = 4 / 7, 1 / 3" in tool and "FIXED = %.1f" % FIXED in tool)

func test_every_stone_sits_in_its_cell() -> void:
	for name_ in WALLS:
		var stones := _stones(_mesh(name_))
		check("%s: taşı az: %d" % [name_, stones.size()], stones.size() >= 10)
		for stone in stones:
			var cell := stone.home / RoomWalls.BRICK + Vector2(2.0 / RoomWalls.BRICK.x + 0.5 * fposmod(floorf(stone.home.y / RoomWalls.BRICK.y), 2.0), 0.0)
			check("%s: taş gözün ortasında değil: %s" % [name_, stone.home], absf(fposmod(cell.x, 1.0) - 0.5) < 0.01 and absf(fposmod(cell.y, 1.0) - 0.5) < 0.01)
			var flat := Rect2(Vector2(stone.box.position.x, stone.box.position.y), Vector2(stone.box.size.x, stone.box.size.y))
			check("%s: taş gözünden taşıyor: %s" % [name_, flat], Rect2(stone.home - RoomWalls.BRICK / 2.0, RoomWalls.BRICK).grow(-0.008).encloses(flat))
			var deep := maxf(absf(stone.box.position.z), absf(stone.box.end.z))
			check("%s: taş duvardan çok çıkıyor: %.3f" % [name_, deep], deep < DEEPEST)

## Gölgelendirici taşı `reach`in içindeki gözlerden birine geçirir.
func test_no_two_stones_can_meet() -> void:
	for name_ in WALLS:
		var rest := PackedVector3Array()
		var stones := _stones(_mesh(name_), rest)
		for i in stones.size():
			var own := stones[i].reach().grow(-0.01)
			check("%s: taş komşu panele geçebilir: %s" % [name_, own], own.position.x > -2.0 and own.end.x < 2.0)
			for k in i:
				check("%s: iki taş aynı göze geçebilir: %s, %s" % [name_, stones[i].home, stones[k].home], stones[i].front != stones[k].front or not own.intersects(stones[k].reach().grow(-0.01)))
			for at in rest:
				if absf(at.z) > 0.262 and (at.z > 0.0) == stones[i].front and own.has_point(Vector2(at.x, at.y)):
					check("%s: taşın geçebileceği yerde başka bir parça var: %s" % [name_, at], false)
					break

## Dipteki ve tepedeki kuşak: gölgelendirici köşesini ve çentiğini bu ölçülerde arar, ahşap odada çentiği doldurur.
func test_the_bands_are_where_the_shader_looks() -> void:
	var shader := FileAccess.get_file_as_string("res://visuals/materials/room_wall.gdshaderinc")
	check("gölgelendiricinin kuşağı başka yerde", "NOSE = vec2(0.25, 3.45)" in shader)
	for name_ in WALLS:
		var rest := PackedVector3Array()
		_stones(_mesh(name_), rest)
		var low := 0.0
		var high := 4.0
		var notches := 0
		for at in rest:
			if at.y > 0.52 and at.y < 3.2:
				continue
			if absf(at.x) > 1.98 and absf(absf(at.z) - 0.5) < 0.002:   # parçanın ucunda; ortada moloz olabilir
				low = maxf(low, at.y) if at.y < 2.0 else low
				high = minf(high, at.y) if at.y > 2.0 else high
			elif absf(absf(at.z) - 0.43) < 0.012 and absf(absf(at.x) - 1.0) < 0.02:
				notches += 1
				check("%s: çentiğin köşesi başka yerde: %s" % [name_, at], [0.0, 0.32, 3.38, 4.0].any(func(y: float) -> bool: return absf(at.y - y) < 0.02))
		near("%s: dipteki kuşağın köşesi" % name_, low, 0.25, 0.005)
		near("%s: tepedeki kuşağın köşesi" % name_, high, 3.45, 0.005)
		check("%s: çentiği yok" % name_, notches > 0)

func test_a_notched_wall_keeps_its_stones() -> void:
	var whole := _mesh("wall")
	var cut := WallNotches.carved(whole, AABB(Vector3(-3.0, 3.79, -1.0), Vector3(6.0, 1.0, 2.0)))
	equal("taş sayısı", _stones(cut).size(), _stones(whole).size())

## Kamyonetin deldiği duvar: kalan taşlar aynı örgüde durur, deliğin üstüne gelebilecek olanlar dökülmüştür.
func test_the_broken_wall_keeps_the_bond() -> void:
	var wall := BrokenWall.new()
	add_child(wall)
	var heights: Array[float] = [1.85, 0.9, 2.4]
	wall.setup(CastleThemes.for_day(1), Vector2(-6.3, 5.7), heights)
	near("örgü sağlam duvarınkiyle aynı yerden başlamıyor", fposmod(wall._broken.position.x - wall._whole.get_child(0).position.x, LevelLayout.CELL), 0.0, 0.001)
	var opening := BrokenWall._jagged(BrokenWall.hole(heights))
	var stones := _stones(wall._broken.mesh)
	check("delinen duvarda taş kalmadı", stones.size() > 20)
	for stone in stones:
		var panel := floorf((stone.home.x + 2.0) / 4.0) * 4.0
		var reach := RoomWalls.reach(stone.home - Vector2(panel, 0.0))
		check("taş gözünden kaymış: %s" % stone.home, reach.grow(0.01).has_point(Vector2(stone.box.get_center().x - panel, stone.box.get_center().y)))
		reach.position.x += panel + wall._broken.position.x
		var corners := PackedVector2Array([reach.position, Vector2(reach.end.x, reach.position.y), reach.end, Vector2(reach.position.x, reach.end.y)])
		check("taş deliğin üstüne geçebilir: %s" % reach, Geometry2D.intersect_polygons(opening, corners).is_empty())
