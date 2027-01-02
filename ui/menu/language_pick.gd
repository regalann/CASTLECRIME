class_name LanguagePick
extends Control
## Ana menünün köşesindeki dil seçimi: diller yan yana durur, seçili olan uzundur.
## Ayarlardaki "Dil" satırıyla aynı değeri değiştirir ve hemen kaydeder.

signal changed(code: String)

const LETTER := 32.0
const GAP := 30.0
## UiSettings.LANGUAGES ile aynı sırada; her dilin adı kendi dilinde yazılır.
const KEYS: Array[StringName] = [&"SET_TURKISH", &"SET_ENGLISH"]

var _style := StretchStyle.small()
var _heights := Springs.new(KEYS.size(), 100.0)


func _init() -> void:
	focus_mode = FOCUS_ALL
	material = StretchType.material()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(380, 60)


func _ready() -> void:
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	visibility_changed.connect(_aim.bind(true))
	_aim(true)


func current() -> int:
	return UiSettings.LANGUAGES.find(UiSettings.current_language())


func choose(index: int) -> void:
	index = clampi(index, 0, KEYS.size() - 1)
	if index == current():
		return
	UiSettings.language = UiSettings.LANGUAGES[index]
	UiSettings.apply_language()
	UiSettings.write()
	_aim()
	changed.emit(UiSettings.language)


## Her dilin tıklanan yeri, bu düğümün koordinatında.
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var x := 0.0
	for key in KEYS:
		var wide := StretchType.width(_word(key), LETTER, _style)
		out.append(Rect2(x, 0.0, wide, size.y))
		x += wide + GAP
	return out


func _word(key: StringName) -> String:
	return StretchType.upper(tr(key))


func _aim(now := false) -> void:
	for i in KEYS.size():
		_heights.goal[i] = 118.0 if i == current() else 92.0
		if now:
			_heights.value[i] = _heights.goal[i]
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null:
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var spots := rects()
			for i in spots.size():
				if spots[i].grow_individual(GAP * 0.5, 0.0, GAP * 0.5, 0.0).has_point(click.position):
					choose(i)
			accept_event()
	elif MenuKeys.pressed(event, &"ui_left", true):
		choose(current() - 1)
		accept_event()
	elif MenuKeys.pressed(event, &"ui_right", true):
		choose(current() + 1)
		accept_event()
	elif MenuKeys.pressed(event, &"ui_accept"):
		choose((current() + 1) % KEYS.size())
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_aim()


func _process(delta: float) -> void:
	if is_visible_in_tree() and _heights.step(delta):
		queue_redraw()


func _draw() -> void:
	var spots := rects()
	var on := current()
	for i in KEYS.size():
		if i == on:
			_style.fill = UiPalette.GOLD.lightened(0.3) if has_focus() else UiPalette.CREAM
		else:
			_style.fill = UiPalette.CREAM_DIM.lightened(0.12)
		StretchType.draw(self, _word(KEYS[i]), Vector2(spots[i].position.x, size.y - 8.0), LETTER, _style, [_heights.value[i]])
