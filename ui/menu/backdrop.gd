class_name Backdrop
extends Control
## Menülerin duvarı: tek mumla aydınlanan karanlık bir salon. Işık, seçilen kelimenin yanındaki mumu izler.
## Üstte raf (başlık veya ekip durur), altta zemin (kelimeler durur) ve arkada boy ölçer çizgileri.

const RAY := 16
## Sol üstteki dil seçiminin bittiği yer; rafın ipleri ona değmez.
const ROPE_CLEAR := 460.0
## Gözlerin yeri, ekranın payı olarak.
const WATCHERS: Array[Vector2] = [Vector2(0.94, 0.13), Vector2(0.05, 0.10), Vector2(0.80, 0.07), Vector2(0.04, 0.32), Vector2(0.965, 0.62), Vector2(0.03, 0.55)]

## Duraklatmada oyun arkadan görünsün.
@export var see_through := false
## Arkası görünürken üstüne çekilen karanlık.
@export var veil := 0.80
## Duvarın görünürlüğü. 0 olunca arkadaki sahne kalır (visuals/, menünün gecesi), raf da duvardan değil iplerden sarkar.
var wall := 1.0:
	set(value):
		wall = value
		queue_redraw()
## Tabandan yükseklikler, piksel. Raf 0 ise çizilmez.
@export var floor_height := 96.0
@export var shelf_height := 0.0
## Zemindeki boy ölçerin bir metresi.
@export var per_metre := 68.0

var light := Vector2(960, 900):
	set(value):
		light = value
		_glow.goal[0] = value.x
		_glow.goal[1] = value.y

var _glow := Springs.new(2, 900.0)
var _rays := PackedFloat32Array()
var _time := 0.0
var _marks := StretchStyle.small()


## Işık yolu yürümeden oraya geçer.
func jump_light(at: Vector2) -> void:
	light = at
	_glow.value[0] = at.x
	_glow.value[1] = at.y


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_glow.stiffness = 60.0
	_glow.damping = 14.0
	_marks.edge_width = 0.0
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in RAY * UiPalette.GLOW.size():
		_rays.append(random.randf_range(0.93, 1.07))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_glow.step(delta)
	queue_redraw()


func _draw() -> void:
	if see_through:
		Ink.triangles(self, _triangles(Rect2(Vector2.ZERO, size)), [Color(UiPalette.DARK, veil)])
	elif wall > 0.0:
		Ink.triangles(self, _triangles(Rect2(Vector2.ZERO, size)), [Color(UiPalette.DARK, wall)])
		_draw_glow()
	if wall == 1.0:
		_draw_watchers()
		_draw_chart()
	var ink := Ink.new(5.0)
	if shelf_height > 0.0:
		_draw_shelf(ink)
	ink.box(Rect2(-20, size.y - floor_height, size.x + 40, floor_height + 20), UiPalette.WOOD_DARK)
	ink.box(Rect2(-20, size.y - floor_height, size.x + 40, 14), UiPalette.WOOD, 0.0, false)
	ink.flush(self)


## Basamaklı ışık: modellerin az köşeli hâli gibi, geçişsiz halkalar.
func _draw_glow() -> void:
	var center := Vector2(_glow.value[0], _glow.value[1])
	var flicker := 1.0
	if not UiSettings.reduce_motion:
		flicker += sin(_time * 5.1) * 0.012 + sin(_time * 12.7) * 0.007
	for ring in range(UiPalette.GLOW.size() - 1, -1, -1):
		var radius := (130.0 + 155.0 * ring + 26.0 * ring * ring) * flicker
		var points := PackedVector2Array()
		for i in RAY:
			points.append(center + Vector2.from_angle(TAU * i / RAY) * radius * Vector2(1.25, 1.0) * _rays[ring * RAY + i])
		var fan := PackedVector2Array()
		Ink.fan(points, fan)
		Ink.triangles(self, fan, [Color(UiPalette.GLOW[ring], wall)])


## Karanlıkta kalan köşelerden bakan gözler. Mum yaklaşınca kapanırlar.
func _draw_watchers() -> void:
	if see_through:
		return
	var center := Vector2(_glow.value[0], _glow.value[1])
	var ink := Ink.new(0.0)
	for i in WATCHERS.size():
		var at := size * WATCHERS[i]
		var dark := clampf((((at - center) / Vector2(1.25, 1.0)).length() - 760.0) / 160.0, 0.0, 1.0)
		var blink := fposmod(_time + i * 1.7, 5.0 + i) < 0.16
		if dark < 0.2 or blink:
			continue
		var cat := i % 2 == 0
		var gaze := (center - at).normalized() * 3.0
		for side: float in [-1.0, 1.0]:
			var eye := at + Vector2(side * 15.0, 0)
			ink.disc(eye, Vector2(10, 11 * dark), UiPalette.FLAME[1] if cat else UiPalette.WHITE, 8)
			ink.disc(eye + gaze, Vector2(2.5, 8 * dark) if cat else Vector2(4.5, 5 * dark), UiPalette.INK, 6)
	ink.flush(self)


## Polis karakolundaki boy ölçer duvarı.
func _draw_chart() -> void:
	if per_metre <= 0.0:
		return
	var floor_y := size.y - floor_height
	var lines := PackedVector2Array()
	for step in range(2, 6):
		var y := floor_y - step * 0.5 * per_metre
		lines.append_array(_triangles(Rect2(0, y - 1.5, size.x, 3.0)))
	Ink.triangles(self, lines, [Color(UiPalette.INK, 0.45)])
	_marks.fill = Color(UiPalette.CREAM, 0.45)
	for step in range(2, 6):
		var y := floor_y - step * 0.5 * per_metre - 6.0
		var text := UiText.metres(step * 0.5).left(3)
		StretchType.draw(self, text, Vector2(22, y), 14.0, _marks)
		StretchType.draw(self, text, Vector2(size.x - 22 - StretchType.width(text, 14.0, _marks), y), 14.0, _marks)


func _draw_shelf(ink: Ink) -> void:
	var y := size.y - shelf_height
	var half := minf(size.x * 0.5 - 90.0, 820.0)
	var x := size.x * 0.5
	for side: float in [-1.0, 1.0]:
		if wall < 1.0:
			ink.box(Rect2(x + side * minf(half - 240.0, x - ROPE_CLEAR) - 3.0, -20.0, 6.0, y + 24.0), UiPalette.CREAM_DIM)
			continue
		ink.shape([Vector2(x + side * (half - 150), y + 10), Vector2(x + side * (half - 110), y + 10),
			Vector2(x + side * (half - 110), y + 74), Vector2(x + side * (half - 122), y + 74)], UiPalette.WOOD_DARK)
	ink.box(Rect2(x - half, y, half * 2.0, 22), UiPalette.WOOD, 4.0)
	ink.box(Rect2(x - half, y, half * 2.0, 7), UiPalette.WOOD.lightened(0.18), 0.0, false)


static func _triangles(rect: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	Ink.fan(Ink.box_points(rect), out)
	return out
