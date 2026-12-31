class_name FairyLights
extends Node3D
## Üssün ip ışıkları: avlunun çitini dolanıp yola çıkılan yerde kemer olan, oyun köşesinde masanın üstünde çaprazlanan
## sıralar. Avludaki iplerde ampullerin arasında flamalar da vardır. Direkleri çitin üstünde durur. Yalnızca parlarlar,
## çevrelerini aydınlatmazlar.

const APART := 0.62        # m, iki ampulün arası
const SAG := 0.075         # ipin boyuna göre sarkması
const CORD := Color("3a2c26")
const BULB := 0.055        # m
const POLE := 4.1          # m
const FLAG := Vector2(0.17, 0.22)   # m, bir flamanın eni ve boyu
const WOOD := Color("8a5a36")
const WALL_HOOK := 5.0     # m, dış duvardaki kancanın yerden yüksekliği
const ROOM_HOOK := 5.9
const GATE := 2.6          # m, yolun ortasından kemerin direğine
const GLOW := 2.2

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var pen := LowPoly.new()
	var bulbs: Array[Transform3D] = []
	var yard := YardMeadow.yards(layout)[0]
	var hooks := around_yard(layout, yard)
	for i in hooks.size():
		if i > 0 and i < hooks.size() - 1:
			_pole(pen, hooks[i])
		if i > 0:
			_hang(pen, hooks[i - 1], hooks[i], bulbs)
			_flags(pen, hooks[i - 1], hooks[i], i)
	for pair in across_room(layout, &"games"):
		_hang(pen, pair[0], pair[1], bulbs)
	var cords := MeshInstance3D.new()
	cords.mesh = pen.commit()
	cords.material_override = LowPoly.paint()
	cords.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cords)
	var bulb := LowPoly.new()
	bulb.ball(Vector3(0.0, -BULB * 1.4, 0.0), BULB, 6, Color.WHITE)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = theme.flame.lightened(0.1) * GLOW
	add_child(LowPoly.many(bulb.commit(), bulbs, light))

## Batıdaki evin duvarından başlar, çiti dolanır, doğudaki evin duvarında biter. Köşeleri kestirmeden geçmez: orada ağaç vardır.
static func around_yard(layout: LevelLayout, yard: LevelLayout.Room) -> Array[Vector3]:
	var area := yard.rect.grow(-0.1)
	var gate := Countryside.gate_of(layout, yard.rect).x
	var out: Array[Vector3] = [_on_wall(layout, yard, area.position.x + 1.2)]
	var west := area.position.x
	var east := area.end.x
	var south := area.end.y
	var line: Array[Vector2] = [
		Vector2(west, area.position.y + area.size.y * 0.55), Vector2(west, south), Vector2(lerpf(west, gate, 0.35), south), Vector2(gate - GATE, south),
		Vector2(gate + GATE, south), Vector2(lerpf(east, gate, 0.35), south), Vector2(east, south), Vector2(east, area.position.y + area.size.y * 0.6),
	]
	for spot in line:
		out.append(Vector3(spot.x, POLE, spot.y))
	out.append(_on_wall(layout, yard, area.end.x - 1.2))
	return out

## Avlunun `x`teki sütununda, kuzeyindeki evin duvarı.
static func _on_wall(layout: LevelLayout, yard: LevelLayout.Room, x: float) -> Vector3:
	var column := floori(x / LevelLayout.CELL)
	var z := floori(yard.rect.position.y / LevelLayout.CELL)
	while layout.occupant(yard.level, column, z) != yard:
		z += 1
	return Vector3(x, WALL_HOOK, z * LevelLayout.CELL + LevelLayout.WALL)

## Odanın köşeden köşeye iki ipi.
static func across_room(layout: LevelLayout, id: StringName) -> Array[Array]:
	var room := layout.room_by_id(id)
	var area := room.rect.grow(-LevelLayout.WALL - 0.02)
	var y := room.floor_y() + ROOM_HOOK
	return [[Vector3(area.position.x, y, area.position.y), Vector3(area.end.x, y, area.end.y)], [Vector3(area.end.x, y, area.position.y), Vector3(area.position.x, y, area.end.y)]]

## Tornadan çıkmış direk: tabanı bilezikli, gövdesi yukarı incelir, tepesinde yaldızlı topuz.
func _pole(pen: LowPoly, hook: Vector3) -> void:
	var before := pen.place
	pen.place = before * Transform3D(Basis.IDENTITY, hook - Vector3.UP * POLE)
	pen.lathe([Vector2(0.0, 0.34), Vector2(0.115, 0.34), Vector2(0.135, 0.28), Vector2(0.135, 0.0)], 8, WOOD.darkened(0.25))
	pen.lathe([Vector2(0.052, POLE), Vector2(0.075, 0.34)], 8, WOOD)
	for y: float in [1.55, POLE - 0.42]:
		pen.lathe([Vector2(0.05, y + 0.1), Vector2(0.092, y + 0.06), Vector2(0.092, y - 0.02), Vector2(0.06, y - 0.06)], 8, MillMesh.PATCHES[0])
	pen.lathe([Vector2(0.0, POLE + 0.06), Vector2(0.085, POLE + 0.05), Vector2(0.095, POLE), Vector2(0.05, POLE - 0.06)], 8, WOOD.darkened(0.25))
	pen.ball(Vector3(0.0, POLE + 0.13, 0.0), 0.085, 8, MillMesh.PATCHES[2])
	pen.place = before

## Ampullerin arasına birer atlayarak asılan flamalar.
func _flags(pen: LowPoly, from: Vector3, to: Vector3, row: int) -> void:
	var count := _count(from, to)
	var along := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	for i in range(1, count - 1, 2):
		var at := (_cord(from, to, float(i) / count) + _cord(from, to, float(i + 1) / count)) / 2.0
		var slope := (_cord(from, to, float(i + 1) / count) - _cord(from, to, float(i) / count)).normalized() * FLAG.x / 2.0
		var tip := at + Vector3.DOWN * FLAG.y + along.cross(Vector3.UP) * (0.05 if i % 4 == 1 else -0.03)
		var color: Color = ([MillMesh.CANVAS] + MillMesh.PATCHES)[(floori(i / 2.0) + row) % 4]
		pen.triangle(at - slope, at + slope, tip, color)
		pen.triangle(at + slope, at - slope, tip, color.darkened(0.08))

func _count(from: Vector3, to: Vector3) -> int:
	return ceili(from.distance_to(to) / APART)

## Sarkan ipin `t` (0..1) noktası.
func _cord(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, t) + Vector3.DOWN * from.distance_to(to) * SAG * 4.0 * t * (1.0 - t)

func _hang(pen: LowPoly, from: Vector3, to: Vector3, bulbs: Array[Transform3D]) -> void:
	var count := _count(from, to)
	var before := from
	for i in range(1, count + 1):
		var here := _cord(from, to, float(i) / count)
		MillMesh.beam(pen, before, here, 0.022, CORD)
		if i < count:
			bulbs.append(Transform3D(Basis.IDENTITY, here))
		before = here
