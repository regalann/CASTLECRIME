class_name CastleWalls
extends RefCounted
## Şato planındaki duvarların yüzleri ve ışığın önünün açık olup olmadığı. Sahneye değil plana bakar,
## bu yüzden şato kurulur kurulmaz sorulabilir. Bütün konumlar şatonun kendi eksenlerindedir.

const E := LevelLayout.Edge
## Duvar olmayan, üstünden ışık geçen kenarlar.
const SEE_THROUGH: Array[LevelLayout.Edge] = [E.OPEN, E.RAIL]
const STEP := 0.2      # m, ışının adımı

## Bir duvar parçasının tek yüzü.
class Face:
	var key: Vector4i
	## Yüzün baktığı oda ve arkasındaki oda; şatonun dışı null'dır.
	var front: LevelLayout.Room
	var back: LevelLayout.Room
	## Modelin adı, klasörü olmadan.
	var model: StringName
	## Duvarın dibinin ortası; +Z'si yüzün baktığı yön.
	var at: Transform3D
	## Yüzün önündeki kare (x, z).
	var cell: Vector2i

static func is_outdoors(room: LevelLayout.Room) -> bool:
	return room == null or room.open_sky

## Duvar olan bütün kenarların iki yüzü. Korkuluk ve çit alçaktır, duvar sayılmaz.
static func faces(layout: LevelLayout) -> Array[Face]:
	var out: Array[Face] = []
	for key in layout.edges:
		if layout.edges[key] in SEE_THROUGH:
			continue
		var model := String(layout.edge_model(key)).get_file()
		var rooms := layout.edge_rooms(key)
		for side in 2:
			var face := Face.new()
			face.key = key
			face.front = rooms[side]
			face.back = rooms[1 - side]
			face.model = model
			face.cell = layout.edge_cells(key)[side]
			face.at = facing(layout, key, side)
			out.append(face)
	return out

## Kenarın ortası; +Z'si `side` (0 veya 1) yanındaki kareye bakar.
static func facing(layout: LevelLayout, key: Vector4i, side: int) -> Transform3D:
	var yaw := 180.0 * (1 - side) if key.y == 0 else 180.0 * side - 90.0
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), layout.edge_position(key))

## Bu katın bu karesinden aşağısı görünüyor mu: altta oda veya avlu var, arada döşeme ya da tavan yok.
static func is_over_void(layout: LevelLayout, level: int, cell: Vector2i) -> bool:
	return layout.occupant(level - 1, cell.x, cell.y) != null and not _is_covered(layout, level, cell)

## Karenin altındaki oda bu katta kapanıyor mu: üstünde döşeme veya kendi tavanı var.
static func _is_covered(layout: LevelLayout, level: int, cell: Vector2i) -> bool:
	var below := layout.occupant(level - 1, cell.x, cell.y)
	return layout.has_floor(level, cell.x, cell.y) or (not is_outdoors(below) and layout.occupant(level, cell.x, cell.y) != below)

## `from` noktasından `way` yönünde duvara, tavana veya zemine kadar olan yol (m), en çok `reach`.
static func clear_path(layout: LevelLayout, from: Vector3, way: Vector3, reach: float) -> float:
	var here := _cell_of(from)
	var gone := 0.0
	while gone < reach:
		var next := _cell_of(from + way * (gone + STEP))
		if next != here and _is_blocked(layout, here, next):
			return gone
		here = next
		gone += STEP
	return reach

## (kat, x, z)
static func _cell_of(at: Vector3) -> Vector3i:
	return Vector3i(floori(at.y / LevelLayout.STOREY), floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))

static func _is_blocked(layout: LevelLayout, a: Vector3i, b: Vector3i) -> bool:
	if a.y != b.y and layout.edges.get(Vector4i(a.x, 1, maxi(a.y, b.y), a.z), E.OPEN) not in SEE_THROUGH:
		return true
	if a.z != b.z and layout.edges.get(Vector4i(a.x, 0, maxi(a.z, b.z), b.y), E.OPEN) not in SEE_THROUGH:
		return true
	return a.x != b.x and _is_covered(layout, maxi(a.x, b.x), Vector2i(b.y, b.z))
