class_name FloorRugs
extends Node3D
## Oturulan odaların ortasındaki armalı halılar, koridorlardaki yolluklar. Çarpışmaları yoktur, incecik dururlar.
## Yerlerini plandan bulur: merdiven, ağır mobilya, saklanma yeri, gıcırdayan veya altınlı zemin üstüne serilmez.

const OVER_FLOOR := 0.012     # m, döşemenin bu kadar üstünde
const FROM_WALL := 1.20       # m, duvarın ortasından; döşemenin kakma kenarını (`room_floor.gdshaderinc`) örtmez
const GAP := 0.25             # m, mobilyayla arada kalan
## Ortaya serilen halının denenecek boyları (m), büyükten küçüğe.
const SIZES: Array[Vector2] = [Vector2(6.4, 4.4), Vector2(5.2, 3.6), Vector2(4.2, 2.8), Vector2(3.4, 2.2)]
const OFF_CENTER := 1.75      # m, ortası doluysa en çok bu kadar kayar
## Bundan uzun ince odaya yolluk serilir; enleri dar koridorda ve salonda.
const LONG_ROOM := 2.2        # boyunun enine oranı
const NARROW := 1.5           # m
const WIDE := 2.8             # m
const RUNNER := Vector2(3.6, 15.0)   # m, en kısa ve en uzun yolluk
const ROUGH: Array[RoomWalls.Coat] = [RoomWalls.Coat.BARE, RoomWalls.Coat.DAMP, RoomWalls.Coat.TILES]   # ambarın, bodrumun ve laboratuvarın kenarına serilmez
const APART := 1.6            # m, aynı salonun iki yolluğu arasında
## Taş zeminli oda bundan büyükse salondur; küçüğü mutfak, kiler veya hazine odasıdır.
const HALL_AREA := 140.0      # m²
## Bunların altına halı serilir.
const LIGHT: Array[String] = ["table", "chair", "stool", "couch", "easel", "music_stand", "rocking_horse", "toy_"]
## Bunlardan biri olan oda iş yeridir, halı serilmez.
const WORK: Array[String] = ["kitchen_stove", "cauldron", "clockwork_box", "gold_pile"]
## Planın kendi kilimi olan oda; bundan büyükse kilim ortada kaybolur, yanına yolluk da serilir.
const OWN := "rug_"
const VAST := 150.0           # m²
## Gel-git bütün mahzeni basar ama çekilince yer boştur.
const EBBING: Array[StringName] = [&"tide"]
const THIN := 0.05            # salonda serili halı döşemenin bu payından azsa boş yerlerine de yolluk serilir

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var paint := ShaderMaterial.new()
	paint.shader = preload("../materials/rug.gdshader")
	paint.set_shader_parameter(&"cloth", theme.rug if theme.rug.a > 0.0 else theme.cloth)
	paint.set_shader_parameter(&"thread", theme.thread)
	paint.set_shader_parameter(&"emblem", load("res://visuals/materials/emblems/%s.svg" % theme.emblem))
	for rugs in LowPoly.many_by_room(layout, sheet, places(layout), paint):
		add_child(rugs)

## Halıların yerleri: x ekseni boyu, z ekseni eni kadar uzundur.
static func places(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for room in layout.rooms:
		if not _deserves_rug(layout, room):
			continue
		var full := taken(layout, room)
		var before := out.size()
		if maxf(room.rect.size.x, room.rect.size.y) >= LONG_ROOM * minf(room.rect.size.x, room.rect.size.y):
			_lay_runners(layout, room, full, out)
		else:
			_lay_rug(layout, room, full, out)
		var laid := 0.0
		for rug in out.slice(before):
			laid += rug.basis.x.length() * rug.basis.z.length()
			full.append(flat_of(rug).grow(APART))
		if laid < room.rect.get_area() * THIN and room.rect.get_area() >= VAST and RoomWalls.coat_of(room) not in ROUGH:
			_lay_around(layout, room, full, out)
	return out

static func _deserves_rug(layout: LevelLayout, room: LevelLayout.Room) -> bool:
	# Hazine odasının döşemesinde kakması vardır; üstüne halı gelirse ikisi iç içe girer.
	if room.open_sky or room.dead_end or room.id in Treasury.ROOMS:
		return false
	if room.floor_model == LevelLayout.TILE and room.rect.get_area() < HALL_AREA:
		return false
	if room.floor_model not in [LevelLayout.WOOD, LevelLayout.DARK_WOOD, LevelLayout.TILE]:
		return false
	var bare := WORK.duplicate()
	if room.rect.get_area() < VAST:
		bare.append(OWN)
	return not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return p.room == room.id and _is_any(p.model, bare))

static func _is_any(model: StringName, names: Array[String]) -> bool:
	return names.any(func(part: String) -> bool: return part in String(model))

## Odanın zemininde halının değmemesi gereken yerler: planın koydukları ve duvara yaslanan ayna. `passing`: bölgesi
## sayılmayan engeller.
static func taken(layout: LevelLayout, room: LevelLayout.Room, passing: Array[StringName] = EBBING) -> Array[Rect2]:
	var out := in_use(layout, room, passing)
	for stand in Mirrors.stands(layout):
		if stand.room == room:
			out.append(_flat(stand.box()))
	return out

static func in_use(layout: LevelLayout, room: LevelLayout.Room, passing: Array[StringName] = EBBING) -> Array[Rect2]:
	var out := off_limits(layout, room, passing)
	for p in layout.pieces:
		if p.room == room.id and not _is_any(p.model, LIGHT):
			var box := p.box()
			if box.position.y < room.floor_y() + 0.5:
				out.append(_flat(box).grow(GAP))
	return out

## Eşyasız da basılmayan yerler: merdivenler ve engellerin bölgesi.
static func off_limits(layout: LevelLayout, room: LevelLayout.Room, passing: Array[StringName] = EBBING) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in layout.stairs:
		if absf(s.pos.y - room.floor_y()) < LevelLayout.STOREY * 1.5:
			out.append(_flat(s.box()).grow(GAP))
	for p in layout.points:
		if p.kind == LevelMarker.Kind.HAZARD and p.room == room.id and p.zone.has_volume() and p.tag not in passing:
			out.append(_flat(p.zone))
	return out

static func _flat(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

static func _lay_rug(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], out: Array[Transform3D]) -> void:
	var across := room.rect.size.y > room.rect.size.x
	for size in SIZES:
		for turned: bool in [across, not across]:
			var flat := Vector2(size.y, size.x) if turned else size
			var spot := nearest_free(layout, room, taken, flat)
			if spot != Vector2.INF:
				out.append(_sheet(room, spot, size, turned))
				return

## Odanın ortasına en yakın, halının sığdığı nokta; yoksa INF.
static func nearest_free(layout: LevelLayout, room: LevelLayout.Room, taken: Array[Rect2], size: Vector2) -> Vector2:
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

## Ortası boşluğa açılan ya da dolu olan büyük oda: boş kalan en uzun şeritlere birer yolluk.
static func _lay_around(layout: LevelLayout, room: LevelLayout.Room, full: Array[Rect2], out: Array[Transform3D]) -> void:
	var busy := full.duplicate()
	for i in floori(room.rect.get_area() / VAST):
		var best := Rect2()
		var most := RUNNER.x
		for turned: bool in [false, true]:
			var long := room.rect.size.y if turned else room.rect.size.x
			var across := room.rect.size.x if turned else room.rect.size.y
			for lane in range(1, floori(across / 2.0)):
				var free := 0.0
				for step in floori(long / 0.5) + 1:
					var slice := Rect2(room.rect.position + _flip(Vector2(step * 0.5, lane * 2.0 - WIDE / 2.0), turned), _flip(Vector2(0.5, WIDE), turned))
					var ok := step * 0.5 > FROM_WALL and step * 0.5 < long - FROM_WALL - 0.5 and is_floor(layout, room, slice.grow(GAP)) and not busy.any(slice.intersects)
					free = free + 0.5 if ok else 0.0
					# Kısa kalan boşluğun iki yanı eşitse yolluk yürünen yerin ortasındadır.
					var worth := minf(free, RUNNER.y) - absf(_room_beside(layout, room, slice, turned, 1.0) - _room_beside(layout, room, slice, turned, -1.0)) if free > most else 0.0
					if worth > most:
						most = worth
						var length := minf(free, RUNNER.y)
						best = Rect2(slice.end - _flip(Vector2(length, WIDE), turned), _flip(Vector2(length, WIDE), turned))
		if not best.has_area():
			return
		var turned_best := best.size.y > best.size.x
		out.append(_sheet(room, best.get_center(), Vector2(maxf(best.size.x, best.size.y) - 0.5, WIDE), turned_best))
		busy.append(best.grow(APART))

## Serili halının kapladığı yer.
static func flat_of(rug: Transform3D) -> Rect2:
	return _flat(rug * AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.0, 1.0)))

static func _flip(at: Vector2, turned: bool) -> Vector2:
	return Vector2(at.y, at.x) if turned else at

## Şeridin bir yanında odanın döşemesinin daha ne kadar sürdüğü (m), en çok 4.
static func _room_beside(layout: LevelLayout, room: LevelLayout.Room, slice: Rect2, turned: bool, side: float) -> float:
	for far in range(1, 9):
		if not is_floor(layout, room, Rect2(slice.position + _flip(Vector2(0.0, side * far * 0.5), turned), slice.size)):
			return (far - 1) * 0.5
	return 4.0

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
