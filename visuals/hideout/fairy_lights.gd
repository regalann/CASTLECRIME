class_name FairyLights
extends Node3D
## Üssün ip ışıkları: avlunun çitini dolanıp yola çıkılan yerde kemer olan, oyun köşesinde masanın üstünde çaprazlanan
## sıralar. Direkleri çitin üstünde durur. Yalnızca parlarlar, çevrelerini aydınlatmazlar.

const APART := 0.62        # m, iki ampulün arası
const SAG := 0.075         # ipin boyuna göre sarkması
const CORD := Color("3a2c26")
const BULB := 0.055        # m
const POLE := 4.1          # m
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
			var foot := hooks[i] - Vector3.UP * POLE
			MillMesh.beam(pen, foot, hooks[i] + Vector3.UP * 0.12, 0.13)
		if i > 0:
			_hang(pen, hooks[i - 1], hooks[i], bulbs)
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

## Batıdaki evin duvarından başlar, çiti dolanır, doğudaki evin duvarında biter.
static func around_yard(layout: LevelLayout, yard: LevelLayout.Room) -> Array[Vector3]:
	var area := yard.rect.grow(-0.1)
	var gate := Countryside.gate_of(layout, yard.rect).x
	var out: Array[Vector3] = [_on_wall(layout, yard, area.position.x + 1.2)]
	var line: Array[Vector2] = [Vector2(area.position.x, area.position.y + area.size.y * 0.55), Vector2(lerpf(area.position.x, gate, 0.35), area.end.y),
		Vector2(gate - GATE, area.end.y), Vector2(gate + GATE, area.end.y), Vector2(lerpf(area.end.x, gate, 0.35), area.end.y), Vector2(area.end.x, area.position.y + area.size.y * 0.6)]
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

func _hang(pen: LowPoly, from: Vector3, to: Vector3, bulbs: Array[Transform3D]) -> void:
	var length := from.distance_to(to)
	var count := ceili(length / APART)
	var before := from
	for i in range(1, count + 1):
		var t := float(i) / count
		var here := from.lerp(to, t) + Vector3.DOWN * length * SAG * 4.0 * t * (1.0 - t)
		MillMesh.beam(pen, before, here, 0.022, CORD)
		if i < count:
			bulbs.append(Transform3D(Basis.IDENTITY, here))
		before = here
