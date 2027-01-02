class_name TrailMap
extends RefCounted
## Zemin kattaki patikaların haritası: her noktada patikanın kenarına uzaklık. Döşemenin ve çimin gölgelendiricisi okur;
## toprak yolun kenarı onunla düzgün kıvrılır, yolda ot bitmez.

const SCALE := 4.0       # nokta / m
const REACH := 0.6       # m, haritanın bildiği en büyük uzaklık; gölgelendiricideki ile aynıdır
const CROSSING := 1.05   # m, patikaların buluştuğu yerin yarıçapı
const KEPT := &"trail_map"

## R: 0,5 patikanın kenarı, fazlası içi.
var texture: ImageTexture
## xy köşesi, zw eninin ve boyunun tersi (m); y ekseni dünyanın z'sidir.
var frame: Vector4

var _pixels: PackedByteArray
var _size: Vector2i
var _corner: Vector2

## Aynı planın haritası bir kez çizilir.
static func of(layout: LevelLayout) -> TrailMap:
	if not layout.has_meta(KEPT):
		layout.set_meta(KEPT, TrailMap.new(layout))
	return layout.get_meta(KEPT)

func _init(layout: LevelLayout) -> void:
	var roads: Array[PackedVector3Array] = []
	var area := Rect2()
	for yard in YardMeadow.yards(layout):
		if yard.floor_model == LevelLayout.GRASS:
			roads.append_array(YardMeadow.paths(layout, yard))
			area = yard.rect if area.size == Vector2.ZERO else area.merge(yard.rect)
	area = area.grow(1.0)
	_corner = area.position
	_size = Vector2i((area.size * SCALE).ceil())
	_pixels.resize(_size.x * _size.y)
	for road in roads:
		for i in road.size() - 1:
			_tread(Vector2(road[i].x, road[i].z), Vector2(road[i + 1].x, road[i + 1].z), road[i].y / 2.0)
		if road[0].y > YardMeadow.PATH * 0.9:
			var end := Vector2(road[-1].x, road[-1].z)
			_tread(end, end, CROSSING)
	for bed in FlowerBeds.places(layout):
		var middle := Vector2(bed.origin.x, bed.origin.z)
		_tread(middle, middle, FlowerBeds.RADIUS * bed.basis.x.length() - 0.32)
	texture = ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, _pixels))
	frame = Vector4(_corner.x, _corner.y, SCALE / _size.x, SCALE / _size.y)

func wear(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter(&"trails", texture)
	paint.set_shader_parameter(&"trail_frame", frame)

## Patikanın kenarından içeri uzaklık (m); dışarısı eksidir.
func depth(at: Vector2) -> float:
	var dot := Vector2i(((at - _corner) * SCALE).floor())
	if not Rect2i(Vector2i.ZERO, _size).has_point(dot):
		return -REACH
	return (_pixels[dot.y * _size.x + dot.x] / 127.5 - 1.0) * REACH

func _tread(from: Vector2, to: Vector2, half: float) -> void:
	var way := to - from
	var long := maxf(way.length_squared(), 0.0001)
	var low := Vector2i(((from.min(to) - _corner - Vector2.ONE * (half + REACH)) * SCALE).floor()).maxi(0)
	var high := Vector2i(((from.max(to) - _corner + Vector2.ONE * (half + REACH)) * SCALE).ceil()).min(_size - Vector2i.ONE)
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var at := _corner + (Vector2(x, y) + Vector2.ONE * 0.5) / SCALE
			var inside := half - at.distance_to(from + way * clampf((at - from).dot(way) / long, 0.0, 1.0))
			var i := y * _size.x + x
			_pixels[i] = maxi(_pixels[i], clampi(roundi((inside / REACH + 1.0) * 127.5), 0, 255))
