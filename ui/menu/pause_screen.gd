class_name PauseScreen
extends MenuScreen
## Oyun durmaz; yalnızca bu oyuncunun ekranı kararır. Üste odanın adresi ve davet de buradadır.

signal resumed
signal settings_requested

## Ekip üste mi, soygunda mı?
var in_hideout := false
var address_row := AddressRow.new()

var _session: UiSession
var _inviting := false
var _copying := false


func _init() -> void:
	super()
	backdrop.see_through = true
	add_child(address_row)
	address_row.anchor_right = 1.0
	address_row.has_button = true
	address_row.offset_top = 120.0
	address_row.offset_bottom = 200.0
	menu.chosen.connect(_on_chosen)


func setup(session: UiSession, book: CrewBook) -> void:
	_session = session
	address_row.setup(session, book)


func _refresh() -> void:
	if _session == null:
		return
	var items: Array[StringName] = [&"MENU_RESUME", &"MENU_SETTINGS", &"MENU_LEAVE"]
	_inviting = in_hideout and _session.can_invite()
	if _inviting:
		items.insert(1, &"MENU_INVITE")
	_copying = in_hideout and address_row.can_copy()
	if _copying:
		items.insert(1, &"MENU_COPY_ADDRESS")
	menu.set_items(items)
	address_row.visible = in_hideout
	queue_redraw()


## Steam odası ya da modemin kapısı hazır olunca düğmesi kendiliğinden çıkar.
func _process(delta: float) -> void:
	super(delta)
	if visible and in_hideout and (_session.can_invite() != _inviting or address_row.can_copy() != _copying):
		_refresh()


func _on_chosen(key: StringName) -> void:
	match key:
		&"MENU_RESUME":
			resumed.emit()
		&"MENU_INVITE":
			_session.invite()
		&"MENU_COPY_ADDRESS":
			address_row.copy()
		&"MENU_SETTINGS":
			settings_requested.emit()
		&"MENU_LEAVE":
			_session.leave()


func _draw() -> void:
	_big.fill = UiPalette.CREAM
	_write(tr(&"PAUSE_TITLE"), Vector2(size.x * 0.5, size.y * 0.42), 120.0, _big, 115.0)
	if not in_hideout:
		_write(tr(&"PAUSE_NOTE"), Vector2(size.x * 0.5, size.y * 0.42 + 64.0), 32.0, _note)
