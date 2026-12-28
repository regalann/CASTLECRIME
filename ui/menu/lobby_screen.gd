class_name LobbyScreen
extends MenuScreen
## Ekip rafta sıraya girer; gecenin şatosu, engelleri ve hedefi görünür. Host başlatır.

signal settings_requested

const SHELF := 404.0
## Merdiven ile hedefin ekran ortasına uzaklığı; geniş ekranda da raftan taşmazlar.
const SIDE := 810.0
## Sanal ağ lobideyken açılırsa adresi bu kadar sonra çıkar (sn).
const ADDRESS_EVERY := 5.0

var row := CrewRow.new()
var stairs := DayStairs.new()

var _session: UiSession
var _book: CrewBook
var _day := 1
var _quota := 0
var _inviting := false
var _home := ""
var _away := ""
var _address_in := 0.0
var _goal := StretchStyle.big(UiPalette.GOLD)


func _init() -> void:
	super()
	backdrop.shelf_height = SHELF
	row.lobby = true
	row.per_metre = 142.0
	row.spacing = 176.0
	row.name_size = 25.0
	add_child(row)
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_top = -SHELF - 560.0
	row.offset_bottom = -SHELF + 12.0
	add_child(stairs)
	stairs.anchor_top = 1.0
	stairs.anchor_bottom = 1.0
	stairs.anchor_left = 0.5
	stairs.anchor_right = 0.5
	stairs.offset_left = -SIDE
	stairs.offset_right = 410.0 - SIDE
	stairs.offset_top = -SHELF - 200.0
	stairs.offset_bottom = -SHELF
	menu.chosen.connect(_on_chosen)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, day: int) -> void:
		_day = day
		stairs.day = day
		_refresh())
	EventBus.loot_total_changed.connect(func(_total: int, quota: int) -> void:
		_quota = quota
		queue_redraw())


func setup(session: UiSession, book: CrewBook) -> void:
	_session = session
	_book = book
	row.setup(book)
	book.changed.connect(_refresh)


func _refresh() -> void:
	if _session == null:
		return
	var items: Array[StringName] = [&"MENU_START", &"MENU_SETTINGS", &"MENU_LEAVE"]
	if not _session.is_host():
		var me := _book.local()
		items[0] = &"MENU_NOT_READY" if me != null and me.ready else &"MENU_READY"
	_inviting = _session.can_invite()
	if _inviting:
		items.insert(1, &"MENU_INVITE")
	menu.set_items(items)
	_read_addresses()
	queue_redraw()


## Steam odası hazır olunca davet kendiliğinden çıkar.
func _process(delta: float) -> void:
	super(delta)
	if not visible or _session == null:
		return
	if _session.can_invite() != _inviting:
		_refresh()
	_address_in -= delta
	if _address_in <= 0.0:
		_read_addresses()


func _read_addresses() -> void:
	_address_in = ADDRESS_EVERY
	var home := _session.address() if visible else ""
	var away := _session.away_address() if visible else ""
	if home != _home or away != _away:
		_home = home
		_away = away
		queue_redraw()


## Odada yer varken arkadaşlara okunacak adresler: { yazı: adres }. Bekleyen olsa da görünür.
func addresses() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if _book.members.size() >= Tuning.MAX_PLAYERS:
		return out
	if _home != "":
		out[tr(&"LOBBY_ADDRESS")] = _home
	if _away != "":
		out[tr(&"LOBBY_ADDRESS_AWAY") % ("Hamachi" if _away.begins_with("25.") else "Radmin VPN")] = _away
	return out


## Host'un kendisi dışında bekleyen var mı?
func _waiting_for() -> int:
	var count := 0
	for member in _book.members:
		if not member.ready and member.peer_id != _session.local_id():
			count += 1
	return count


func _on_chosen(key: StringName) -> void:
	match key:
		&"MENU_START":
			EventBus.phase_advance_requested.emit()
		&"MENU_READY":
			_session.set_ready(true)
		&"MENU_NOT_READY":
			_session.set_ready(false)
		&"MENU_INVITE":
			_session.invite()
		&"MENU_SETTINGS":
			settings_requested.emit()
		&"MENU_LEAVE":
			_session.leave()


func _draw() -> void:
	if _session == null:
		return
	var x := size.x * 0.5
	var castle := Castles.for_day(_day)
	_big.fill = UiPalette.CREAM
	_write(tr(&"DAY") % _day, Vector2(x, 62), 30.0, _note)
	_write(UiText.title("CASTLE_" + String(castle.id).to_upper()), Vector2(x, 142), 58.0, _big)

	_draw_addresses(Vector2(x, 206.0))

	# Hedef, rafın sağında durur; boyu günle birlikte uzar
	var goal := UiText.money(_quota)
	var tall := DayStairs.height_of(_day) * 0.5 + 55.0
	var wide := StretchType.width(goal, 62.0, _goal)
	var shelf_y := size.y - SHELF
	var goal_x := x + SIDE - maxf(wide, 200.0) * 0.5
	StretchType.draw_centered(self, goal, Vector2(goal_x, shelf_y), 62.0, _goal, [tall])
	_write(tr(&"HUD_TARGET"), Vector2(goal_x, shelf_y - tall * 0.62 - 16.0), 26.0, _text)

	var names: Array[String] = []
	for tag: StringName in castle.new:
		names.append(UiText.title("OBSTACLE_" + String(tag).to_upper()))
	_write(tr(&"LOBBY_BEWARE") + ": " + ", ".join(names), Vector2(x, shelf_y + 70.0), 30.0, _note)
	_write(_status(), Vector2(x, shelf_y + 114.0), 26.0, _text)


## Adresler yan yana durur; sesli okunacağı için rakamlar iridir.
func _draw_addresses(at: Vector2) -> void:
	const GAP := 90.0
	var shown := addresses()
	var wides: Array[float] = []
	for label in shown:
		wides.append(maxf(StretchType.width(StretchType.upper(label), 26.0, _text), StretchType.width(shown[label], 42.0, _note)))
		at.x -= (wides[-1] + GAP) * 0.5
	at.x += GAP * 0.5
	for i in wides.size():
		var middle := at + Vector2(wides[i] * 0.5, 0)
		_write(shown.keys()[i], middle, 26.0, _text)
		_write(shown.values()[i], middle + Vector2(0, 50), 42.0, _note)
		at.x += wides[i] + GAP


func _status() -> String:
	if not _session.is_host():
		return tr(&"LOBBY_WAIT_HOST")
	var waiting := _waiting_for()
	if waiting > 0:
		return tr(&"LOBBY_NOT_READY") % waiting
	return tr(&"LOBBY_ALONE" if _book.members.size() < 2 else &"LOBBY_ALL_READY")
