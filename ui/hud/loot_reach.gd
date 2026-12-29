class_name LootReach
extends Control
## Para: rakamlar hedef rafına uzanır. Rafa değince günün hedefi tamamdır.
## Düğümün alt kenarı ekranın tabanıdır.

const LETTER := 62.0
## Rakamların boyu (harf birimi): boş kese, rafa değen, hedefi aşan.
const LOW := 90.0
const TOUCH := 180.0
const OVER := 194.0
const WAY_OUT_LETTER := 26.0

## Sonuç ekranı daha büyük çizer.
@export var letter := LETTER
## Hedef dolunca günün nereden bitirileceğini de yazar; sonuç ekranında gerekmez.
var shows_way_out := false

var _total := 0
var _quota := 0
var _shown := 0.0
var _heights := Springs.new(7, LOW)
var _shelf := Springs.new(1, TOUCH)
var _digits := StretchStyle.big()
var _small := StretchStyle.small()
var _way := StretchStyle.small(UiPalette.GOLD)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_heights.damping = 11.0
	EventBus.loot_total_changed.connect(show_total)


func show_total(total: int, quota: int) -> void:
	if total < _total:
		_shown = total
	_total = total
	_quota = quota
	for i in _heights.goal.size():
		_heights.goal[i] = height_for(total, quota)
	_shelf.goal[0] = maxf(TOUCH, height_for(total, quota))
	queue_redraw()


## Aynı sonucu baştan oynatır.
func replay(total: int, quota: int) -> void:
	_total = 0
	_shown = 0.0
	_heights.reset(_heights.goal.size(), LOW)
	show_total(total, quota)


## Rakamların ortası; altına yazılan satır buraya hizalanır.
func middle_x() -> float:
	return size.x - 8.0 - _wide() * 0.5


func _wide() -> float:
	return maxf(StretchType.width(UiText.money(roundi(_shown)), letter, _digits, true), 220.0 * letter / LETTER)


static func height_for(total: int, quota: int) -> float:
	if quota <= 0:
		return LOW
	if total >= quota:
		return minf(TOUCH + (OVER - TOUCH) * (float(total) / quota - 1.0) * 4.0, OVER)
	return lerpf(LOW, TOUCH - 14.0, float(total) / quota)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var moving := _heights.step(delta)
	moving = _shelf.step(delta) or moving
	if int(_shown) != _total:
		_shown = move_toward(_shown, _total, maxf(absf(_total - _shown) * 6.0, 20.0) * delta)
		moving = true
	if moving:
		queue_redraw()


func _draw() -> void:
	var k := letter / 100.0
	var met := _quota > 0 and _total >= _quota
	var floor_y := size.y - 14.0
	var text := UiText.money(roundi(_shown))
	_digits.fill = UiPalette.GOLD if met else UiPalette.CREAM
	_digits.striped = met
	var wide := _wide()
	var right := size.x - 8.0
	var x := middle_x()
	StretchType.draw_centered(self, text, Vector2(x, floor_y), letter, _digits, _heights.value, [], true)

	# Raf ve üstündeki hedef
	var shelf_y := floor_y - _shelf.value[0] * k - 10.0
	var ink := Ink.new(4.0)
	var half := wide * 0.5 + 16.0
	for side: float in [-1.0, 1.0]:
		ink.shape([Vector2(x + side * (half - 22), shelf_y), Vector2(x + side * (half - 10), shelf_y),
			Vector2(x + side * (half - 10), shelf_y + 24), Vector2(x + side * (half - 14), shelf_y + 24)], UiPalette.WOOD_DARK)
	ink.box(Rect2(x - half, shelf_y - 14, half * 2.0, 14), UiPalette.GOLD if met else UiPalette.WOOD)
	var goal := StretchType.upper(tr(&"HUD_TARGET")) + " " + UiText.money(_quota)
	var goal_size := letter * 0.45
	var goal_wide := StretchType.width(goal, goal_size, _small)
	var coin := Vector2(x + goal_wide * 0.5 + 6.0, shelf_y - 14.0 - goal_size * 0.5 - 4.0)
	ink.disc(coin, Vector2.ONE * goal_size * 0.52, UiPalette.GOLD, 8)
	ink.disc(coin, Vector2.ONE * goal_size * 0.28, UiPalette.GOLD_DARK, 8, false)
	ink.flush(self)
	StretchType.draw(self, goal, Vector2(x - goal_wide * 0.5 - goal_size * 0.6, shelf_y - 19.0), goal_size, _small)
	if met and shows_way_out:
		var way := StretchType.upper(tr(&"HUD_DRIVER_DOOR"))
		StretchType.draw(self, way, Vector2(right - StretchType.width(way, WAY_OUT_LETTER, _way), size.y - way_out_foot(_shelf.value[0])),
			WAY_OUT_LETTER, _way)


## Kapıyı söyleyen satırın ekranın tabanından yüksekliği. Dar pencerede eldeki eşyanın adının üstünden geçer.
func way_out_foot(shelf := TOUCH) -> float:
	return 14.0 + shelf * letter / 100.0 + 29.0 + letter * 0.45 + 22.0
