class_name FloorRugs
extends MultiMeshInstance3D
## Oturulan odaların ortasındaki armalı halılar, koridorlardaki yolluklar. Çarpışmaları yoktur, incecik dururlar.
## Yerlerini plandan bulur: merdiven, ağır mobilya, saklanma yeri, gıcırdayan veya altınlı zemin üstüne serilmez.

const OVER_FLOOR := 0.012     # m, döşemenin bu kadar üstünde
const FROM_WALL := 0.85       # m
const GAP := 0.25             # m, mobilyayla arada kalan
## Ortaya serilen halının denenecek boyları (m), büyükten küçüğe.
const SIZES: Array[Vector2] = [Vector2(6.4, 4.4), Vector2(5.2, 3.6), Vector2(4.2, 2.8), Vector2(3.4, 2.2)]
const OFF_CENTER := 1.75      # m, ortası doluysa en çok bu kadar kayar
## Bundan uzun ince odaya yolluk serilir; enleri dar koridorda ve salonda.
const LONG_ROOM := 2.2        # boyunun enine oranı
const NARROW := 1.5           # m
const WIDE := 2.8             # m
const RUNNER := Vector2(3.6, 15.0)   # m, en kısa ve en uzun yolluk
## Taş zeminli oda bundan büyükse salondur; küçüğü mutfak, kiler veya hazine odasıdır.
const HALL_AREA := 140.0      # m²
## Bunların altına halı serilir.
const LIGHT: Array[String] = ["table", "chair", "stool", "couch", "easel", "music_stand", "rocking_horse", "toy_"]
## Bunlardan biri olan oda iş yeridir, halı serilmez.
const WORK: Array[String] = ["kitchen_stove", "cauldron", "clockwork_box", "gold_pile", "rug_"]

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spots := places(layout)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = sheet
	multimesh.instance_count = spots.size()
	for i in spots.size():
		multimesh.set_instance_transform(i, spots[i])
	var paint := ShaderMaterial.new()
	paint.shader = preload("../materials/rug.gdshader")
	paint.set_shader_parameter(&"cloth", theme.rug if theme.rug.a > 0.0 else theme.cloth)
	paint.set_shader_parameter(&"thread", theme.thread)
	paint.set_shader_parameter(&"emblem", load("res://visuals/materials/emblems/%s.svg" % theme.emblem))
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Halıların yerleri: x ekseni boyu, z ekseni eni kadar uzundur.
static func places(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for room in layout.rooms:
		if not _deserves_rug(layout, room):
			continue
		var full := taken(layout, room)
		if maxf(room.rect.size.x, room.rect.size.y) >= LONG_ROOM * minf(room.rect.size.x, room.rect.size.y):
			_lay_runners(layout, room, full, out)
		else:
			_lay_rug(layout, room, full, out)
	return out

static func _deserves_rug(layout: LevelLayout, room: LevelLayout.Room) -> bool:
	# Hazine odasının döşemesinde kakması vardır; üstüne halı gelirse ikisi iç içe girer.
	if room.open_sky or room.dead_end or room.id in Treasury.ROOMS:
		return false
	if room.floor_model == LevelLayout.TILE and room.rect.get_area() < HALL_AREA:
		return false
	if room.floor_model not in [LevelLayout.WOOD, LevelLayout.DARK_WOOD, LevelLayout.TILE]:
		return false
	return not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return p.room == room.id and _is_any(p.model, WORK))

static func _is_any(model: StringName, names: Array[String]) -> bool:
	return names.any(func(part: String) -> bool: return part in String(model))

## Odanın zemininde halının değmemesi gereken yerler: planın koydukları ve duvara yaslanan ayna.
static func taken(layout: LevelLayout, room: LevelLayout.Room) -> Array[Rect2]:
	var out := in_use(layout, room)
	for stand in Mirrors.stands(layout):
		if stand.room == room:
			out.append(_flat(stand.box()))
	return out

static func in_use(layout: LevelLayout, room: LevelLayout.Room) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in layout.pieces:
		if p.room == room.id and not _is_any(p.model, LIGHT):
			var box := p.box()
			if box.position.y < room.floor_y() + 0.5:
				out.append(_flat(box).grow(GAP))
	for s in layout.stairs:
		if absf(s.pos.y - room.floor_y()) < LevelLayout.STOREY * 1.5:
			out.append(_flat(s.box()).grow(GAP))
	for p in layout.points:
		# Gel-git bütün mahzeni basar ama çekilince yer boştur.
		if p.kind == LevelMarker.Kind.HAZARD and p.room == room.id and p.zone.has_volume() and p.tag != &"tide":
			out.append(_flat(p.zone))
	return out

static func _flat(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

static func _lay_rug(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], out: Array[Transform3D]) -> void:
	var across := room.rect.size.y > room.rect.size.x
	for size in SIZES:
		for turned: bool in [across, not across]:
			var flat := Vector2(size.y, size.x) if turned else size
			var spot := _nearest_free(layout, room, taken, flat)
			if spot != Vector2.INF:
				out.append(_sheet(room, spot, size, turned))
				return

## Odanın ortasına en yakın, halının sığdığı nokta; yoksa INF.
static func _nearest_free(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], size: Vector2) -> Vector2:
	var inner := room.rect.grow(-FROM_WALL)
	var best := Vector2.INF
	var middle := room.rect.get_center()
	for x in range(-7, 8):
		for z in range(-7, 8):
			var way := Vector2(x, z) * 0.25
			if way.length() > OFF_CENTER or way.length() >= best.distance_to(middle):
				continue
			var flat := Rect2(middle + way - size / 2.0, size)
			if inner.encloses(flat) and is_floor(layout, room, flat.grow(GAP)) and not taken.any(flat.intersects):
				best = middle + way
	return best

## Uzun odanın ekseni boyunca, dolu yerlerin arasında kalan her boşluğa bir yolluk.
static func _lay_runners(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], out: Array[Transform3D]) -> void:
	var turned := room.rect.size.y > room.rect.size.x
	var axis := Vector2.DOWN if turned else Vector2.RIGHT
	var wide := NARROW if minf(room.rect.size.x, room.rect.size.y) <= LevelLayout.CELL else WIDE
	var side := axis.orthogonal().abs() * wide
	var length := maxf(room.rect.size.x, room.rect.size.y)
	var from := room.rect.get_center() - axis * (length / 2.0 - FROM_WALL)
	var free := 0.0
	var steps := floori((length - FROM_WALL * 2.0) / 0.25)
	for i in steps + 1:
		var slice := Rect2(from + axis * i * 0.25 - side / 2.0, side + axis * 0.25)
		var ok := i < steps and is_floor(layout, room, slice) and not taken.any(slice.intersects)
		if ok:
			free += 0.25
		if free >= RUNNER.x and (not ok or free >= RUNNER.y):
			var end := (i + 1 if ok else i) * 0.25
			out.append(_sheet(room, from + axis * (end - free / 2.0), Vector2(free - 0.5, wide), turned))
			free = 0.0
		elif not ok:
			free = 0.0

## Dikdörtgenin altı bütünüyle bu odanın döşemesi mi?
static func is_floor(layout: LevelLayout, room: LevelLayout.Room, flat: Rect2) -> bool:
	for x in range(floori(flat.position.x / LevelLayout.CELL), ceili(flat.end.x / LevelLayout.CELL)):
		for z in range(floori(flat.position.y / LevelLayout.CELL), ceili(flat.end.y / LevelLayout.CELL)):
			if layout.occupant(room.level, x, z) != room or not layout.has_floor(room.level, x, z):
				return false
	return true

static func _sheet(room: LevelLayout.Room, middle: Vector2, size: Vector2, turned: bool) -> Transform3D:
	var turn := Basis(Vector3.UP, -PI / 2.0 if turned else 0.0)
	return Transform3D(turn * Basis.from_scale(Vector3(size.x, 1.0, size.y)),
			Vector3(middle.x, room.floor_y() + LevelLayout.FLOOR_TOP + OVER_FLOOR, middle.y))
