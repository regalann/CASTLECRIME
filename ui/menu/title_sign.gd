class_name TitleSign
extends Control
## Oyunun adı: rafta sıraya dizilmiş hırsızlar. Harfler arada birbirine boy verir; toplam boy hiç değişmez.
## Fare bir harfin üstüne gelince komşuları ona boyunu verir. Düğümün alt kenarı rafın üstüdür.

const TEXT := "CASTLECRIME"
const MIN := 92.0
const MAX := 152.0
const START: Array[float] = [122, 108, 136, 116, 130, 104, 120, 138, 110, 132, 114]

@export var letter := 164.0

var _heights := Springs.new(TEXT.length())
var _style := StretchStyle.big(Color.WHITE, true)
var _next := 1.6
var _random := RandomNumberGenerator.new()
var _colors := PackedColorArray()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_heights.stiffness = 90.0
	_heights.damping = 9.0
	_style.vivid = true
	_style.edge_width = 7.0
	_style.gap = 18.0
	for i in START.size():
		_heights.value[i] = START[i]   # açılış resmindeki (ui/splash.png) gibi dursun
		_heights.goal[i] = START[i]
		_colors.append(UiPalette.CREW[(i * 2) % 5])


func goals() -> PackedFloat32Array:
	return _heights.goal


## Birinden diğerine geçirir; ikisi de sınırda kalır.
func give(from: int, to: int, amount: float) -> void:
	var moved := clampf(amount, 0.0, minf(_heights.goal[from] - MIN, MAX - _heights.goal[to]))
	_heights.goal[from] -= moved
	_heights.goal[to] += moved


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_next -= delta
	if _next <= 0.0 and not UiSettings.reduce_motion:
		_next = _random.randf_range(0.9, 2.2)
		var from := _random.randi_range(0, TEXT.length() - 1)
		var side := -1 if from == TEXT.length() - 1 or (from > 0 and _random.randf() < 0.5) else 1
		give(from, from + side, _random.randf_range(8.0, 24.0))
	var under := _letter_at(get_local_mouse_position())
	if under >= 0:
		for side: int in [-1, 1]:
			if under + side >= 0 and under + side < TEXT.length():
				give(under + side, under, 110.0 * delta)
	if _heights.step(delta):
		queue_redraw()


func _letter_at(at: Vector2) -> int:
	if at.y < size.y - 360.0 or at.y > size.y:
		return -1
	var x := (size.x - StretchType.width(TEXT, letter, _style)) * 0.5
	for i in TEXT.length():
		var wide := StretchGlyphs.advance(TEXT[i], _style.weight) * letter / 100.0
		if at.x >= x and at.x < x + wide:
			return i
		x += wide + _style.gap * letter / 100.0
	return -1


func _draw() -> void:
	StretchType.draw_centered(self, TEXT, Vector2(size.x * 0.5, size.y), letter, _style, _heights.value, _colors)
