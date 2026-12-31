class_name Controls
extends RefCounted
## Tuş düzeni. Eylemler project.godot yerine burada tanımlanır; ayar ekranı InputMap üzerinden değiştirebilir.
## Fiziksel tuş konumu kullanılır: Türkçe Q, Türkçe F ve İngilizce klavyede aynı yerdedir.

const MOVE_LEFT := &"move_left"
const MOVE_RIGHT := &"move_right"
const MOVE_FORWARD := &"move_forward"
const MOVE_BACK := &"move_back"
const LOOK_LEFT := &"look_left"
const LOOK_RIGHT := &"look_right"
const LOOK_UP := &"look_up"
const LOOK_DOWN := &"look_down"
const JUMP := &"jump"
const RUN := &"run"
const CROUCH := &"crouch"
const SNEAK := &"sneak"
const GIVE_HEIGHT := &"give_height"
const INTERACT := &"interact"
const USE_ITEM := &"use_item"
const DROP_ITEM := &"drop_item"
const SLOT_1 := &"slot_1"
const SLOT_2 := &"slot_2"
const SLOT_3 := &"slot_3"
const SLOT_4 := &"slot_4"
const SLOT_5 := &"slot_5"
const SLOTS: Array[StringName] = [SLOT_1, SLOT_2, SLOT_3, SLOT_4, SLOT_5]
const SLOT_NEXT := &"slot_next"
const SLOT_PREVIOUS := &"slot_previous"
const PUSH_TO_TALK := &"push_to_talk"
const HUM := &"hum"
const EMOTE := &"emote"
const PAUSE := &"pause"

const STICK_DEADZONE := 0.2
const ALL_DEVICES := -1  # hangi klavye, fare ya da kol olduğu fark etmez

## Oyuncunun ayarları; ayar ekranı yazar, kontroller okur.
static var mouse_sensitivity := 0.12  # derece / piksel
static var invert_y := false
static var fov := Tuning.CAMERA_FOV
static var crouch_toggles := false
static var run_toggles := false
static var sneak_toggles := false
static var head_bob_scale := 1.0      # 0: baş sallanması kapalı

## Var olan eylemlere dokunmaz; birden çok kez çağrılabilir.
static func ensure_actions() -> void:
	_add(MOVE_LEFT, [_key(KEY_A), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_add(MOVE_RIGHT, [_key(KEY_D), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_add(MOVE_FORWARD, [_key(KEY_W), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_add(MOVE_BACK, [_key(KEY_S), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_add(LOOK_LEFT, [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_add(LOOK_RIGHT, [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_add(LOOK_UP, [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_add(LOOK_DOWN, [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_add(JUMP, [_key(KEY_SPACE), _pad(JOY_BUTTON_A)])
	_add(RUN, [_key(KEY_SHIFT), _pad(JOY_BUTTON_LEFT_STICK)])
	_add(CROUCH, [_key(KEY_CTRL), _pad(JOY_BUTTON_B)])
	_add(SNEAK, [_key(KEY_C), _pad(JOY_BUTTON_RIGHT_SHOULDER)])
	_add(GIVE_HEIGHT, [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_add(INTERACT, [_key(KEY_E), _pad(JOY_BUTTON_X)])
	_add(USE_ITEM, [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_add(DROP_ITEM, [_key(KEY_G), _pad(JOY_BUTTON_Y)])
	for i in SLOTS.size():
		_add(SLOTS[i], [_key((KEY_1 + i) as Key)])
	_add(SLOT_NEXT, [_mouse(MOUSE_BUTTON_WHEEL_DOWN), _pad(JOY_BUTTON_DPAD_RIGHT)])
	_add(SLOT_PREVIOUS, [_mouse(MOUSE_BUTTON_WHEEL_UP), _pad(JOY_BUTTON_DPAD_LEFT)])
	_add(PUSH_TO_TALK, [_key(KEY_V), _pad(JOY_BUTTON_LEFT_SHOULDER)])
	_add(HUM, [_key(KEY_H), _pad(JOY_BUTTON_DPAD_DOWN)])
	_add(EMOTE, [_key(KEY_T), _pad(JOY_BUTTON_DPAD_UP)])
	_add(PAUSE, [_key(KEY_ESCAPE), _pad(JOY_BUTTON_START)])

static func _add(action: StringName, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, STICK_DEADZONE)
	for e in events:
		e.device = ALL_DEVICES
		InputMap.action_add_event(action, e)

static func _key(code: Key) -> InputEvent:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

static func _mouse(button: MouseButton) -> InputEvent:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e

static func _pad(button: JoyButton) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e

static func _axis(axis: JoyAxis, value: float) -> InputEvent:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e
