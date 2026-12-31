class_name KeyBinds
extends RefCounted
## Oyuncunun değiştirdiği tuşlar. Varsayılanlar Controls'tadır; kolun tuşlarına dokunulmaz.

## Ayar ekranındaki sıra. InputMap'te olmayan eylem listelenmez.
const ACTIONS: Array[StringName] = [
	Controls.MOVE_FORWARD, Controls.MOVE_BACK, Controls.MOVE_LEFT, Controls.MOVE_RIGHT,
	Controls.RUN, Controls.CROUCH, Controls.SNEAK, Controls.JUMP, Controls.GIVE_HEIGHT,
	Controls.INTERACT, Controls.USE_ITEM, Controls.DROP_ITEM,
	Controls.SLOT_1, Controls.SLOT_2, Controls.SLOT_3, Controls.SLOT_4, Controls.SLOT_5,
	Controls.PUSH_TO_TALK, &"hum", &"emote",
]

static var _defaults: Dictionary[StringName, InputEvent] = {}


static func actions() -> Array[StringName]:
	return ACTIONS.filter(func(action: StringName) -> bool: return InputMap.has_action(action))


## Eylemin klavye ya da fare girdisi; yoksa null.
static func event_of(action: StringName) -> InputEvent:
	if InputMap.has_action(action):
		for event in InputMap.action_get_events(action):
			if event is InputEventKey or event is InputEventMouseButton:
				return event
	return null


## Kayıttaki tuşları uygular; kayıtta olmayan eylem varsayılanına döner.
static func apply(saved: Dictionary) -> void:
	for action in actions():
		if not _defaults.has(action):
			_defaults[action] = event_of(action)
		var event := unpack(saved.get(String(action), ""))
		_put(action, event if event != null else _defaults[action])


## Yeni tuşu verir. Tuş başka eylemdeyse ikisi yer değiştirir, böylece hiçbir eylem tuşsuz kalmaz.
static func assign(action: StringName, event: InputEvent, saved: Dictionary) -> void:
	var old := event_of(action)
	for other in actions():
		if other != action and pack(event_of(other)) == pack(event):
			_put(other, old)
			saved[String(other)] = pack(old)
	_put(action, event)
	saved[String(action)] = pack(event)


static func _put(action: StringName, event: InputEvent) -> void:
	var old := event_of(action)
	if old != null:
		InputMap.action_erase_event(action, old)
	if event != null:
		InputMap.action_add_event(action, event)


## Ayar dosyasında saklanan hâli: "key:87" ya da "mouse:2".
static func pack(event: InputEvent) -> String:
	if event is InputEventKey:
		return "key:%d" % (event as InputEventKey).physical_keycode
	if event is InputEventMouseButton:
		return "mouse:%d" % (event as InputEventMouseButton).button_index
	return ""


static func unpack(text: Variant) -> InputEvent:
	if not text is String:
		return null
	var code := (text as String).get_slice(":", 1).to_int()
	var event: InputEvent
	if (text as String).begins_with("key:"):
		event = InputEventKey.new()
		(event as InputEventKey).physical_keycode = code as Key
	elif (text as String).begins_with("mouse:"):
		event = InputEventMouseButton.new()
		(event as InputEventMouseButton).button_index = code as MouseButton
	if event == null or code <= 0:
		return null
	event.device = Controls.ALL_DEVICES
	return event


## Ekrandaki adı. Özel tuşlar ve fare düğmeleri çevrilir, harfler klavye düzenine göre yazılır.
static func label(action: StringName) -> String:
	var event := event_of(action)
	if event == null:
		return "?"
	if event is InputEventMouseButton:
		var button := (event as InputEventMouseButton).button_index
		var number := "KEY_MOUSE_%d" % button
		var text := String(TranslationServer.translate(number))
		return text if text != number else "M%d" % button
	var code := (event as InputEventKey).physical_keycode
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(code)
	var name := OS.get_keycode_string(code)
	var key := "KEY_" + name.to_upper().replace(" ", "_")
	var translated := String(TranslationServer.translate(key))
	return translated if translated != key else name
