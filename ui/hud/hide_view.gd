class_name HideView
extends Control
## Saklanırken: kapağı aralama ve nefes tutma tuşları, altlarında kalan nefes.
## Çıkma tuşunu InteractView yazar.

const _BUBBLES := 8
const _BUBBLE := 10.0      # yarıçap
const _STEP := 27.0
const _SPACE := 34.0       # iki tuş arası
const _WITH_DOOR: Array[StringName] = [&"HIDE_WARDROBE", &"HIDE_CHEST"]

var book: CrewBook

var _inside := false
var _has_door := false
var _shut := false     # arkadaşı kapağı dışarıdan tutuyor: aralanmaz
var _air := 1.0
var _holding := false
var _winded := false
var _found := false    # sahip kapağı tuttu ya da açtı: yapacak tek şey InteractView'de yazar
var _threat := 0.0      # uyanık sahibin yakınlığı; 1 olunca nefesi duyar
var _time := 0.0
var _grow := Springs.new(1, 0.0)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	EventBus.hide_entered.connect(func(_spot: int, id: int) -> void: _set_inside(_inside or _is_me(id)))
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: _set_inside(_inside and not _is_me(id)))
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _set_inside(false))
	EventBus.interact_target_changed.connect(func(action: StringName, subject: StringName, _v: int, _b: StringName, _h: float) -> void:
		_shut = action == &"ACTION_FORCE_OUT"
		_found = not _shut and action != &"ACTION_LEAVE_HIDE"
		_has_door = subject in _WITH_DOOR)
	EventBus.breath_changed.connect(_on_breath)


func setup(crew: CrewBook) -> void:
	book = crew


func is_open() -> bool:
	return _inside and not _found


## Sahip dibinde ve oyuncu nefes alıyor: hemen tutmalı.
func is_heard() -> bool:
	return is_open() and _threat >= 1.0 and not _holding


## Kapağı aralayabilir mi? Arkadaşı dışarıdan tutuyorsa aralayamaz.
func can_peek() -> bool:
	return is_open() and _has_door and not _shut


## Dolu kalan kabarcık sayısı; hepsi doluysa gösterilmez.
func bubbles() -> int:
	return ceili(_air * _BUBBLES - 0.01)


func _is_me(id: int) -> bool:
	return book != null and id == book.local_id


func _set_inside(on: bool) -> void:
	_inside = on
	if not on:
		_on_breath(1.0, false, 0.0)


func _on_breath(air: float, holding: bool, threat: float) -> void:
	if air <= 0.0:
		_winded = true
	elif holding or air >= InteractTuning.BREATH_RECOVERED:
		_winded = false
	_air = air
	_holding = holding
	_threat = threat


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_grow.goal[0] = 100.0 if is_open() else 0.0
	if _grow.step(delta) or _inside:
		queue_redraw()


func _draw() -> void:
	var grow := _grow.value[0]
	if grow <= 1.0:
		return
	# Kapak tutulurken üstte InteractView'nin ikinci satırı da vardır.
	var at := Vector2(size.x * 0.5, size.y * 0.61 + (108.0 if _shut else 60.0))
	var hold := tr(&"HIDE_WINDED" if _winded else &"HIDE_HOLD_BREATH")
	var wide := KeyHint.width(Controls.JUMP, hold)
	var breath_at := at
	if _has_door and not _shut:
		var ajar := tr(&"HIDE_AJAR")
		var ajar_wide := KeyHint.width(Controls.MOVE_FORWARD, ajar)
		var left := at.x - (ajar_wide + _SPACE + wide) * 0.5
		KeyHint.draw(self, Controls.MOVE_FORWARD, ajar, Vector2(left + ajar_wide * 0.5, at.y), [grow])
		breath_at.x = left + ajar_wide + _SPACE + wide * 0.5
	# Sahip yaklaştıkça yazı kabarıp iner, dibine gelince kızarır.
	var beat := 0.8 if _holding else 1.0
	if not _holding and not UiSettings.reduce_motion:
		beat += 0.22 * _threat * absf(sin(_time * 6.0))
	KeyHint.draw(self, Controls.JUMP, hold, breath_at, [grow * beat], UiPalette.ALARM if is_heard() else UiPalette.CREAM)
	if _air < 0.995:
		_draw_air(Vector2(breath_at.x, at.y + 34.0), grow / 100.0)


func _draw_air(at: Vector2, grow: float) -> void:
	var ink := Ink.new(3.0)
	var full := bubbles()
	var low := _winded or full <= 2
	for i in _BUBBLES:
		var middle := at + Vector2((i - (_BUBBLES - 1) * 0.5) * _STEP, 0.0)
		if low and not UiSettings.reduce_motion:
			middle.y += sin(_time * 22.0 + i) * 2.5
		if i < full:
			ink.disc(middle, Vector2.ONE * _BUBBLE * grow, UiPalette.ALARM if low else UiPalette.CALM, 10)
			ink.disc(middle + Vector2(-3, -3) * grow, Vector2.ONE * 3.0 * grow, UiPalette.WHITE, 6, false)
		else:
			ink.disc(middle, Vector2.ONE * 4.0 * grow, UiPalette.CHARCOAL, 6)
	ink.flush(self)
