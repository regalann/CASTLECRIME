class_name FloorWorks
extends Node3D
## Halısı olmayan odanın ortasına serilen: mutfağın hasırı, nöbetçinin talim minderi, ahırın harman taşı, kazan dairesinin
## dişli kapağı, atölyenin boya örtüsü, kilerin ızgarası. Ne olduğu `RoomSets` içindedir; modelleri
## assets/_build/floor_works.py çizer. Çarpışmaları yoktur, üstlerine basılır ve eşya düşer; ayak izleri de gömülmesin diye
## hepsi `Footprints.OVER_FLOOR` kalınlığının altındadır. Yerlerini halılarla aynı kuralla bulurlar.

const MODELS: Dictionary[RoomSets.Ground, StringName] = {
	RoomSets.Ground.MAT: &"decor/floor_straw_mat", RoomSets.Ground.DRILL: &"decor/floor_drill_mat",
	RoomSets.Ground.STONES: &"decor/floor_stone_ring", RoomSets.Ground.GEAR: &"decor/floor_gear_plate",
	RoomSets.Ground.CANVAS: &"decor/floor_drop_cloth", RoomSets.Ground.SLATS: &"decor/floor_slats",
	RoomSets.Ground.SWEET: &"decor/floor_sweet_mat",
}
## Modellerin yerde tuttuğu en ve boy, m.
const SPAN: Dictionary[RoomSets.Ground, Vector2] = {
	RoomSets.Ground.MAT: Vector2(4.80, 3.20), RoomSets.Ground.DRILL: Vector2(4.30, 4.30), RoomSets.Ground.STONES: Vector2(4.60, 4.60),
	RoomSets.Ground.GEAR: Vector2(3.65, 3.65), RoomSets.Ground.CANVAS: Vector2(4.20, 2.80), RoomSets.Ground.SLATS: Vector2(3.60, 2.25),
	RoomSets.Ground.SWEET: Vector2(3.70, 3.70),
}
## Sığmazsa bu katlara küçülür.
const SIZES: Array[float] = [1.0, 0.88, 0.76, 0.64]

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spots := places(layout, RoomHeaps.places(layout, theme))
	for kind: RoomSets.Ground in spots:
		var mesh := LowPoly.model(MODELS[kind])
		var paint := ShaderMaterial.new()
		paint.shader = preload("../materials/floor_work.gdshader")
		LowPoly.wear(paint, mesh)
		paint.set_shader_parameter(&"cloth", WallPegsMesh.soft(theme.rug if theme.rug.a > 0.0 else theme.cloth))
		paint.set_shader_parameter(&"thread", theme.thread)
		paint.set_shader_parameter(&"stone", theme.stone)
		for work in LowPoly.many_by_room(layout, mesh, spots[kind], paint):
			add_child(work)

## `heaps`: `RoomHeaps.places`; yığının üstüne serilmez.
static func places(layout: LevelLayout, heaps: Dictionary[RoomSets.Heap, Array]) -> Dictionary[RoomSets.Ground, Array]:
	var out: Dictionary[RoomSets.Ground, Array] = {}
	var rugs := FloorRugs.places(layout)
	for room in layout.rooms:
		var kind := RoomSets.ground_of(room)
		if kind == RoomSets.Ground.NONE or rugs.any(func(rug: Transform3D) -> bool: return layout.room_at(rug.origin + Vector3.UP * 0.3) == room.id):
			continue
		var taken := FloorRugs.taken(layout, room)
		for own: Array in heaps.values():
			for heap: Transform3D in own:
				var box := heap * RoomHeapMesh.BOX
				taken.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(FloorRugs.GAP))
		var spot := _place(layout, room, taken, SPAN[kind])
		if spot.origin == Vector3.INF:
			continue
		if not out.has(kind):
			out[kind] = [] as Array[Transform3D]
		out[kind].append(spot)
	return out

## Odanın ortasına en yakın boş yer; boyu odanın uzun kenarı boyunca. Sığmazsa başlangıcı INF.
static func _place(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], span: Vector2) -> Transform3D:
	var across := room.rect.size.y > room.rect.size.x
	for size in SIZES:
		for turned: bool in [across, not across]:
			var middle := FloorRugs.nearest_free(layout, room, taken, (Vector2(span.y, span.x) if turned else span) * size)
			if middle != Vector2.INF:
				var turn := Basis(Vector3.UP, -PI / 2.0 if turned else 0.0) * Basis.from_scale(Vector3(size, 1.0, size))
				return Transform3D(turn, Vector3(middle.x, room.floor_y() + LevelLayout.FLOOR_TOP, middle.y))
	return Transform3D(Basis.IDENTITY, Vector3.INF)

## Serili parçaların yerden yarım metreye kadar tuttuğu yer.
static func boxes(works: Dictionary[RoomSets.Ground, Array]) -> Array[AABB]:
	var out: Array[AABB] = []
	for kind: RoomSets.Ground in works:
		var half := Vector3(SPAN[kind].x / 2.0, 0.5, SPAN[kind].y / 2.0)
		for spot: Transform3D in works[kind]:
			out.append(spot * AABB(-half, half * 2.0))
	return out

## Yerdeki nokta serili bir parçanın altında mı kalır?
static func covers(works: Dictionary[RoomSets.Ground, Array], at: Vector3) -> bool:
	for kind: RoomSets.Ground in works:
		var half := Vector3(SPAN[kind].x / 2.0 + 0.1, 0.5, SPAN[kind].y / 2.0 + 0.1)
		if works[kind].any(func(spot: Transform3D) -> bool: return AABB(-half, half * 2.0).has_point(spot.affine_inverse() * at)):
			return true
	return false
