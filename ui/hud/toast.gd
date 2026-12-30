class_name Toast
extends Control
## Büyük uyarılar. Harfler yere yapışık başlar, uzayarak gelir, kısalarak gider.
## Başka masalar EventBus.toast_requested(anahtar) yayar; metin ui/lang içindedir.

const HOLD := 2.8

## Anahtara göre renk. Listede olmayan uyarı krem renginde çıkar.
const _COLORS := {
	&"TOAST_OWNER_AWAKE": UiPalette.ALARM,
	&"TOAST_OWNER_SLEEPLESS": UiPalette.ALARM,
	&"TOAST_OWNER_STROLL": UiPalette.GOLD,
	&"TOAST_OWNER_ASLEEP": UiPalette.NIGHTCAP,
	&"TOAST_QUOTA_REACHED": UiPalette.GOLD,
	&"TOAST_GRABBED": UiPalette.CREW[4],
	&"TOAST_NIGHT_STAR": UiPalette.GOLD,
}
const _URGENT: Array[StringName] = [&"TOAST_OWNER_AWAKE", &"TOAST_OWNER_SLEEPLESS"]
const _LETTER := 72.0

## Gecenin gözdesinin etiketi; TOAST_NIGHT_STAR onun adını yazar.
var star := &""

var _queue: Array[StringName] = []
var _key := &""
var _left := 0.0
var _heights := Springs.new()
var _style := StretchStyle.big()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_heights.damping = 11.0
	EventBus.toast_requested.connect(show_toast)
	# Yalnızca bu makinede kalan uyarı; sinyal oynanış masasının işiyle gelir.
	if EventBus.has_signal(&"own_toast_requested"):
		EventBus.connect(&"own_toast_requested", show_toast)


func show_toast(key: StringName) -> void:
	if key == _key or _queue.has(key):
		return
	# Sahibin uyanması beklemez, ekrandakini iter.
	if key in _URGENT:
		_queue.push_front(key)
		_left = minf(_left, 0.0)
	else:
		_queue.append(key)


## Evre değişince önceki evrenin uyarıları eskir: soygun başladıysa şato hazırdır.
func clear() -> void:
	_queue.clear()
	_key = &""
	queue_redraw()


func current() -> StringName:
	return _key


func _process(delta: float) -> void:
	if _key == &"" and _queue.is_empty():
		return
	if _key == &"":
		_start(_queue.pop_front())
	_left -= delta
	if _left <= 0.0 and _heights.goal.size() > 0 and _heights.goal[0] != 0.0:
		_heights.damping = 24.0
		for i in _heights.goal.size():
			_heights.goal[i] = 0.0
	if not _heights.step(delta) and _left <= 0.0:
		_key = &""
	queue_redraw()


func _start(key: StringName) -> void:
	_key = key
	_left = HOLD
	_heights.damping = 11.0
	var text := _text()
	_heights.reset(text.length(), 0.0)
	for i in text.length():
		_heights.goal[i] = _goal(i)
	_style.fill = _COLORS.get(key, UiPalette.CREAM)
	_style.striped = _COLORS.has(key)
	if text.length() == 0:
		_key = &""


## Her uyarının duruşu farklı: uyanınca harfler dimdik, uyuyunca hafifçe çöker.
func _goal(i: int) -> float:
	match _key:
		&"TOAST_OWNER_AWAKE", &"TOAST_OWNER_SLEEPLESS":
			return 136.0
		&"TOAST_OWNER_ASLEEP":
			return maxf(116.0 - i * 1.0, 92.0)
		&"TOAST_QUOTA_REACHED":
			return 116.0
	return 105.0


func _text() -> String:
	var text := tr(_key)
	if _key == &"TOAST_NIGHT_STAR":
		text = text % UiText.title("ITEM_" + String(star).to_upper())
	return StretchType.upper(text)


func _draw() -> void:
	if _key == &"":
		return
	var text := _text()
	var letter := minf(_LETTER, _LETTER * (size.x - 160.0) / maxf(StretchType.width(text, _LETTER, _style), 1.0))
	StretchType.draw_centered(self, text, Vector2(size.x * 0.5, size.y), letter, _style, _heights.value)
