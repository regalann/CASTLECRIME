class_name CandleClock
extends Control
## Kalan süre: gece bitene kadar yanan mum. Düğümün alt kenarı ekranın tabanıdır.

const TALL := 190.0
const WIDTH := 34.0
const HURRY := 60

var _seconds := 0
var _full := 0
var _time := 0.0
var _digits := Springs.new(5, 100.0)
var _style := StretchStyle.big()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_style.edge_width = 4.0
	EventBus.heist_time_changed.connect(_on_time)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _full = 0)


## Mumun kalan payı. Süresi farklı şatolarda da ilk gelen değer tam boy sayılır.
func fraction() -> float:
	return float(_seconds) / _full if _full > 0 else 1.0


static func clock_text(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _on_time(seconds: int) -> void:
	_seconds = seconds
	_full = maxi(_full, seconds)
	var hurry := seconds <= HURRY
	_style.fill = UiPalette.ALARM if hurry else UiPalette.CREAM
	for i in _digits.goal.size():
		_digits.goal[i] = 100.0 + (60.0 * (1.0 - float(seconds) / HURRY) if hurry else 0.0)
	if hurry and not UiSettings.reduce_motion:
		for i in _digits.value.size():
			_digits.value[i] = _digits.goal[i] + 45.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta * (2.2 if _seconds <= HURRY else 1.0)
	_digits.step(delta)
	queue_redraw()


func _draw() -> void:
	var ink := Ink.new(4.0)
	Candle.draw(ink, Vector2(size.x - 44.0, size.y - 14.0), maxf(TALL * fraction(), 3.0), WIDTH, _time, _seconds > 0)
	ink.flush(self)
	var text := clock_text(_seconds)
	var wide := StretchType.width(text, 34.0, _style, true)
	StretchType.draw(self, text, Vector2(size.x - 92.0 - wide, size.y - 14.0), 34.0, _style, _digits.value, [], true)
