class_name KeysScreen
extends SettingsScreen
## Tuş değiştirme: satırı seç, yeni tuşa bas. Başka eylemin tuşuysa ikisi yer değiştirir. Esc vazgeçer.

const _RESET := &"SET_KEYS_RESET"

var _waiting := &""


func _init() -> void:
	super()
	title_key = &"SET_KEYS"


func waiting_for() -> StringName:
	return _waiting


func _build() -> void:
	_waiting = &""
	var actions := KeyBinds.actions()
	for i in actions.size():
		var action := actions[i]
		_choice(0 if i * 2 < actions.size() else 1, StringName("ACT_" + String(action).to_upper()), [action],
			func() -> int: return 0, func(_i: int) -> void: _waiting = action)
	_choice(1, _RESET, [&"SET_RESET"], func() -> int: return 0, func(_i: int) -> void:
		UiSettings.keys = {}
		KeyBinds.apply({}))


func _option_text(key: StringName) -> String:
	if key == _waiting and _waiting != &"":
		return StretchType.upper(tr(&"SET_PRESS_KEY"))
	if KeyBinds.ACTIONS.has(key):
		return StretchType.upper(KeyBinds.label(key))
	return super(key)


## Sağ-sol tuşları burada yanlışlıkla dinlemeye geçirmesin.
func change(_step: int) -> void:
	pass


func _gui_input(event: InputEvent) -> void:
	if _waiting == &"":
		super(event)
		return
	accept_event()
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_waiting = &""
	elif event is InputEventKey or event is InputEventMouseButton:
		var clean := KeyBinds.unpack(KeyBinds.pack(event))
		if clean != null:
			KeyBinds.assign(_waiting, clean, UiSettings.keys)
			_waiting = &""
