class_name StandingMenu
extends Control
## Yan yana dikilen kelimelerden menü. Kelimelerin toplam boyu sabittir: seçilen uzar, ötekiler o kadar kısalır.
## Oyunun kuralını menüde öğretir. Fare, klavye ve kolla kullanılır. Düğümün alt kenarı zemindir.

signal chosen(key: StringName)
signal selection_changed(key: StringName)

const NORMAL := 100.0
## Seçilenin aldığı en çok boy; her komşu eşit verir ama GIVE_MAX'tan çok vermez.
const TAKE_MAX := 96.0
const GIVE_MAX := 40.0
const LETTER := 92.0
const GAP := 108.0

var light := Vector2.ZERO   # mum alevinin yeri, bu düğümün koordinatında

var _keys: Array[StringName] = []
var _off: Dictionary[StringName, bool] = {}
var _selected := 0
var _heights: Array[Springs] = []
var _candle := Springs.new(1, 0.0)
var _time := 0.0
var _plain := StretchStyle.big()
var _jersey := StretchStyle.big(UiPalette.CREAM, true)
var _dim := StretchStyle.big(UiPalette.CREAM_DIM.darkened(0.25))


func _init() -> void:
	focus_mode = FOCUS_ALL
	material = StretchType.material()
	_candle.stiffness = 170.0
	_candle.damping = 19.0


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	resized.connect(_snap)
	_snap.call_deferred()


func set_items(keys: Array[StringName]) -> void:
	if keys == _keys:
		return
	var before := selected()
	_keys = keys
	_selected = maxi(keys.find(before), 0)
	_heights.clear()
	for key in keys:
		_heights.append(Springs.new(32, NORMAL))
	_skip_off(1)
	_aim()
	_snap()


func set_enabled(key: StringName, on: bool) -> void:
	if _off.get(key, false) == not on:
		return
	_off[key] = not on
	_skip_off(1)
	_aim()


func selected() -> StringName:
	return _keys[_selected] if _selected < _keys.size() else &""


func select(key: StringName) -> void:
	_select(_keys.find(key))


## Kelimelerin hedef boyları; toplamı her zaman NORMAL * kelime sayısıdır.
static func heights_for(count: int, chosen_index: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	out.fill(NORMAL)
	if count < 2 or chosen_index < 0:
		return out
	var each := minf(TAKE_MAX / (count - 1), GIVE_MAX)
	for i in count:
		out[i] = NORMAL + each * (count - 1) if i == chosen_index else NORMAL - each
	return out


func _select(index: int) -> void:
	if index < 0 or index >= _keys.size() or index == _selected or _off.get(_keys[index], false):
		return
	_selected = index
	_aim()
	selection_changed.emit(selected())


func _move(step: int) -> void:
	for i in range(1, _keys.size()):
		var next := posmod(_selected + step * i, _keys.size())
		if not _off.get(_keys[next], false):
			_select(next)
			return


func _skip_off(step: int) -> void:
	if not _keys.is_empty() and _off.get(selected(), false):
		_move(step)


func _choose() -> void:
	if selected() != &"" and not _off.get(selected(), false):
		chosen.emit(selected())


func _aim() -> void:
	var goals := heights_for(_keys.size(), _selected)
	for i in _heights.size():
		for j in _heights[i].goal.size():
			# Uzayan kelimenin harfleri tek sıra değil, dişli durur
			var uneven := (6.0 if j % 2 == 0 else -6.0) if i == _selected and _keys.size() > 1 else 0.0
			_heights[i].goal[j] = goals[i] + uneven
	var spots := _layout()
	if _selected < spots.size():
		_candle.goal[0] = spots[_selected].position.x - 46.0 * _scale()
	queue_redraw()


func _snap() -> void:
	_aim()
	_candle.value[0] = _candle.goal[0]


func _word(i: int) -> String:
	return StretchType.upper(tr(_keys[i]))


func _scale() -> float:
	var wide := GAP * (_keys.size() + 1)
	for i in _keys.size():
		wide += StretchType.width(_word(i), LETTER, _jersey)
	return minf(1.0, size.x / maxf(wide, 1.0))


## Her kelimenin yeri. En dişe takılmaz: boy değişince genişlik değişmez.
func _layout() -> Array[Rect2]:
	var k := _scale()
	var spots: Array[Rect2] = []
	var wide := GAP * k * (_keys.size() - 1)
	for i in _keys.size():
		wide += StretchType.width(_word(i), LETTER * k, _jersey)
	var x := (size.x - wide) * 0.5 + 24.0 * k
	for i in _keys.size():
		var word := StretchType.width(_word(i), LETTER * k, _jersey)
		var tall := LETTER * k * 2.05
		spots.append(Rect2(x, size.y - tall, word, tall))
		x += word + GAP * k
	return spots


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var over := _word_at((event as InputEventMouse).position)
		if event is InputEventMouseMotion:
			_select(over)
		elif event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT and over >= 0:
			_select(over)
			if over == _selected:
				_choose()
			accept_event()
	elif event.is_action_pressed(&"ui_left", true):
		_move(-1)
		accept_event()
	elif event.is_action_pressed(&"ui_right", true):
		_move(1)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		_choose()
		accept_event()


func _word_at(at: Vector2) -> int:
	var spots := _layout()
	for i in spots.size():
		if spots[i].grow_individual(GAP * 0.4, 10, GAP * 0.4, 30).has_point(at):
			return i
	return -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_snap()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _keys.is_empty():
		return
	_time += delta
	for springs in _heights:
		springs.step(delta)
	_candle.step(delta)
	light = Vector2(_candle.value[0], size.y - 96.0 * _scale())
	queue_redraw()


func _draw() -> void:
	var k := _scale()
	var spots := _layout()
	for i in _keys.size():
		var style := _plain
		if _off.get(_keys[i], false):
			style = _dim
		elif i == _selected:
			style = _jersey
			_jersey.fill = UiPalette.CREW[i % UiPalette.CREW.size()]
		var text := _word(i)
		var at := Vector2(spots[i].position.x, size.y)
		if i != _selected:
			at.x += (spots[i].size.x - StretchType.width(text, LETTER * k, style)) * 0.5
		StretchType.draw(self, text, at, LETTER * k, style, _heights[i].value)
	var ink := Ink.new(4.0)
	Candle.draw(ink, Vector2(_candle.value[0], size.y), 52.0 * k, 26.0 * k, _time)
	ink.flush(self)
