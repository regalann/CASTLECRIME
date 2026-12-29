class_name HideoutView
extends Control
## Üste gezerken: sağ altta ortak kasa, üstte gecenin şatosu. Kasanın parası boyla ölçülür: kazandıkça kule uzar.

const LETTER := 58.0
const COINS_MAX := 18
const _COIN := Vector2(78.0, 13.0)
const _RIGHT := 34.0
const _FLOAT := 1.8       # sn, "+320" yazısı bu kadar kalır

var hideout: HideoutBook
## Yola nasıl çıkılacağı bu odada ilk yolculuğa kadar yazar.
var shows_way_out := true:
	set(value):
		shows_way_out = value
		queue_redraw()

var _money := 0
var _seen := false        # kasanın ilk hâli kazanç gibi sayılmaz
var _shown := 0.0
var _quota := 0
var _change := 0
var _change_left := 0.0
var _coins := Springs.new(COINS_MAX, 0.0)
var _digits := Springs.new(9, 100.0)
var _number := StretchStyle.big(UiPalette.GOLD)
var _small := StretchStyle.small()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_coins.damping = 11.0
	_number.edge_width = 4.0
	EventBus.loot_total_changed.connect(func(_total: int, quota: int) -> void:
		_quota = quota
		queue_redraw())
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, _day: int) -> void:
		_change_left = 0.0
		if phase != EventBus.Phase.LOBBY:
			shows_way_out = false)


func setup(book: HideoutBook) -> void:
	hideout = book
	hideout.changed.connect(_on_changed)


## Paranın kulesindeki altın sayısı: ilk altınlar çabuk, sonrakiler gittikçe pahalı.
static func coins(money: int) -> int:
	return 0 if money <= 0 else clampi(ceili(2.4 * log(1.0 + money / 80.0) / log(2.0)), 1, COINS_MAX)


func _on_changed() -> void:
	if hideout.money != _money:
		if visible and _seen:
			_change = hideout.money - _money
			_change_left = _FLOAT
			_digits.value.fill(128.0 if _change > 0 else 78.0)
		else:
			_shown = hideout.money
		_money = hideout.money
	_seen = hideout.known
	for i in COINS_MAX:
		_coins.goal[i] = 100.0 if i < coins(_money) else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var moving := _coins.step(delta)
	moving = _digits.step(delta) or moving
	if int(_shown) != _money:
		_shown = move_toward(_shown, _money, maxf(absf(_money - _shown) * 6.0, 30.0) * delta)
		moving = true
	if _change_left > 0.0:
		_change_left -= delta
		moving = true
	if moving:
		queue_redraw()


func _draw() -> void:
	if hideout:
		_draw_safe()
		_draw_tonight()


func _draw_safe() -> void:
	var foot := Vector2(size.x - _RIGHT - _COIN.x * 0.5, size.y - 22.0)
	var ink := Ink.new(3.0)
	ink.box(Rect2(foot.x - _COIN.x * 0.5 - 12.0, foot.y, _COIN.x + 24.0, 10.0), UiPalette.WOOD)
	var y := foot.y
	for i in COINS_MAX:
		var tall := _COIN.y * _coins.value[i] / 100.0
		if tall < 1.0:
			continue
		# Elle dizilmiş gibi hafif kaymış
		var x: float = foot.x - _COIN.x * 0.5 + [0.0, 5.0, -3.0, 2.0, -5.0][i % 5]
		ink.box(Rect2(x, y - tall, _COIN.x, tall), UiPalette.GOLD if i % 2 == 0 else UiPalette.GOLD_DARK, 4.0)
		y -= tall
	ink.flush(self)
	var number := UiText.money(roundi(_shown))
	var right := foot.x - _COIN.x * 0.5 - 30.0
	var wide := StretchType.width(number, LETTER, _number, true)
	StretchType.draw(self, number, Vector2(right - wide, foot.y + 6.0), LETTER, _number, _digits.value, [], true)
	var label := StretchType.upper(tr(&"HIDEOUT_SAFE"))
	_small.fill = UiPalette.CREAM
	StretchType.draw(self, label, Vector2(right - StretchType.width(label, 27.0, _small), foot.y - LETTER - 14.0), 27.0, _small)
	if _change_left > 0.0:
		var age := 1.0 - _change_left / _FLOAT
		_small.fill = UiPalette.CREW[2] if _change > 0 else UiPalette.ALARM
		var text := ("+" if _change > 0 else "-") + UiText.money(absi(_change))
		StretchType.draw(self, text, Vector2(right - StretchType.width(text, 40.0, _small), foot.y - LETTER - 58.0 - 26.0 * age),
			40.0, _small, [100.0 * minf(1.0, (1.0 - age) * 4.0)])


func _draw_tonight() -> void:
	var x := size.x * 0.5
	_small.fill = UiPalette.CREAM
	StretchType.draw_centered(self, StretchType.upper(tr(&"HIDEOUT_TONIGHT")), Vector2(x, 50.0), 26.0, _small)
	_small.fill = UiPalette.GOLD
	StretchType.draw_centered(self, StretchType.upper(UiText.title("CASTLE_" + String(Castles.for_day(hideout.castle).id).to_upper())),
		Vector2(x, 98.0), 38.0, _small)
	_small.fill = UiPalette.CREAM
	StretchType.draw_centered(self, StretchType.upper("%s %s" % [tr(&"HUD_TARGET"), UiText.money(_quota)]), Vector2(x, 138.0), 28.0, _small)
	if shows_way_out:
		_small.fill = UiPalette.GOLD
		StretchType.draw_centered(self, StretchType.upper(tr(&"HIDEOUT_WAY_OUT")), Vector2(x, 188.0), 30.0, _small)
