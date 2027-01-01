class_name RoomHeaps
extends Node3D
## Duvar dibine yığılanlar: kömürlükte kömür, ambarda tahıl, ahırda saman, atölyede talaş, kum saati odasında kum,
## kilerde sebze, mutfakta un, serada çiçek, kütüphanede kitap, yatak odasında giysi, misafir odasında bavul, nöbetçide gülle,
## denizin bastığı mahzende mercan, zindanda kaşıkla kazılmış çukur.
## Çarpışmaları yoktur; alçak ve gevşektirler, basanın ayağı içine batar. Yerlerini plandan bulurlar.

const EVERY := 9.0                       # m², bir yığın
const MOST := 5
## Her odada aynı şey üst üste görünmesin: bunlardan en çok bu kadar.
const FEWER: Dictionary[RoomSets.Heap, int] = {
	RoomSets.Heap.FLOUR: 1, RoomSets.Heap.VEGETABLES: 2, RoomSets.Heap.BOOKS: 2, RoomSets.Heap.FLOWERS: 3, RoomSets.Heap.CORAL: 3,
	RoomSets.Heap.ESCAPE: 1,
	RoomSets.Heap.CLOTHES: 1, RoomSets.Heap.LUGGAGE: 1, RoomSets.Heap.ARMS: 1, RoomSets.Heap.TOYS: 2,
}
const FROM_WALL := 0.62                  # m, yığının ortası duvarın ortasından; arka yarısı duvarın dibindedir
const ALONG := 1.2                       # m, duvar parçasının ortasından iki yana
const SIZE := Vector2(0.85, 1.4)
const SMALLEST := 0.55                   # yer bulunamadıkça bu boya kadar küçülür
## Bunlar eşyadır: eni boyu birlikte büyür, yoksa çuvalla kitap yassılırdı. İkisi yan yana aynı durmasın diye araları açıktır.
const THINGS := Vector2(1.15, 1.4)
const THINGS_SMALLEST := 0.8
const THINGS_APART := 5.0                # m
## Duvarın dibindeki çıkıntı, m. Gevşek yığın üstüne yığılır; eşya önünde durur, ne arkası ne ucu içine girer.
const PLINTH := 0.50
const FROM_DOOR := 1.55                  # m
const CELL_ROOM := 0.45                  # m, yakalananın durduğu yerin çevresi boş kalır
const APART := 1.6                       # m
const SEED := 23
const TRIES := 160

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spots := places(layout, theme)
	for kind: RoomSets.Heap in spots:
		var mesh := RoomHeapMesh.build(kind)
		for at: Array[Transform3D] in LowPoly.by_room(layout, spots[kind]):
			add_child(LowPoly.many(mesh, at, mesh.surface_get_material(0)))

static func places(layout: LevelLayout, theme: CastleTheme) -> Dictionary[RoomSets.Heap, Array]:
	var out: Dictionary[RoomSets.Heap, Array] = {}
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var den := MouseHouse.place(layout, theme.id).origin
	var rugs := FloorRugs.places(layout)
	var walls := CastleWalls.faces(layout)
	for room in layout.rooms:
		var kind := RoomSets.heap_of(room, theme)
		if kind == RoomSets.Heap.NONE:
			continue
		# Halının serildiği masa altına yığın dökülmez.
		var taken := FloorRugs.taken(layout, room)
		for p in layout.pieces:
			if p.room == room.id and p.pos.y < room.floor_y() + 0.5:
				var box := p.box()
				taken.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
		for p in layout.points:
			if p.kind == LevelMarker.Kind.LOOT and p.room == room.id and p.pos.y < room.floor_y() + 0.5:
				taken.append(Rect2(p.pos.x, p.pos.z, 0.0, 0.0).grow(0.25))
			elif p.kind == LevelMarker.Kind.CELL and p.room == room.id:
				taken.append(Rect2(p.pos.x, p.pos.z, 0.0, 0.0).grow(CELL_ROOM))
		var own := walls.filter(func(f: CastleWalls.Face) -> bool: return f.front == room and f.key.x == room.level)
		var found: Array[Transform3D] = []
		var most: int = FEWER.get(kind, clampi(floori(room.rect.get_area() / EVERY), 2, MOST))
		var things := kind >= RoomSets.Heap.VEGETABLES
		var apart := THINGS_APART if things else APART
		for i in TRIES:
			if own.is_empty() or found.size() >= most:
				break
			var face: CastleWalls.Face = own[random.randi() % own.size()]
			var size := lerpf(random.randf_range(SIZE.x, SIZE.y), SMALLEST, float(i) / TRIES)
			var turn := random.randf_range(-0.2, 0.2)
			var at := face.at * Vector3(random.randf_range(-ALONG, ALONG), LevelLayout.FLOOR_TOP, FROM_WALL)
			var swell := Vector3(size, random.randf_range(0.8, 1.15), 1.0)
			if things:
				swell = Vector3.ONE * lerpf(THINGS.y if i % 2 else THINGS.x, THINGS_SMALLEST, float(i) / TRIES)
				turn *= 0.6
				var behind := (-RoomHeapMesh.BOX.position.z * cos(turn) + RoomHeapMesh.BOX.end.x * absf(sin(turn))) * swell.x
				at += face.at.basis.z * (PLINTH + behind - FROM_WALL)
			var spot := Transform3D(face.at.basis * Basis(Vector3.UP, turn) * Basis.from_scale(swell), at)
			var covers := spot * RoomHeapMesh.BOX
			var flat := Rect2(covers.position.x, covers.position.z, covers.size.x, covers.size.z)
			if not FloorRugs.is_floor(layout, room, Rect2(at.x, at.z, 0.0, 0.0).grow(0.3)) or taken.any(flat.intersects) or at.distance_to(den) < MouseHouse.YARD + 0.8:
				continue
			if things and not _fits_between(layout, room, spot):
				continue
			if layout.openings.any(func(o: LevelLayout.Opening) -> bool: return o.pos.distance_to(at) < FROM_DOOR) or DoorLeaf.sweeps(layout, covers):
				continue
			if found.any(func(other: Transform3D) -> bool: return other.origin.distance_to(at) < apart):
				continue
			if rugs.any(func(rug: Transform3D) -> bool: return (rug * AABB(Vector3(-0.5, -1, -0.5), Vector3(1, 2, 1))).intersects(covers)):
				continue
			found.append(spot)
		if not out.has(kind):
			out[kind] = []
		out[kind].append_array(found)
	return out

## Yığın köşeye dökülebilir, eşya yan duvarın içine giremez.
static func _fits_between(layout: LevelLayout, room: LevelLayout.Room, spot: Transform3D) -> bool:
	var box := RoomHeapMesh.BOX
	for x: float in [box.position.x, box.end.x]:
		for z: float in [box.position.z, box.end.z]:
			if layout.room_at(spot * Vector3(x, 0.3, z) + spot.basis.x.normalized() * PLINTH * signf(x)) != room.id:
				return false
	return true
