class_name FloorWorks
extends Node3D
## Halısı olmayan odanın ortasına serilen: mutfağın hasırı, nöbetçinin talim minderi, ahırın harman taşı, kazan dairesinin
## dişli kapağı, atölyenin boya örtüsü, kilerin ızgarası. Ne olduğu `RoomSets` içindedir; modelleri
## assets/_build/floor_works.py ve hall_floors.py çizer. Çarpışmaları yoktur, üstlerine basılır ve eşya düşer; ayak izleri de
## gömülmesin diye hepsi `Footprints.OVER_FLOOR` kalınlığının altındadır. Yerlerini halılarla aynı kuralla bulurlar;
## döşemeye kakılanlar (`INLAID`) mobilyanın altına girer.

const MODELS: Dictionary[RoomSets.Ground, StringName] = {
	RoomSets.Ground.MAT: &"decor/floor_straw_mat", RoomSets.Ground.DRILL: &"decor/floor_drill_mat",
	RoomSets.Ground.STONES: &"decor/floor_stone_ring", RoomSets.Ground.GEAR: &"decor/floor_gear_plate",
	RoomSets.Ground.CANVAS: &"decor/floor_drop_cloth", RoomSets.Ground.SLATS: &"decor/floor_slats",
	RoomSets.Ground.SWEET: &"decor/floor_sweet_mat", RoomSets.Ground.GAME: &"decor/floor_snakes_ladders",
	RoomSets.Ground.DIAL: &"decor/floor_clock_dial", RoomSets.Ground.STAR: &"decor/floor_plinth_star",
	RoomSets.Ground.CIRCLE: &"decor/floor_alchemy_circle", RoomSets.Ground.TRACKS: &"decor/floor_railway",
}
## Modellerin yerde tuttuğu en ve boy, m.
const SPAN: Dictionary[RoomSets.Ground, Vector2] = {
	RoomSets.Ground.MAT: Vector2(4.80, 3.20), RoomSets.Ground.DRILL: Vector2(4.30, 4.30), RoomSets.Ground.STONES: Vector2(4.60, 4.60),
	RoomSets.Ground.GEAR: Vector2(3.65, 3.65), RoomSets.Ground.CANVAS: Vector2(4.20, 2.80), RoomSets.Ground.SLATS: Vector2(3.60, 2.25),
	RoomSets.Ground.SWEET: Vector2(3.70, 3.70), RoomSets.Ground.GAME: Vector2(5.80, 5.80), RoomSets.Ground.DIAL: Vector2(8.0, 8.0),
	RoomSets.Ground.STAR: Vector2(4.20, 4.20), RoomSets.Ground.CIRCLE: Vector2(4.80, 4.80),
	RoomSets.Ground.TRACKS: Vector2(7.34, 4.14),
}
## Sığmazsa bu katlara küçülür.
const SIZES: Array[float] = [1.0, 0.96, 0.88, 0.76, 0.64]
## Döşemeye kakılı yuvarlaklar ve ortalarında duran eşya; boşsa odanın tam ortasına gelirler.
const INLAID: Dictionary[RoomSets.Ground, StringName] = {
	RoomSets.Ground.DIAL: &"", RoomSets.Ground.STAR: &"furniture/pedestal", RoomSets.Ground.CIRCLE: &"decor/cauldron",
}
## Kakmanın altına giremeyeceği parçalar.
const ROOTED: Array[String] = ["pillar", "column", "rug_"]
const SEEK := 0.25            # m, boş yer aranırken atılan adım
const FROM_WALL := 0.6        # m, kakmanın kenarıyla duvarın ortası arasında
## Kurmalı askerler oyun örtüsünün çevresinde döner.
const PASSING: Array[StringName] = [&"tide", &"soldiers"]

var laid: Dictionary[RoomSets.Ground, Array] = {}    # serilenlerin yerleri

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	laid = places(layout, RoomHeaps.places(layout, theme))
	for kind: RoomSets.Ground in laid:
		var mesh := LowPoly.model(MODELS[kind])
		var paint := ShaderMaterial.new()
		paint.shader = preload("../materials/floor_work.gdshader")
		LowPoly.wear(paint, mesh)
		paint.set_shader_parameter(&"cloth", WallPegsMesh.soft(theme.rug if theme.rug.a > 0.0 else theme.cloth))
		paint.set_shader_parameter(&"thread", theme.thread)
		paint.set_shader_parameter(&"stone", theme.stone)
		for work in LowPoly.many_by_room(layout, mesh, laid[kind], paint):
			add_child(work)

## `heaps`: `RoomHeaps.places`; yığının üstüne serilmez.
static func places(layout: LevelLayout, heaps: Dictionary[RoomSets.Heap, Array]) -> Dictionary[RoomSets.Ground, Array]:
	var out: Dictionary[RoomSets.Ground, Array] = {}
	var rugs := FloorRugs.places(layout)
	for room in layout.rooms:
		var kind := RoomSets.ground_of(room)
		if kind == RoomSets.Ground.NONE or rugs.any(func(rug: Transform3D) -> bool: return layout.room_at(rug.origin + Vector3.UP * 0.3) == room.id):
			continue
		var inlaid := INLAID.has(kind)
		var taken := FloorRugs.off_limits(layout, room, PASSING) if inlaid else FloorRugs.taken(layout, room, PASSING)
		for own: Array in heaps.values():
			for heap: Transform3D in own:
				var box := heap * RoomHeapMesh.BOX
				taken.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(FloorRugs.GAP))
		var spots := _inlay(layout, room, taken, kind) if inlaid else _place(layout, room, taken, SPAN[kind])
		if spots.is_empty():
			continue
		if not out.has(kind):
			out[kind] = [] as Array[Transform3D]
		out[kind].append_array(spots)
		var second := RoomSets.beside_of(room)
		if second != RoomSets.Ground.NONE:
			for spot in spots:
				taken.append(FloorRugs.flat_of(spot * Transform3D(Basis.from_scale(Vector3(SPAN[kind].x, 1.0, SPAN[kind].y)), Vector3.ZERO)).grow(FloorRugs.GAP))
			var beside := _place_anywhere(layout, room, taken, SPAN[second])
			if not beside.is_empty():
				out[second] = beside
	return out

## Eşyanın altındaki kakmalar. Sütuna, kilime, merdivene ve birbirine değmeyen en büyük boylarında.
static func _inlay(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], kind: RoomSets.Ground) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var middles: Array[Vector2] = []
	if INLAID[kind] == &"":
		middles.append(room.rect.get_center())
	for p in layout.pieces:
		if p.room != room.id:
			continue
		if p.model == INLAID[kind] and absf(p.pos.y - room.floor_y() - LevelLayout.FLOOR_TOP) < 0.1:
			middles.append(Vector2(p.pos.x, p.pos.z))
		elif ROOTED.any(func(part: String) -> bool: return part in String(p.model)):
			var box := p.box()
			taken.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z))
	for middle in middles:
		for size in SIZES:
			var reach := SPAN[kind].x / 2.0 * size
			var flat := Rect2(middle, Vector2.ZERO).grow(reach)
			if not room.rect.grow(-FROM_WALL).encloses(flat) or not FloorRugs.is_floor(layout, room, flat):
				continue
			if taken.any(func(box: Rect2) -> bool: return middle.distance_to(middle.clamp(box.position, box.end)) < reach):
				continue
			out.append(Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), Vector3(middle.x, room.floor_y() + LevelLayout.FLOOR_TOP, middle.y)))
			taken.append(flat)
			break
	return out

## Odanın ortasına en yakın boş yer; boyu odanın uzun kenarı boyunca. Sığmazsa boştur.
static func _place(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], span: Vector2) -> Array[Transform3D]:
	var across := room.rect.size.y > room.rect.size.x
	for size in SIZES:
		for turned: bool in [across, not across]:
			var middle := FloorRugs.nearest_free(layout, room, taken, (Vector2(span.y, span.x) if turned else span) * size)
			if middle != Vector2.INF:
				var turn := Basis(Vector3.UP, -PI / 2.0 if turned else 0.0) * Basis.from_scale(Vector3(size, 1.0, size))
				return [Transform3D(turn, Vector3(middle.x, room.floor_y() + LevelLayout.FLOOR_TOP, middle.y))]
	return []

## Odanın en boş yerinin ortası: eşyadan da duvardan da en uzak nokta. Sığmazsa boştur.
static func _place_anywhere(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], span: Vector2) -> Array[Transform3D]:
	var inner := room.rect.grow(-FloorRugs.FROM_WALL)
	for size in SIZES:
		var best := Transform3D()
		var open := -1.0
		for turned: bool in [false, true]:
			var half := (Vector2(span.y, span.x) if turned else span) * size / 2.0
			for x in floori(inner.size.x / SEEK):
				for z in floori(inner.size.y / SEEK):
					var at := inner.position + half + Vector2(x, z) * SEEK
					var flat := Rect2(at - half, half * 2.0)
					if not inner.encloses(flat) or not FloorRugs.is_floor(layout, room, flat.grow(FloorRugs.GAP)) or taken.any(flat.intersects):
						continue
					var free := minf(minf(flat.position.x - inner.position.x, inner.end.x - flat.end.x), minf(flat.position.y - inner.position.y, inner.end.y - flat.end.y))
					for box in taken:
						free = minf(free, (box.position - flat.end).max(flat.position - box.end).max(Vector2.ZERO).length())
					if free > open:
						open = free
						best = Transform3D(Basis(Vector3.UP, -PI / 2.0 if turned else 0.0) * Basis.from_scale(Vector3(size, 1.0, size)), Vector3(at.x, room.floor_y() + LevelLayout.FLOOR_TOP, at.y))
		if open >= 0.0:
			return [best]
	return []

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
