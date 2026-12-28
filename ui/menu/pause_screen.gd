class_name PauseScreen
extends MenuScreen
## Oyun durmaz; yalnızca bu oyuncunun ekranı kararır.

signal resumed
signal settings_requested

var _session: UiSession
var _quota_met := false


func _init() -> void:
	super()
	backdrop.see_through = true
	menu.chosen.connect(_on_chosen)
	EventBus.loot_total_changed.connect(func(total: int, quota: int) -> void:
		_quota_met = quota > 0 and total >= quota
		_refresh())


func setup(session: UiSession) -> void:
	_session = session


func _refresh() -> void:
	if _session == null:
		return
	var items: Array[StringName] = [&"MENU_RESUME", &"MENU_SETTINGS", &"MENU_LEAVE"]
	if _quota_met and _session.is_host():
		items.insert(1, &"MENU_FINISH_DAY")
	menu.set_items(items)
	queue_redraw()


func _on_chosen(key: StringName) -> void:
	match key:
		&"MENU_RESUME":
			resumed.emit()
		&"MENU_FINISH_DAY":
			EventBus.phase_advance_requested.emit()
		&"MENU_SETTINGS":
			settings_requested.emit()
		&"MENU_LEAVE":
			_session.leave()


func _draw() -> void:
	_big.fill = UiPalette.CREAM
	_write(tr(&"PAUSE_TITLE"), Vector2(size.x * 0.5, size.y * 0.42), 120.0, _big, 115.0)
	_write(tr(&"PAUSE_NOTE"), Vector2(size.x * 0.5, size.y * 0.42 + 64.0), 32.0, _note)
