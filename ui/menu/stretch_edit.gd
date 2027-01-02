class_name StretchEdit
extends LineEdit
## Uzayan harflerle yazılan metin kutusu: ipten sarkan, sabıka fotoğrafındaki gibi bir levha.

const LETTER := 34.0

@export var title: StringName
## Boşken soluk yazılan metnin anahtarı.
@export var hint: StringName

var _text := StretchStyle.small(UiPalette.INK)
var _title := StretchStyle.small(UiPalette.CREAM)
var _grow := Springs.new(1, 100.0)
var _time := 0.0


func _init() -> void:
	_text.edge_width = 0.0
	_text.weight = 19.0
	material = StretchType.material()
	context_menu_enabled = false
	caret_blink = false
	custom_minimum_size = Vector2(380, 62)
	# Godot'nun kendi yazısı görünmez; yazma, yapıştırma ve imleç ondan gelir.
	for style: StringName in [&"normal", &"focus", &"read_only"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	for color: StringName in [&"font_color", &"caret_color", &"selection_color", &"font_selected_color",
			&"font_uneditable_color", &"font_placeholder_color"]:
		add_theme_color_override(color, Color.TRANSPARENT)
	add_theme_font_size_override(&"font_size", 30)


func _ready() -> void:
	text_changed.connect(func(_new: String) -> void: queue_redraw())
	focus_entered.connect(func() -> void: _grow.goal[0] = 108.0)
	focus_exited.connect(func() -> void: _grow.goal[0] = 100.0)
	# Godot, okla geçilen kutuya Enter'a basılmadan yazdırmaz; Esc'ten sonra da odakta ama sağır bırakır.
	focus_entered.connect(edit)
	editing_toggled.connect(func(on: bool) -> void:
		if not on and has_focus():
			_move_focus(SIDE_BOTTOM))


## Yazarken de yukarı ve aşağı oklar komşuya geçer.
func _gui_input(event: InputEvent) -> void:
	if MenuKeys.pressed(event, &"ui_up", true):
		_move_focus(SIDE_TOP)
	elif MenuKeys.pressed(event, &"ui_down", true) or event is InputEventJoypadButton and MenuKeys.pressed(event, &"ui_accept"):
		_move_focus(SIDE_BOTTOM)   # boşluk da ui_accept'tir ama burada yazıdır


func _move_focus(side: Side) -> void:
	var next := find_valid_focus_neighbor(side)
	if next:
		next.grab_focus()
		accept_event()


func _process(delta: float) -> void:
	_time += delta
	if _grow.step(delta) or has_focus():
		queue_redraw()


func _draw() -> void:
	var ink := Ink.new(4.0)
	for x: float in [34.0, size.x - 34.0]:
		ink.box(Rect2(x - 2, -70, 4, 76), UiPalette.CREAM_DIM)
	ink.box(Rect2(Vector2.ZERO, size), UiPalette.CREAM if has_focus() else UiPalette.CREAM_DIM.lightened(0.15), 9.0)
	for x: float in [34.0, size.x - 34.0]:
		ink.disc(Vector2(x, 10), Vector2(5, 5), UiPalette.WOOD_DARK, 6, false)
	ink.flush(self)
	var shown := StretchType.upper(text)
	var letter := minf(LETTER, LETTER * (size.x - 48.0) / maxf(StretchType.width(shown, LETTER, _text), 1.0))
	var at := Vector2(24, size.y - 11.0)
	if has_selection():
		var from := StretchType.width(shown.left(get_selection_from_column()), letter, _text)
		var to := StretchType.width(shown.left(get_selection_to_column()), letter, _text)
		ink.box(Rect2(at.x + from - 2, 12, to - from + 6, size.y - 20), UiPalette.FLAME[1], 0.0, false)
		ink.flush(self)
	_text.fill = UiPalette.INK
	if shown == "" and hint != &"" and not has_focus():
		shown = StretchType.upper(tr(hint))
		_text.fill = UiPalette.INK.lerp(UiPalette.CREAM_DIM, 0.55)
	StretchType.draw(self, shown, at, letter, _text, [_grow.value[0]])
	if has_focus() and fmod(_time, 1.0) < 0.6:
		var x := at.x + StretchType.width(shown.left(caret_column), letter, _text) + 5.0
		ink.box(Rect2(x, at.y - 40, 5, 42), UiPalette.SHOE, 0.0, false)
		ink.flush(self)
	StretchType.draw(self, StretchType.upper(tr(title)), Vector2(52, -14), 24.0, _title)
