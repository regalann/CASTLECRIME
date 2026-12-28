class_name InteractView
extends Control
## Nişandaki eşya, kapı veya saklanma yeri: ne yapılır, değeri ne, yapılamıyorsa neden.
## Engel boysa eksik ya da fazla santimi söyler: "40 CM LAZIM".

const _HEIGHT_BLOCKS: Array[StringName] = [&"BLOCK_TOO_HIGH", &"BLOCK_TOO_TALL"]

var book: CrewBook

var _action := &""
var _subject := &""
var _value := 0
var _blocker := &""
var _needed := 0.0
var _progress := 0.0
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


func setup(crew: CrewBook) -> void:
	book = crew
	book.changed.connect(queue_redraw)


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


## Uzamak gerekiyorsa artı, kısalmak gerekiyorsa eksi santim. Boyla ilgisi yoksa 0.
func missing_cm() -> int:
	var me := book.local() if book else null
	if me == null or not _HEIGHT_BLOCKS.has(_blocker):
		return 0
	var gap := _needed - me.height
	return maxi(ceili(gap * 100.0 - 0.01), 0) if _blocker == &"BLOCK_TOO_HIGH" else mini(floori(gap * 100.0 + 0.01), 0)


func _process(delta: float) -> void:
	if is_visible_in_tree() and _grow.step(delta):
		queue_redraw()


func _draw() -> void:
	var grow := _grow.value[0]
	if grow <= 1.0:
		return
	var at := Vector2(size.x * 0.5, size.y * 0.61)
	var name_text := UiText.title(_subject)
	if _blocker == &"":
		var text := tr(_action) + ": " + name_text
		var right := KeyHint.draw(self, Controls.INTERACT, text, at, _progress_heights(StretchType.upper(text), grow))
		if _value > 0:
			_draw_value(Vector2(right + 26.0, at.y), grow)
		return
	var cm := missing_cm()
	if cm == 0:
		_note.fill = UiPalette.CREAM
		StretchType.draw_centered(self, StretchType.upper(name_text + ": " + tr(_blocker)), at, 24.0, _note, [grow])
		return
	_note.fill = UiPalette.CREAM
	StretchType.draw_centered(self, StretchType.upper(name_text), at - Vector2(0, 30), 22.0, _note, [grow])
	var line := tr(&"BLOCK_NEED_CM" if cm > 0 else &"BLOCK_SPARE_CM") % absi(cm)
	# Eksik çoksa yazı da uzar
	var tall := grow * (1.0 + minf(absi(cm), 85) / 85.0 * 0.9 if cm > 0 else 0.62)
	StretchType.draw_centered(self, StretchType.upper(line), at + Vector2(0, 14.0 + 32.0 * tall / 100.0), 32.0, _gap, [tall])


## Basılı tutulan işte harfler soldan sağa sırayla uzar.
func _progress_heights(text: String, grow: float) -> PackedFloat32Array:
	if _progress <= 0.0:
		return [grow]
	var out := PackedFloat32Array()
	for i in text.length():
		out.append(grow * (1.0 + 0.75 * clampf(_progress * (text.length() + 2.0) - i, 0.0, 1.0)))
	return out


func _draw_value(at: Vector2, grow: float) -> void:
	var ink := Ink.new(4.0)
	ink.disc(at + Vector2(6, -12), Vector2(13, 13) * grow / 100.0, UiPalette.GOLD, 8)
	ink.disc(at + Vector2(6, -12), Vector2(7, 7) * grow / 100.0, UiPalette.GOLD_DARK, 8, false)
	ink.flush(self)
	_note.fill = UiPalette.GOLD
	StretchType.draw(self, UiText.money(_value), at + Vector2(28, 0), 26.0, _note, [grow])
