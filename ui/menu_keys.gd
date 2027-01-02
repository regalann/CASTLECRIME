class_name MenuKeys
extends RefCounted
## Menülerin tuşları. Godot kolun yön tuşlarını ve sol çubuğunu menülere kendisi bağlar ama seçme ve geri düğmesini bağlamaz.

const PAD: Dictionary[StringName, JoyButton] = { &"ui_accept": JOY_BUTTON_A, &"ui_cancel": JOY_BUTTON_B }
const ARROWS: Array[StringName] = [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]

static var _stick_frame: Dictionary[StringName, int] = {}


## Birden çok kez çağrılabilir. Hangi kol olduğu fark etmez; Godot'nun okları yalnızca ilk kolu dinler.
static func add_pad() -> void:
	for action in PAD:
		var button := InputEventJoypadButton.new()
		button.button_index = PAD[action]
		button.device = Controls.ALL_DEVICES
		if not InputMap.action_has_event(action, button):
			InputMap.action_add_event(action, button)
	for action in ARROWS:
		for event in InputMap.action_get_events(action):
			event.device = Controls.ALL_DEVICES


## Olay bu eylemin yeni basışı mı? İtilen çubuk her kıpırtısında yeni olay yollar; bir itiş bir adımdır.
static func pressed(event: InputEvent, action: StringName, repeats := false) -> bool:
	if not event.is_action_pressed(action, repeats):
		return false
	if event is not InputEventJoypadMotion:
		return true
	var frame := Engine.get_process_frames()
	if not Input.is_action_just_pressed(action) or _stick_frame.get(action, -1) == frame:
		return false
	_stick_frame[action] = frame
	return true


## Menüyü kapatan tuş daha bırakılmadı mı? Oyunda boşluk ve A zıplatır, B çömeltir, sol tık eldekini atar.
static func are_held() -> bool:
	return Input.is_action_pressed(&"ui_accept") or Input.is_action_pressed(&"ui_cancel") \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
