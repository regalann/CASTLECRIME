class_name CastleCard
extends Control
## Gecenin başındaki varış filminde gidilen şato: adının harfleri kule kule yükselir, sahne değişmeden yere iner.
## Filmin sağ üstü gökyüzüdür, yazı orada durur.

const LETTER := 92.0
const DAY_LETTER := 44.0
const RISES := 1.3         # sn; ondan önce kamyonetin tepesindekiler yazının arkasından geçer, adı yol ekranı yeni yazmıştır
const SINKS := 2.15        # sn; ilk sahne 2,6 saniyede biter
const GONE := 2.6          # sn
## Harflerin boyu sırayla; surların üstünde yan yana kuleler gibi.
const TOWERS: Array[float] = [118.0, 98.0, 108.0, 96.0, 114.0, 100.0, 104.0]

var _day := 1
var _time := 0.0
var _name := Springs.new()
var _count := Springs.new(1)
var _big := StretchStyle.big(UiPalette.GOLD)
var _small := StretchStyle.small()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	visible = false
	_big.striped = true
	anchor_left = 0.48
	anchor_right = 1.0
	offset_right = -56.0
	offset_bottom = 330.0


func play(day: int) -> void:
	_day = day
	_time = 0.0
	_name.reset(_castle().length(), 0.0)
	_count.reset(1, 0.0)
	_name.damping = 11.0
	_count.damping = 11.0
	visible = true


func stop() -> void:
	visible = false


func _castle() -> String:
	return StretchType.upper(UiText.title("CASTLE_" + String(Castles.for_day(_day).id).to_upper()))


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _time >= GONE:
		stop()
		return
	var up := _time >= RISES and _time < SINKS
	if _time >= SINKS:
		_name.damping = 24.0
		_count.damping = 24.0
	for i in _name.goal.size():
		_name.goal[i] = TOWERS[i % TOWERS.size()] if up else 0.0
	_count.goal[0] = 100.0 if up else 0.0
	_name.step(delta)
	_count.step(delta)
	queue_redraw()


func _draw() -> void:
	var castle := _castle()
	var x := size.x * 0.5
	var letter := LETTER * minf(1.0, size.x / maxf(StretchType.width(castle, LETTER, _big), 1.0))
	StretchType.draw_centered(self, castle, Vector2(x, size.y), letter, _big, _name.value)
	StretchType.draw_centered(self, StretchType.upper(tr(&"DAY") % _day), Vector2(x, size.y - letter * 1.4 - 22.0),
		DAY_LETTER, _small, _count.value)
