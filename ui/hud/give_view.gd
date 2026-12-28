class_name GiveView
extends Control
## Arkadaşına bakınca: boy verme ipucu, akış ve durma nedeni; eli boşsa itme ipucu.
## Akışta iki ad yan yana durur; biri kısalırken diğeri uzar.

const _STOP_KEYS := {
	EventBus.HeightStop.OUT_OF_RANGE: &"GIVE_TOO_FAR",
	EventBus.HeightStop.GIVER_AT_MIN: &"GIVE_GIVER_MIN",
}
const _NOTE_TIME := 2.2

var book: CrewBook

var _target := 0
var _shovable := 0   # boş elle itebileceği arkadaş
var _flows: Array[Vector2i] = []   # veren, alan
var _note := &""
var _note_left := 0.0
var _hint_grow := Springs.new(1, 0.0)
var _shove_grow := Springs.new(1, 0.0)
var _time := 0.0
var _hint := StretchStyle.small()
var _giver := StretchStyle.big()
var _taker := StretchStyle.big()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_giver.striped = true
	_taker.striped = true
	EventBus.height_target_changed.connect(func(id: int) -> void:
		_target = id
		_refresh())
	EventBus.shove_target_changed.connect(func(id: int) -> void:
		_shovable = id
		_refresh())
	EventBus.height_flow_started.connect(func(giver: int, receiver: int) -> void:
		_flows.append(Vector2i(giver, receiver))
		_note_left = 0.0
		_refresh())
	EventBus.height_flow_stopped.connect(_on_stopped)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void:
		_flows.clear()
		_target = 0
		_shovable = 0
		_refresh())


func setup(crew: CrewBook) -> void:
	book = crew
	book.changed.connect(_refresh)


## Bu oyuncunun içinde olduğu akış; yoksa sıfır.
func my_flow() -> Vector2i:
	for flow in _flows:
		if flow.x == book.local_id or flow.y == book.local_id:
			return flow
	return Vector2i.ZERO


## En kısa boydaki oyuncunun verecek bir şeyi yoktur; metrede "0,50" yazıyorsa öyledir.
func can_give() -> bool:
	return book.local() != null and book.local().height >= Tuning.HEIGHT_MIN + 0.005


## Boy akarken itme ipucu görünmez; akışın adları onun yerindedir.
func can_shove() -> bool:
	return _shovable != 0 and my_flow() == Vector2i.ZERO


func note() -> StringName:
	return _note if _note_left > 0.0 else &""


func _on_stopped(giver: int, receiver: int, reason: EventBus.HeightStop) -> void:
	_flows.erase(Vector2i(giver, receiver))
	if giver == book.local_id and _STOP_KEYS.has(reason):
		_note = _STOP_KEYS[reason]
		_note_left = _NOTE_TIME
	elif receiver == book.local_id and book.stuck_in_room():
		_note = &"GIANT_STUCK"
		_note_left = _NOTE_TIME * 1.5
	_refresh()


func _refresh() -> void:
	if book == null:
		return
	_hint_grow.goal[0] = 100.0 if _target != 0 and my_flow() == Vector2i.ZERO else 0.0
	_shove_grow.goal[0] = 100.0 if can_shove() else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if book == null or not is_visible_in_tree():
		return
	_time += delta
	var busy := _hint_grow.step(delta)
	busy = _shove_grow.step(delta) or busy or my_flow() != Vector2i.ZERO
	if _note_left > 0.0:
		_note_left -= delta
		busy = true
	if busy:
		queue_redraw()


func _draw() -> void:
	if book == null:
		return
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	_draw_aim(center)
	var flow := my_flow()
	if flow != Vector2i.ZERO:
		_draw_flow(flow, Vector2(center.x, size.y * 0.77))
	elif _note_left > 0.0:
		_hint.fill = UiPalette.GOLD
		var grow := 100.0 * clampf(_note_left * 6.0, 0.0, 1.0)
		StretchType.draw_centered(self, StretchType.upper(tr(_note)), Vector2(center.x, size.y * 0.71), 34.0, _hint, [grow])
	elif _hint_grow.value[0] > 1.0:
		_draw_hint(Vector2(center.x, size.y * 0.71))
	if _shove_grow.value[0] > 1.0:
		KeyHint.draw(self, Controls.USE_ITEM, tr(&"SHOVE_HINT"), Vector2(center.x, size.y * 0.71 + 60.0), [_shove_grow.value[0]])


## Nişan: boy verilebilecek arkadaş bulununca iki yandan uzar.
func _draw_aim(at: Vector2) -> void:
	var ink := Ink.new(2.0)
	var tall := 3.0 + 13.0 * clampf(_hint_grow.value[0] / 100.0, 0.0, 1.3) * float(can_give())
	ink.box(Rect2(at.x - 3, at.y - tall, 6, tall * 2.0), UiPalette.CREAM, 2.0)
	ink.flush(self)


func _draw_hint(at: Vector2) -> void:
	if not can_give():
		_hint.fill = UiPalette.CREAM_DIM.lightened(0.25)
		StretchType.draw_centered(self, StretchType.upper(tr(&"GIVE_NOTHING_LEFT")), at, 30.0, _hint, [_hint_grow.value[0]])
		return
	var member := book.by_id(_target)
	var text := tr(&"GIVE_HINT")
	if member != null and member.name != "":
		text += ": " + member.name
	KeyHint.draw(self, Controls.GIVE_HEIGHT, text, at, [_hint_grow.value[0]])


func _draw_flow(flow: Vector2i, floor_at: Vector2) -> void:
	var giver := book.by_id(flow.x)
	var taker := book.by_id(flow.y)
	if giver == null or taker == null:
		return
	var letter := 74.0
	var left := _title(giver)
	var right := _title(taker)
	_giver.fill = CrewBook.color(giver.slot)
	_taker.fill = CrewBook.color(taker.slot)
	var gap := 150.0
	var left_wide := StretchType.width(left, letter, _giver)
	StretchType.draw(self, left, floor_at - Vector2(gap * 0.5 + left_wide, 0), letter, _giver, [_tall(giver.height)])
	StretchType.draw(self, right, floor_at + Vector2(gap * 0.5, 0), letter, _taker, [_tall(taker.height)])
	# Aradan geçen kazak çizgileri
	var ink := Ink.new(3.0)
	for i in 5:
		var t := fposmod(i / 5.0 + _time * 0.9, 1.0)
		var from := floor_at + Vector2(-gap * 0.5 + 12, -_tall(giver.height) * letter / 200.0)
		var to := floor_at + Vector2(gap * 0.5 - 12, -_tall(taker.height) * letter / 200.0)
		var at := from.lerp(to, t) - Vector2(0, sin(t * PI) * 34.0)
		ink.box(Rect2(at - Vector2(7, 13) * sin(t * PI), Vector2(14, 26) * sin(t * PI)),
			(_giver.fill if i % 2 == 0 else UiPalette.CREAM), 3.0)
	ink.flush(self)
	_hint.fill = UiPalette.CREAM
	StretchType.draw_centered(self, UiText.metres(giver.height), floor_at + Vector2(-gap * 0.5 - left_wide * 0.5, 42), 30.0, _hint, [100.0], [], true)
	StretchType.draw_centered(self, UiText.metres(taker.height),
		floor_at + Vector2(gap * 0.5 + StretchType.width(right, letter, _taker) * 0.5, 42), 30.0, _hint, [100.0], [], true)


func _title(member: CrewBook.Member) -> String:
	return StretchType.upper(tr(&"HUD_ME") if member.peer_id == book.local_id else member.name.left(10))


static func _tall(height: float) -> float:
	return HeightRules.curve(height, [72.0, 82.0, 111.0, 142.0, 176.0])
