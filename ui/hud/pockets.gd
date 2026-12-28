class_name Pockets
extends Control
## Cepler ve sağlarında eldeki büyük eşya. Seçili cep yükselir, içindeki eşya dışarı uzanır.
## Düğümün alt kenarı ekranın tabanıdır.

const COUNT := InteractTuning.POCKETS
const HAND := InteractTuning.HANDS
const STEP := 104.0
const _WIDE := 92.0
const _HAND_GAP := 40.0
## Ortadaki cebin ortasından sol ve sağ kenara; sağda büyük eşyanın yeri de vardır.
const LEFT := STEP * (COUNT - 1) * 0.5 + _WIDE * 0.5
const RIGHT := STEP * (COUNT + 1) * 0.5 + _HAND_GAP + 80.0
const _TALL := 74.0
const _ICON := 86.0
const _ICONS_MAX := 12
const _CHOSEN_RISE := 24.0
const _NAME_GAP := 66.0
const _NAME_LETTER := 27.0

var book: CrewBook

var _items := _nothing()
var _active := 0
var _rise := Springs.new(COUNT + 1, 0.0)
var _icons: Dictionary[StringName, ItemIcon] = {}
var _name := StretchStyle.small()
var _number := StretchStyle.small()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_aim()
	EventBus.inventory_changed.connect(_on_inventory)
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, _day: int) -> void:
		if phase == EventBus.Phase.LOBBY and book != null:
			_on_inventory(book.local_id, _nothing(), 0))


func setup(crew: CrewBook) -> void:
	book = crew


static func _nothing() -> Array[StringName]:
	var out: Array[StringName] = []
	out.resize(COUNT + 1)
	out.fill(&"")
	return out


func items() -> Array[StringName]:
	return _items


func _on_inventory(peer_id: int, carried: Array[StringName], active: int) -> void:
	if book == null or peer_id != book.local_id:
		return
	for i in _items.size():
		var now := _key(carried[i]) if i < carried.size() else &""
		if now != &"" and now != _items[i]:
			_rise.value[i] = -30.0  # yeni eşya cebe aşağıdan girer
			_load_icon(now)
		_items[i] = now
	_active = clampi(active, 0, HAND)
	_aim()


## Etkileşim masası etiketi gönderir: "grandfather_clock". Adlar ve resimler "ITEM_GRANDFATHER_CLOCK" ile bulunur.
static func _key(tag: StringName) -> StringName:
	if tag == &"" or tag.begins_with("ITEM_"):
		return tag
	return StringName("ITEM_" + String(tag).to_upper())


func _aim() -> void:
	for i in _rise.goal.size():
		_rise.goal[i] = _CHOSEN_RISE if i == _active else 0.0
	queue_redraw()


func _load_icon(key: StringName) -> void:
	if _icons.has(key):
		return
	if _icons.size() >= _ICONS_MAX:
		for old: StringName in _icons.keys():
			if not _items.has(old):
				if _icons[old] != null:
					_icons[old].queue_free()
				_icons.erase(old)
	var icon := ItemIcon.create(key)
	_icons[key] = icon
	if icon != null:
		add_child(icon)


func _process(delta: float) -> void:
	if is_visible_in_tree() and _rise.step(delta):
		queue_redraw()


func _draw() -> void:
	if book == null:
		return
	var me := book.local()
	var color := CrewBook.color(me.slot if me else 0)
	var x := _WIDE * 0.5
	for i in COUNT:
		_draw_pocket(i, Vector2(x + STEP * i, size.y + 6.0), color)
	if _items[HAND] != &"":
		_draw_hands(Vector2(x + STEP * COUNT + _HAND_GAP, size.y + 6.0), color)
	# Yalnızca seçili olanın adı yazılır; uzun ad yandaki göstergelere taşmaz
	if _items[_active] != &"":
		var text := StretchType.upper(UiText.title(_items[_active]))
		var half := StretchType.width(text, _NAME_LETTER, _name) * 0.5
		var at_x := x + STEP * _active + (_HAND_GAP if _active == HAND else 0.0)
		StretchType.draw_centered(self, text, Vector2(clampf(at_x, half, size.x - half),
			size.y - _TALL - _rise.value[_active] - _NAME_GAP), _NAME_LETTER, _name)


## Seçili eşyanın adının üst kenarı, ekranın tabanından.
static func name_top() -> float:
	return _TALL + _CHOSEN_RISE + _NAME_GAP + _NAME_LETTER


func _draw_pocket(i: int, foot: Vector2, color: Color) -> void:
	var rise := _rise.value[i]
	var top := foot.y - _TALL - rise
	if _items[i] != &"":
		_draw_item(_items[i], Vector2(foot.x, top + 12.0 - rise * 0.3))
	var ink := Ink.new(4.0)
	var full := _items[i] != &""
	var cloth := color if i == _active else color.lerp(UiPalette.INK, 0.35)
	if not full:
		cloth = cloth.lerp(UiPalette.INK, 0.35)
	var half := _WIDE * 0.5
	ink.shape([Vector2(foot.x - half, top), Vector2(foot.x + half, top), Vector2(foot.x + half - 5, foot.y - 18),
		Vector2(foot.x, foot.y + 6), Vector2(foot.x - half + 5, foot.y - 18)], cloth)
	ink.box(Rect2(foot.x - half - 3, top - 5, _WIDE + 6, 17), UiPalette.CREAM if i == _active else UiPalette.CREAM_DIM)
	for side: float in [-1.0, 1.0]:
		ink.disc(Vector2(foot.x + side * (half - 7), top + 3.5), Vector2(4, 4), UiPalette.GOLD_DARK, 6, false)
	ink.flush(self)
	_number.fill = UiPalette.CREAM if i == _active else UiPalette.CREAM_DIM
	StretchType.draw_centered(self, str(i + 1), Vector2(foot.x, foot.y - 22.0 - rise * 0.4), 25.0, _number)


## Büyük eşyayı alttan tutan iki eldiven.
func _draw_hands(foot: Vector2, color: Color) -> void:
	var lift := _rise.value[HAND]
	_draw_item(_items[HAND], foot - Vector2(0, 54.0 + lift), 1.35)
	var ink := Ink.new(4.0)
	for side: float in [-1.0, 1.0]:
		var hand := foot + Vector2(side * 48.0, -40.0 - lift)
		ink.shape([hand + Vector2(-13, 8), hand + Vector2(13, 8), foot + Vector2(side * 62.0 + 17, 10), foot + Vector2(side * 62.0 - 17, 10)], color)
		ink.box(Rect2(hand.x - 16, hand.y + 4, 32, 11), UiPalette.CREAM)
		ink.disc(hand - Vector2(0, 8), Vector2(18, 16), UiPalette.CHARCOAL, 7)
	ink.flush(self)


func _draw_item(key: StringName, foot: Vector2, scale_by := 1.0) -> void:
	var icon: ItemIcon = _icons.get(key)
	var side := _ICON * scale_by
	if icon != null:
		# Doku UV kullanır; kazak çizgisi yalnızca harflere uygulanır (bkz. stretch.gdshader)
		draw_texture_rect(icon.get_texture(), Rect2(foot.x - side * 0.5, foot.y - side, side, side), false)
		return
	# Modeli olmayan eşya: ağzı bağlı küçük bir çıkın
	var ink := Ink.new(4.0)
	ink.disc(foot - Vector2(0, side * 0.32), Vector2(side * 0.34, side * 0.32), UiPalette.CREAM_DIM, 8)
	ink.shape([foot + Vector2(-9, -side * 0.60), foot + Vector2(9, -side * 0.60), foot + Vector2(17, -side * 0.82),
		foot + Vector2(-17, -side * 0.82)], UiPalette.CREAM_DIM)
	ink.box(Rect2(foot.x - 11, foot.y - side * 0.63, 22, 7), UiPalette.SHOE)
	ink.flush(self)
