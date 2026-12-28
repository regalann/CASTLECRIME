class_name LevelLayout
extends RefCounted
## Bir bölümün planı: odalar, geçişler, mobilya ve noktalar. Geometriyi `Level` kurar.
## Birim metre. X doğu, Z güney, zemin Y = 0. Yeni bölüm için bunu genişletip `_define` yaz.

enum Look { FLOOR, WALL, WOOD, STONE, STAND, HIDE, FABRIC, GRASS }

const DOOR_HEIGHT := 3.0        # en uzun oyuncu (2,70) rahat geçer
## Çömelen oyuncu boyunun %60'ına iner (player/README.md): 1,58 m ve altı sığar, 1,85 m sığmaz.
## Kediyi korkutmak için arkadaşına 35 cm veren (1,50 m) geçidi de açmış olur.
const CRAWL_SIZE := Vector2(1.0, 0.95)
const STAND_GAP := 0.15         # eşyanın tutma noktası rafın bu kadar üstünde
## Saklanma yerine sığan en uzun oyuncu.
const HIDE_MAX: Dictionary[StringName, float] = {
	&"chest": 1.30, &"bed": 1.60, &"wardrobe": 2.00, &"curtain": INF,
}

class Room:
	var id: StringName
	var title: String
	var rect: Rect2
	var height: float
	var floor_look: Look
	var open_sky: bool

class Opening:
	var a: StringName
	var b: StringName
	## true ise geçiş, X'i sabit bir duvardadır.
	var on_x: bool
	var line: float
	var center: float
	var size: Vector2
	var tag: StringName

class Block:
	var room: StringName
	var box: AABB
	var look: Look

class Stairs:
	var room: StringName
	var from: Vector3
	var to: Vector3
	var width: float

class Point:
	var kind: LevelMarker.Kind
	var tag: StringName
	var room: StringName
	var pos: Vector3
	var yaw: float
	var value: int
	var large: bool
	var fragile: bool

var rooms: Array[Room] = []
var openings: Array[Opening] = []
var blocks: Array[Block] = []
var stairs: Array[Stairs] = []
var points: Array[Point] = []
## Duvar yerine parmaklık olan sınırlar, "a|b".
var bars: Array[StringName] = []
## Eşyaların bırakıldığı araba alanı.
var extraction := AABB()

func _init() -> void:
	_define()

func _define() -> void:
	pass

func room_by_id(id: StringName) -> Room:
	for r in rooms:
		if r.id == id:
			return r
	return null

func room(id: StringName, title: String, x0: float, z0: float, x1: float, z1: float, height := 4.5, look := Look.FLOOR, open_sky := false) -> void:
	var r := Room.new()
	r.id = id
	r.title = title
	r.rect = Rect2(x0, z0, x1 - x0, z1 - z0)
	r.height = height
	r.floor_look = look
	r.open_sky = open_sky
	rooms.append(r)

## İki odanın ortak duvarındaki geçiş; duvarı kendisi bulur. `along` duvar boyunca konumdur.
func door(a: StringName, b: StringName, along: float, width := 1.6, height := DOOR_HEIGHT, tag := &"door") -> void:
	var ra := room_by_id(a).rect
	var rb := room_by_id(b).rect
	var o := Opening.new()
	o.a = a
	o.b = b
	o.center = along
	o.size = Vector2(width, height)
	o.tag = tag
	o.on_x = is_equal_approx(ra.end.x, rb.position.x) or is_equal_approx(rb.end.x, ra.position.x)
	if o.on_x:
		o.line = ra.end.x if is_equal_approx(ra.end.x, rb.position.x) else ra.position.x
	else:
		o.line = ra.end.y if is_equal_approx(ra.end.y, rb.position.y) else ra.position.y
	openings.append(o)

## Yalnızca kısalanların sığdığı alçak geçit.
func crawl(a: StringName, b: StringName, along: float) -> void:
	door(a, b, along, CRAWL_SIZE.x, CRAWL_SIZE.y, &"crawl")

## Tabanı `y0`da duran kutu; x ve z ortasıdır.
func block(in_room: StringName, x: float, z: float, w: float, d: float, h: float, look := Look.WOOD, y0 := 0.0) -> void:
	var b := Block.new()
	b.room = in_room
	b.box = AABB(Vector3(x - w / 2.0, y0, z - d / 2.0), Vector3(w, h, d))
	b.look = look
	blocks.append(b)

func flight(in_room: StringName, from: Vector3, to: Vector3, width: float) -> void:
	var s := Stairs.new()
	s.room = in_room
	s.from = from
	s.to = to
	s.width = width
	stairs.append(s)

func point(kind: LevelMarker.Kind, tag: StringName, in_room: StringName, pos: Vector3, yaw := 0.0) -> Point:
	var p := Point.new()
	p.kind = kind
	p.tag = tag
	p.room = in_room
	p.pos = pos
	p.yaw = yaw
	points.append(p)
	return p

## Bir mobilyanın üstünde duran eşya. `y` tutma yüksekliğidir.
func loot(tag: StringName, in_room: StringName, x: float, y: float, z: float, value: int, flags := "") -> void:
	var p := point(LevelMarker.Kind.LOOT, tag, in_room, Vector3(x, y, z))
	p.value = value
	p.large = "large" in flags
	p.fragile = "fragile" in flags

## Kendi yüksek dolabının üstünde duran eşya. Dolap yere kadar doludur, tırmanılmaz.
func high_loot(tag: StringName, in_room: StringName, x: float, y: float, z: float, w: float, d: float, value: int, flags := "") -> void:
	block(in_room, x, z, w, d, y - STAND_GAP, Look.STAND)
	loot(tag, in_room, x, y, z, value, flags)

## Saklanma yeri ve gri kutusu. `yaw`, çıkış yönüdür (derece; 0 güney, 90 doğu).
func hide(tag: StringName, in_room: StringName, x: float, z: float, yaw: float) -> void:
	var size := Vector3.ZERO
	match tag:
		&"chest": size = Vector3(1.2, 0.8, 0.8)
		&"wardrobe": size = Vector3(1.4, 2.3, 0.7)
		&"curtain": size = Vector3(1.8, 3.2, 0.3)
		&"bed": size = Vector3(2.0, 0.25, 2.4)
	if is_equal_approx(absf(sin(deg_to_rad(yaw))), 1.0):
		size = Vector3(size.z, size.y, size.x)
	block(in_room, x, z, size.x, size.z, size.y, Look.HIDE, 0.45 if tag == &"bed" else 0.0)
	point(LevelMarker.Kind.HIDE, tag, in_room, Vector3(x, 0, z), yaw)
