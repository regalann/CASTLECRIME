class_name Ink
extends RefCounted
## Köşeli, düz renkli şekilleri biriktirir; önce hepsinin ortak konturunu, sonra dolgularını çizer.
## Modellerin az köşeli görünüşünü arayüzde de korur.

static var _order := PackedInt32Array()   # 0, 1, 2... her çizimde yeniden kurulmasın

var edge_width := 4.0
var edge_color := UiPalette.INK

var _edge := PackedVector2Array()
var _fill := PackedVector2Array()
var _colors := PackedColorArray()


func _init(width := 4.0, color := UiPalette.INK) -> void:
	edge_width = width
	edge_color = color


## Dışbükey çokgen.
func shape(points: PackedVector2Array, color: Color, outlined := true) -> void:
	var from := _fill.size()
	fan(points, _fill)
	_colors.resize(_fill.size())
	for i in range(from, _fill.size()):
		_colors[i] = color
	if outlined and edge_width > 0.0:
		fan(grown(points, edge_width), _edge)


## Köşeleri pahlı dikdörtgen.
func box(rect: Rect2, color: Color, cut := 0.0, outlined := true) -> void:
	shape(box_points(rect, cut), color, outlined)


func disc(center: Vector2, radius: Vector2, color: Color, sides := 8, outlined := true) -> void:
	shape(disc_points(center, radius, sides), color, outlined)


## Biriktirileni çizer ve boşaltır. _draw içinde çağrılır.
func flush(item: CanvasItem) -> void:
	if not _edge.is_empty():
		triangles(item, _edge, [edge_color])
	if not _fill.is_empty():
		triangles(item, _fill, _colors)
	_edge.clear()
	_fill.clear()
	_colors.clear()


static func triangles(item: CanvasItem, points: PackedVector2Array, colors: PackedColorArray,
		uvs := PackedVector2Array()) -> void:
	while _order.size() < points.size():
		_order.append(_order.size())
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), _order.slice(0, points.size()), points, colors, uvs)


static func box_points(rect: Rect2, cut := 0.0) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.5)
	if c <= 0.0:
		return [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	return [Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c),
		Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)]


static func disc_points(center: Vector2, radius: Vector2, sides := 8) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		points.append(center + Vector2.from_angle(TAU * (i + 0.5) / sides) * radius)
	return points


static func fan(points: PackedVector2Array, out: PackedVector2Array) -> void:
	for i in range(1, points.size() - 1):
		out.append_array([points[0], points[i], points[i + 1]])


## Dışbükey çokgenin kenarlarını dışarı iter.
static func grown(points: PackedVector2Array, by: float) -> PackedVector2Array:
	var n := points.size()
	var area := 0.0
	for i in n:
		area += points[i].cross(points[(i + 1) % n])
	var out := PackedVector2Array()
	for i in n:
		var into := (points[i] - points[i - 1]).normalized()
		var from := (points[(i + 1) % n] - points[i]).normalized()
		var normal := (into + from).normalized().orthogonal() * signf(area)
		out.append(points[i] + normal * by / maxf(absf(normal.dot(into.orthogonal())), 0.5))
	return out
