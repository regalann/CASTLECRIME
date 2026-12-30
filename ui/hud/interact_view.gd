class_name InteractView
extends Control
## Nişandaki eşya, kapı veya saklanma yeri: ne yapılır, değeri ne, yapılamıyorsa neden.
## Engel boysa eksik ya da fazla santimi söyler: "40 CM LAZIM".

## Değer: uzamak mı gerekiyor (1), kısalmak mı (-1), tam o boy mu (0).
const _HEIGHT_BLOCKS: Dictionary[StringName, int] = {
	&"BLOCK_TOO_HIGH": 1, &"BLOCK_NEEDS_DEEP_VOICE": 1,
	&"BLOCK_TOO_TALL": -1, &"BLOCK_NEEDS_THIN_VOICE": -1,
	&"BLOCK_WRONG_HEIGHT": 0,
}
const _VOICE_BLOCKS: Array[StringName] = [&"BLOCK_NEEDS_DEEP_VOICE", &"BLOCK_NEEDS_THIN_VOICE"]
const _DOORS: Array[StringName] = [&"DOOR", &"CELL_DOOR"]
const _MEASURE := &"ACTION_MEASURE"
const _TOO_EXPENSIVE := &"BLOCK_TOO_EXPENSIVE"
## Tek basışla olmayan işler; altlarında "basılı tut" yazar.
const HELD: Array[StringName] = [&"ACTION_END_DAY", &"ACTION_FREE", &"ACTION_PULL_FREE", &"ACTION_HOLD_SHUT", &"ACTION_FORCE_OUT",
	&"ACTION_BUY", &"ACTION_DEPART", &"ACTION_STEAL"]
## Sahip kapağı açarken; bir saniyesi vardır.
const _URGENT: Array[StringName] = [&"ACTION_SLAM", &"ACTION_LEAP"]

var book: CrewBook
var hideout: HideoutBook

var _action := &""
var _subject := &""
var _value := 0
var _blocker := &""
var _needed := 0.0
var _progress := 0.0
var _held_spot := -1   # kapağını dışarıdan tuttuğu saklanma yeri
var _pushed := false   # içerideki arkadaşı o kapağa yükleniyor
var _grow := Springs.new(1, 0.0)
var _note := StretchStyle.small()
var _gap := StretchStyle.big(UiPalette.GOLD)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_gap.edge_width = 4.0
	EventBus.interact_target_changed.connect(_on_target)
	EventBus.interact_progress_changed.connect(func(ratio: float) -> void:
		_progress = clampf(ratio, 0.0, 1.0)
		queue_redraw())
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void:
		_on_target(&"", &"", 0, &"", 0.0))
	EventBus.hide_held.connect(_on_hide_held)
	EventBus.hide_state_changed.connect(_on_hide_state)


func setup(crew: CrewBook, base: HideoutBook) -> void:
	book = crew
	hideout = base
	book.changed.connect(queue_redraw)
	hideout.changed.connect(queue_redraw)


func _on_target(action: StringName, subject: StringName, value: int, blocker: StringName, needed_height: float) -> void:
	_progress = 0.0
	if action == &"":
		_grow.goal[0] = 0.0
		return
	if _action != action or _subject != subject or _blocker != blocker:
		_grow.value[0] = 40.0
	_action = action
	_subject = subject
	_value = value
	_blocker = blocker
	_needed = needed_height
	_grow.goal[0] = 100.0
	queue_redraw()


func _on_hide_held(spot: int, by: int, _grip: Vector3) -> void:
	if book and by == book.local_id:
		_held_spot = spot
		_pushed = false
	elif spot == _held_spot:
		_held_spot = -1


func _on_hide_state(spot: int, state: int) -> void:
	if spot == _held_spot:
		_pushed = state & HideSpot.PUSHING != 0
		queue_redraw()


## Uzamak gerekiyorsa artı, kısalmak gerekiyorsa eksi santim. Boyla ilgisi yoksa 0.
func missing_cm() -> int:
	var me := book.local() if book else null
	if me == null or not _HEIGHT_BLOCKS.has(_blocker):
		return 0
	var gap := _needed - me.height
	var way := _HEIGHT_BLOCKS[_blocker]
	if way > 0 or (way == 0 and gap > 0.0):
		return maxi(ceili(gap * 100.0 - 0.01), 0)
	return mini(floori(gap * 100.0 + 0.01), 0)


## Eldeki ok sol tıkla atılır (konu: kalan ok, DARTS_3), geri kalan her iş etkileşim tuşuyladır.
func key() -> StringName:
	return Controls.USE_ITEM if _subject.begins_with("DARTS_") else Controls.INTERACT


## Yapılacak işin altındaki açıklama; yoksa &"".
func note() -> StringName:
	if _blocker != &"":
		return &""
	if _URGENT.has(_action):
		return &"HIDE_NOW"
	if _DOORS.has(_subject) and book.stuck_in_room():
		return &"GIANT_STUCK"
	if _action == &"ACTION_HOLD_SHUT" and _pushed and _held_spot >= 0:
		return &"HIDE_PUSHED"
	return &"HUD_HOLD_KEY" if HELD.has(_action) else &""


## Üsteki durağın açıklaması: basamağı ve etkisi, hedefi, kamyonetteki yer.
func stop_note() -> String:
	return hideout.note(_subject, book.members.size())


func _process(delta: float) -> void:
	if is_visible_in_tree() and _grow.step(delta):
		queue_redraw()


func _draw() -> void:
	var grow := _grow.value[0]
	if grow <= 1.0:
		return
	# Ok atarken ekranın altına iner: tahtanın, saplanan okların ve elin önü açık kalır.
	var at := Vector2(size.x * 0.5, size.y * (0.91 if _subject.begins_with("DARTS") else 0.61))
	var name_text := UiText.title(_subject)
	if _action == _MEASURE and _blocker == &"":
		# Kapı kendi açılır, basılacak tuş yok
		_note.fill = UiPalette.GOLD
		StretchType.draw_centered(self, StretchType.upper(tr(&"GATE_RIGHT")), at, 34.0, _note, [grow])
		return
	if _blocker == &"":
		var text := tr(_action) + ": " + name_text
		var right := KeyHint.draw(self, key(), text, at, _progress_heights(StretchType.upper(text), grow))
		if _value > 0:
			_draw_value(Vector2(right + 26.0, at.y), grow)
		var under := at + Vector2(0, 48)
		if note() != &"":
			_draw_under(tr(note()), under, grow)
			under.y += 40.0
		_draw_under(stop_note(), under, grow, UiPalette.CREAM)
		return
	var cm := missing_cm()
	_note.fill = UiPalette.CREAM
	if cm == 0:
		var refused := StretchType.upper(name_text + ": " + tr(_blocker))
		StretchType.draw_centered(self, refused, at, 30.0, _note, [grow])
		if _blocker == _TOO_EXPENSIVE:
			_draw_value(at + Vector2(StretchType.width(refused, 30.0, _note) * 0.5 + 26.0, 0), grow)
		_draw_under(stop_note(), at + Vector2(0, 44), grow, UiPalette.CREAM)
		return
	if _VOICE_BLOCKS.has(_blocker):
		name_text += ": " + tr(_blocker)
	StretchType.draw_centered(self, StretchType.upper(name_text), at - Vector2(0, 34), 28.0, _note, [grow])
	var line := gap_text(cm)
	# Uzaman gerekiyorsa yazı biraz uzun, kısalman gerekiyorsa biraz basık
	var tall := grow * (1.15 if cm > 0 else 0.92)
	StretchType.draw_centered(self, StretchType.upper(line), at + Vector2(0, 14.0 + 38.0 * tall / 100.0), 38.0, _gap, [tall])
	var friends := book.friends_needed(_needed) if cm > 0 else 0
	if friends > 1:
		_draw_under(tr(&"BLOCK_FRIENDS") % friends, at + Vector2(0, 100), grow)


func _draw_under(text: String, at: Vector2, grow: float, color := UiPalette.GOLD) -> void:
	_note.fill = color
	StretchType.draw_centered(self, StretchType.upper(text), at, 28.0, _note, [grow])


## Bir metreden az farkı santimle, fazlasını metreyle söyler.
func gap_text(cm: int) -> String:
	if absi(cm) < 100:
		return tr(&"BLOCK_NEED_CM" if cm > 0 else &"BLOCK_SPARE_CM") % absi(cm)
	return tr(&"BLOCK_NEED_M" if cm > 0 else &"BLOCK_SPARE_M") % UiText.metres(absi(cm) / 100.0)


## Basılı tutulan işte harfler soldan sağa sırayla uzar.
func _progress_heights(text: String, grow: float) -> PackedFloat32Array:
	if _progress <= 0.0:
		return [grow]
	var out := PackedFloat32Array()
	for i in text.length():
		out.append(grow * (1.0 + 0.25 * clampf(_progress * (text.length() + 2.0) - i, 0.0, 1.0)))
	return out


func _draw_value(at: Vector2, grow: float) -> void:
	var ink := Ink.new(4.0)
	ink.disc(at + Vector2(6, -12), Vector2(13, 13) * grow / 100.0, UiPalette.GOLD, 8)
	ink.disc(at + Vector2(6, -12), Vector2(7, 7) * grow / 100.0, UiPalette.GOLD_DARK, 8, false)
	ink.flush(self)
	_note.fill = UiPalette.GOLD
	StretchType.draw(self, UiText.money(_value), at + Vector2(28, 0), 32.0, _note, [grow])
