class_name MenuScreen
extends Control
## Bütün menülerin iskeleti: arkada mum ışığı, altta yan yana dikilen kelimeler.

const FLOOR := 104.0
const MENU_TALL := 260.0

var backdrop := Backdrop.new()
var menu := StandingMenu.new()

var _note := StretchStyle.small(UiPalette.GOLD)
var _text := StretchStyle.small()
var _big := StretchStyle.big()


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	material = StretchType.material()
	visible = false
	backdrop.floor_height = FLOOR
	backdrop.show_behind_parent = true
	add_child(backdrop)
	add_child(menu)
	menu.anchor_top = 1.0
	menu.anchor_bottom = 1.0
	menu.anchor_right = 1.0
	menu.offset_top = -FLOOR - MENU_TALL + 6.0
	menu.offset_bottom = -FLOOR + 6.0


func open() -> void:
	if visible:
		return
	visible = true
	_refresh()
	menu.select_first()   # yoksa molada Enter'a basan, geçen sefer seçtiği "Ayrıl" ile oyundan çıkar
	menu.grab_focus.call_deferred()


func close() -> void:
	visible = false


## Alt sınıf kelimeleri ve yazıları buradan günceller.
func _refresh() -> void:
	queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		backdrop.light = menu.position + menu.light


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_refresh()


func _write(text: String, at: Vector2, letter: float, style: StretchStyle, height := 100.0) -> void:
	StretchType.draw_centered(self, StretchType.upper(text), at, letter, style, [height])
