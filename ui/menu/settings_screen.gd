class_name SettingsScreen
extends Control
## Ayarlar. Her satırda seçenekler yan yana dikilir ve seçili olan uzundur; düzeyler yanan mumlarla gösterilir.

signal closed
signal keys_requested

const PITCH := 80.0
const TOP := 216.0
const BOTTOM := 144.0          # son satır "Tamam" yazısının üstünde biter
const LABEL_WIDE := 330.0
const CANDLES := 10
const CANDLE_STEP := 38.0
const _BACK := &"MENU_DONE"

class Row:
	var key: StringName
	var options: Array[StringName] = []   # boşsa düzey (0-1)
	var read: Callable                    # seçenek sırası ya da düzey
	var write: Callable
	var column := 0
	var line := 0
	var heights: Array[Springs] = []
	var label := Springs.new(1, 100.0)

var voice: VoiceChat
## Odada mı? Mikrofon menüde açık kalmasın.
var in_room := false
var title_key := &"MENU_SETTINGS"
## Menünün gecesi arkada: duvar yerine koyu bir perde iner.
var over_scene := false:
	set(value):
		over_scene = value
		_backdrop.see_through = value

var _rows: Array[Row] = []
var _selected := 0
var _dragging := false
var _calibrating := false
var _light := Vector2(960, 1000)
var _time := 0.0
var _backdrop := Backdrop.new()
var _label := StretchStyle.small()
var _option := StretchStyle.big()
var _title := StretchStyle.big()


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = FOCUS_ALL
	material = StretchType.material()
	visible = false
	_backdrop.floor_height = 40.0
	_backdrop.per_metre = 0.0
	_backdrop.show_behind_parent = true
	_option.edge_width = 4.0
	_option.gap = 9.0
	add_child(_backdrop)


func open() -> void:
	_rows.clear()
	_build()
	_selected = 0
	_aim(true)
	visible = true
	grab_focus.call_deferred()


func close() -> void:
	UiSettings.write()
	visible = false
	closed.emit()


func _build() -> void:
	_choice(0, &"SET_LANGUAGE", [&"SET_TURKISH", &"SET_ENGLISH"],
		func() -> int: return UiSettings.LANGUAGES.find(UiSettings.current_language()),
		func(i: int) -> void:
			UiSettings.language = UiSettings.LANGUAGES[i]
			UiSettings.apply_language())
	for bus in UiSettings.BUSES:
		if AudioServer.get_bus_index(bus) >= 0:
			_level(0, StringName("SET_BUS_" + String(bus).to_upper()),
				func() -> float: return UiSettings.volume(bus),
				func(v: float) -> void: UiSettings.set_volume(bus, v))
	if voice != null:
		_choice(1, &"SET_MIC", [&"SET_MIC_OPEN", &"SET_MIC_PUSH", &"SET_OFF"],
			func() -> int: return UiSettings.mic,
			func(i: int) -> void:
				UiSettings.mic = i
				UiSettings.apply_voice(voice, in_room))
		_choice(1, &"SET_MIC_LEVEL", [&"SET_CALIBRATE"], func() -> int: return 0, func(_i: int) -> void: _calibrate())
	_choice(0, &"SET_SCREEN", [&"SET_WINDOW", &"SET_FULLSCREEN"],
		func() -> int: return int(UiSettings.fullscreen),
		func(i: int) -> void:
			UiSettings.fullscreen = i == 1
			UiSettings.apply_window())
	_choice(0, &"SET_QUALITY", [&"SET_AUTO", &"SET_LOW", &"SET_MEDIUM", &"SET_HIGH"],
		func() -> int: return UiSettings.quality,
		func(i: int) -> void:
			UiSettings.quality = i
			UiSettings.apply_quality(get_tree()))
	_choice(0, &"SET_HUD_SIZE", [&"SET_SMALL", &"SET_NORMAL", &"SET_LARGE"],
		func() -> int: return UiSettings.HUD_SCALES.find(UiSettings.hud_scale),
		func(i: int) -> void: UiSettings.hud_scale = UiSettings.HUD_SCALES[i])
	_choice(0, &"SET_MOTION", [&"SET_BOUNCY", &"SET_QUIET"],
		func() -> int: return int(UiSettings.reduce_motion),
		func(i: int) -> void: UiSettings.reduce_motion = i == 1)
	_level(1, &"SET_MOUSE",
		func() -> float: return inverse_lerp(UiSettings.MOUSE_MIN, UiSettings.MOUSE_MAX, UiSettings.mouse_sensitivity),
		func(v: float) -> void:
			UiSettings.mouse_sensitivity = lerpf(UiSettings.MOUSE_MIN, UiSettings.MOUSE_MAX, v)
			UiSettings.apply_controls())
	_level(1, &"SET_FOV",
		func() -> float: return inverse_lerp(UiSettings.FOV_MIN, UiSettings.FOV_MAX, UiSettings.fov),
		func(v: float) -> void:
			UiSettings.fov = lerpf(UiSettings.FOV_MIN, UiSettings.FOV_MAX, v)
			UiSettings.apply_controls())
	_switch(1, &"SET_INVERT", &"invert_y", [&"SET_OFF", &"SET_ON"])
	_switch(1, &"SET_CROUCH", &"crouch_toggles", [&"SET_HOLD", &"SET_TOGGLE"])
	_switch(1, &"SET_RUN", &"run_toggles", [&"SET_HOLD", &"SET_TOGGLE"])
	_switch(1, &"SET_SNEAK", &"sneak_toggles", [&"SET_HOLD", &"SET_TOGGLE"])
	_switch(1, &"SET_HEAD_BOB", &"head_bob", [&"SET_OFF", &"SET_ON"])
	_choice(1, &"SET_KEYS", [&"SET_CHANGE"], func() -> int: return 0, func(_i: int) -> void: keys_requested.emit())


func _choice(column: int, key: StringName, options: Array[StringName], read: Callable, write: Callable) -> void:
	var row := Row.new()
	row.key = key
	row.options = options
	row.read = read
	row.write = write
	row.column = column
	row.line = _rows.filter(func(r: Row) -> bool: return r.column == column).size()
	for option in options:
		row.heights.append(Springs.new(1, 100.0))
	_rows.append(row)


func _level(column: int, key: StringName, read: Callable, write: Callable) -> void:
	_choice(column, key, [], read, write)


func _switch(column: int, key: StringName, setting: StringName, options: Array[StringName]) -> void:
	var script: Script = UiSettings
	_choice(column, key, options,
		func() -> int: return int(script.get(setting)),
		func(i: int) -> void:
			script.set(setting, i == 1)
			UiSettings.apply_controls())


func _calibrate() -> void:
	if _calibrating or voice == null:
		return
	_calibrating = true
	# Menüdeyken mikrofon kapalıdır; yalnızca ölçüm süresince açılır.
	if not voice.mic_enabled:
		voice.mic_enabled = true
	if await voice.calibrate_mic():
		UiSettings.mic_gain = voice.sender.gain_db
	_calibrating = false
	UiSettings.apply_voice(voice, in_room)


func rows() -> Array[Row]:
	return _rows


## _rows.size() "Tamam" kelimesidir.
func _select(index: int) -> void:
	_selected = clampi(index, 0, _rows.size())
	_aim()


## step: +1 ya da -1; düzeyde bir mum, seçenekte bir kelime.
func change(step: int) -> void:
	if _selected >= _rows.size():
		return
	var row := _rows[_selected]
	if row.options.is_empty():
		row.write.call(clampf(roundf(float(row.read.call()) * CANDLES + step) / CANDLES, 0.0, 1.0))
	else:
		row.write.call(clampi(int(row.read.call()) + step, 0, row.options.size() - 1))
	_aim()


func _aim(now := false) -> void:
	for i in _rows.size():
		var row := _rows[i]
		row.label.goal[0] = 110.0 if i == _selected else 100.0
		var on: int = int(row.read.call()) if not row.options.is_empty() else 0
		for j in row.heights.size():
			row.heights[j].goal[0] = 116.0 if j == on else 94.0
			if now:
				row.heights[j].value[0] = row.heights[j].goal[0]


## Satırlar uzun sütuna sığmıyorsa sıklaşır.
func _pitch() -> float:
	var last := 1
	for row in _rows:
		last = maxi(last, row.line)
	return minf(PITCH, (size.y - TOP - BOTTOM) / last)


func _origin(row: Row) -> Vector2:
	var wide := minf(size.x - 160.0, 1720.0)
	var left := (size.x - wide) * 0.5
	return Vector2(left + row.column * (wide * 0.5 + 24.0), TOP + row.line * _pitch())


func _option_rects(row: Row) -> Array[Rect2]:
	var at := _origin(row) + Vector2(LABEL_WIDE, 0)
	var out: Array[Rect2] = []
	for option in row.options:
		var wide := StretchType.width(_option_text(option), 30.0, _option)
		out.append(Rect2(at.x, at.y - 48.0, wide, 60.0))
		at.x += wide + 34.0
	return out


func _option_text(key: StringName) -> String:
	if key == &"SET_CALIBRATE" and _calibrating:
		key = &"SET_CALIBRATING"
	return StretchType.upper(tr(key))


func _back_rect() -> Rect2:
	var wide := StretchType.width(StretchType.upper(tr(_BACK)), 64.0, _title)
	return Rect2(size.x * 0.5 - wide * 0.5 - 40.0, size.y - 170.0, wide + 80.0, 150.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse(event)
	elif MenuKeys.pressed(event, &"ui_down", true):
		_select(_selected + 1)
	elif MenuKeys.pressed(event, &"ui_up", true):
		_select(_selected - 1)
	elif MenuKeys.pressed(event, &"ui_left", true):
		change(-1)
	elif MenuKeys.pressed(event, &"ui_right", true):
		change(1)
	elif MenuKeys.pressed(event, &"ui_accept"):
		if _selected == _rows.size():
			close()
		elif not _rows[_selected].options.is_empty():
			var row := _rows[_selected]
			row.write.call((int(row.read.call()) + 1) % row.options.size())
			_aim()
	elif MenuKeys.pressed(event, &"ui_cancel") or event.is_action_pressed(Controls.PAUSE):
		close()
	else:
		return
	accept_event()


func _mouse(event: InputEventMouse) -> void:
	var press := event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if press and not event.is_pressed():
		_dragging = false
		return
	if _dragging and event is InputEventMouseMotion:
		_drag(event.position.x)
		return
	if _back_rect().has_point(event.position):
		_select(_rows.size())
		if press:
			close()
		return
	for i in _rows.size():
		var row := _rows[i]
		var at := _origin(row)
		if not Rect2(at.x - 10, at.y - 62, minf(size.x - 160.0, 1720.0) * 0.5, _pitch()).has_point(event.position):
			continue
		if _selected != i:
			_select(i)
		if not press:
			return
		if row.options.is_empty():
			if event.position.x > at.x + LABEL_WIDE - 24.0:
				_dragging = true
				_drag(event.position.x)
			return
		var rects := _option_rects(row)
		for j in rects.size():
			if rects[j].grow(14.0).has_point(event.position):
				row.write.call(j)
				_aim()
		return


func _drag(x: float) -> void:
	var row := _rows[_selected]
	var first := _origin(row).x + LABEL_WIDE
	row.write.call(clampf(roundf((x - first) / CANDLE_STEP + 0.5) / CANDLES, 0.0, 1.0))


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for row in _rows:
		row.label.step(delta)
		for springs in row.heights:
			springs.step(delta)
	if _selected < _rows.size():
		_light = _origin(_rows[_selected]) + Vector2(300, -20)
	else:
		_light = _back_rect().get_center()
	_backdrop.light = _light
	queue_redraw()


func _draw() -> void:
	_title.striped = false
	_title.fill = UiPalette.CREAM
	StretchType.draw_centered(self, StretchType.upper(tr(title_key)), Vector2(size.x * 0.5, 118), 64.0, _title)
	var ink := Ink.new(3.0)
	for i in _rows.size():
		var row := _rows[i]
		var at := _origin(row)
		_label.fill = UiPalette.GOLD.lightened(0.3) if i == _selected else UiPalette.CREAM
		StretchType.draw(self, StretchType.upper(tr(row.key)), at, 26.0, _label, row.label.value)
		if row.options.is_empty():
			_draw_candles(ink, at + Vector2(LABEL_WIDE + CANDLE_STEP * 0.5, 0), float(row.read.call()))
			continue
		var rects := _option_rects(row)
		var on := int(row.read.call())
		for j in rects.size():
			_option.fill = UiPalette.CREAM if j == on else UiPalette.CREAM_DIM.lightened(0.12)
			StretchType.draw(self, _option_text(row.options[j]), Vector2(rects[j].position.x, at.y), 30.0, _option, row.heights[j].value)
	var back := _back_rect()
	var chosen := _selected == _rows.size()
	_title.striped = chosen
	_title.fill = UiPalette.CREW[2] if chosen else UiPalette.CREAM
	StretchType.draw_centered(self, StretchType.upper(tr(_BACK)), Vector2(back.get_center().x, size.y - 36.0), 64.0, _title,
		[125.0 if chosen else 100.0])


## Düzey: yanan mum sayısı. Mumlar sağa doğru uzar.
func _draw_candles(ink: Ink, at: Vector2, level: float) -> void:
	var lit := roundi(level * CANDLES)
	for i in CANDLES:
		var on := i < lit
		var foot := at + Vector2(i * CANDLE_STEP, 2)
		if on:
			Candle.draw(ink, foot, 12.0 + 3.4 * i, 15.0, _time + i * 0.7, true, false)
		else:
			ink.box(Rect2(foot.x - 7.5, foot.y - 9.0, 15.0, 9.0), UiPalette.CREAM_DIM.darkened(0.45))
	ink.flush(self)
