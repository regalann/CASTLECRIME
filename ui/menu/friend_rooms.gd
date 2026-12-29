class_name FriendRooms
extends Control
## Steam arkadaşlarının odaları: ad levhasının altına asılan levhalar. Tıklanan odaya girilir. Oda yoksa hiç görünmez.

signal chosen(room: int)

const TALL := 62.0
const GAP := 14.0
const LETTER := 34.0
const SMALLEST := 24.0   # daha uzun ad kısaltılır

## Aynı anda görünen levha sayısı; ötekilere okla ya da tekerlekle gelinir.
var most := 3:
	set(value):
		most = value
		_aim()

var _rooms: Dictionary[int, String] = {}   # oda -> arkadaşın adı
var _order: Array[int] = []
var _selected := 0                         # oda; sıra değişse de aynı oda seçili kalır
var _first := 0
var _text := StretchStyle.small(UiPalette.INK)
var _more := StretchStyle.small()


func _init() -> void:
	focus_mode = FOCUS_ALL
	material = StretchType.material()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	visible = false
	_text.edge_width = 0.0
	_text.weight = 19.0


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func set_rooms(rooms: Dictionary[int, String]) -> void:
	_rooms = rooms.duplicate()
	_order.assign(_rooms.keys())
	if not _rooms.has(_selected):
		_selected = _order[0] if not _order.is_empty() else 0
	_aim()


func count() -> int:
	return _rooms.size()


func selected() -> int:
	return _selected


## Levhada yazan. Uzun ad önce küçülür, yetmezse kısalır; "katıl" sözü hep okunur.
func label(room: int) -> String:
	var name := _rooms[room].strip_escapes().strip_edges()
	var out := _phrase(name)
	while name.length() > 1 and StretchType.width(out, SMALLEST, _text) > _space():
		name = name.left(-1)
		out = _phrase(name + "…")
	return out


func _phrase(name: String) -> String:
	# Adda % olabilir; format'ın kendisi değil yalnızca eki sayılır.
	return StretchType.upper(tr(&"MENU_FRIEND_ROOM") % name)


func _space() -> float:
	return size.x - 48.0


func _aim() -> void:
	var at := maxi(_order.find(_selected), 0)
	_first = clampi(clampi(_first, at - most + 1, at), 0, maxi(count() - most, 0))
	custom_minimum_size.y = mini(count(), most) * (TALL + GAP) - GAP if count() > 0 else 0.0
	size.y = custom_minimum_size.y
	queue_redraw()


func _move(step: int) -> bool:
	var next := _order.find(_selected) + step
	if next < 0 or next >= count():
		return false
	_selected = _order[next]
	_aim()
	return true


func _row_at(at: Vector2) -> int:
	var row := floori(at.y / (TALL + GAP))
	if at.y < 0.0 or fmod(at.y, TALL + GAP) > TALL or row >= mini(count(), most):
		return -1
	return row + _first


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var row := _row_at((event as InputEventMouse).position)
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_move(-1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			accept_event()
			return
		if row < 0:
			return
		if _order[row] != _selected:
			_selected = _order[row]
			queue_redraw()
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			chosen.emit(_selected)
			accept_event()
	elif event.is_action_pressed(&"ui_up", true) or event.is_action_pressed(&"ui_down", true):
		# Baştan ve sondan komşuya geçer
		if _move(-1 if event.is_action_pressed(&"ui_up", true) else 1):
			accept_event()
	elif event.is_action_pressed(&"ui_accept") and count() > 0:
		chosen.emit(_selected)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		queue_redraw()


func _draw() -> void:
	var ink := Ink.new(4.0)
	var shown := mini(count(), most)
	for i in shown:
		var top := i * (TALL + GAP)
		for x: float in [34.0, size.x - 34.0]:
			ink.box(Rect2(x - 2, top - (GAP + 8.0 if i > 0 else 40.0), 4, GAP + 14.0 if i > 0 else 46.0), UiPalette.CREAM_DIM)
	for i in shown:
		var top := i * (TALL + GAP)
		var lit := has_focus() and _order[_first + i] == _selected
		ink.box(Rect2(0.0, top, size.x, TALL), UiPalette.GOLD.lightened(0.35) if lit else UiPalette.GOLD, 9.0)
		for x: float in [34.0, size.x - 34.0]:
			ink.disc(Vector2(x, top + 10.0), Vector2(5, 5), UiPalette.WOOD_DARK, 6, false)
	ink.flush(self)
	for i in shown:
		var words := label(_order[_first + i])
		var letter := minf(LETTER, LETTER * _space() / maxf(StretchType.width(words, LETTER, _text), 1.0))
		StretchType.draw_centered(self, words, Vector2(size.x * 0.5, i * (TALL + GAP) + TALL - 12.0), letter, _text)
	if count() > shown:
		StretchType.draw(self, "+%d" % (count() - shown), Vector2(size.x + 18.0, size.y - 12.0), LETTER, _more)
