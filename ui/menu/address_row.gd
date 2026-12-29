class_name AddressRow
extends Control
## Odada yer varken arkadaşlara verilecek adresler, yan yana. Sesli okunacağı için rakamlar iridir.
## İnternet adresinin rakamları yazılmaz, yalnızca kopyalanır: ekranını yayınlayanın evi görünmesin.
## Düğümün üst kenarının ortasından aşağı çizilir.

## Sanal ağ odadayken açılırsa adresi bu kadar sonra çıkar (sn).
const EVERY := 5.0
const _GAP := 90.0
const _DIGITS := 42.0
const _WORDS := 32.0

## Bu ekranda "Adresi kopyala" düğmesi var mı? Yoksa düğmenin olduğu ekranın tuşu yazar.
var has_button := false

var _session: UiSession
var _book: CrewBook
var _home := ""
var _away := ""
var _internet := ""
var _door := UiSession.DoorState.CLOSED
var _problem := &""
var _copied := ""
var _read_in := 0.0
var _label := StretchStyle.small()
var _digits := StretchStyle.small(UiPalette.GOLD)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()


func setup(session: UiSession, book: CrewBook) -> void:
	_session = session
	_book = book
	book.changed.connect(read)
	session.door_changed.connect(read)
	visibility_changed.connect(read)


func _process(delta: float) -> void:
	if _session == null or not is_visible_in_tree():
		return
	_read_in -= delta
	if _read_in <= 0.0:
		read()


func read() -> void:
	_read_in = EVERY
	var home := _session.address() if is_visible_in_tree() else ""
	var away := _session.away_address() if is_visible_in_tree() else ""
	_home = home
	_away = away
	_door = _session.door() if is_visible_in_tree() else UiSession.DoorState.CLOSED
	_internet = _session.door_address() if _door == UiSession.DoorState.OPEN else ""
	_problem = _session.door_problem() if _door == UiSession.DoorState.FAILED else &""
	queue_redraw()


func can_copy() -> bool:
	return _session != null and _session.door_address() != "" and _book.members.size() < Tuning.MAX_PLAYERS


func copy() -> void:
	_copied = _session.door_address()
	DisplayServer.clipboard_set(_copied)
	read()


## { yazı: adres }. Bekleyen olsa da görünür.
func addresses() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if _book.members.size() >= Tuning.MAX_PLAYERS:
		return out
	if _home != "":
		out[tr(&"LOBBY_ADDRESS")] = _home
	if _internet != "":
		out[_internet_label()] = _internet
	if _away != "":
		var network := "Hamachi" if _away.begins_with("25.") else "Radmin VPN"
		# İnternet adresi "uzaktakiler için" dedi bile.
		out[network if _internet != "" else tr(&"LOBBY_ADDRESS_AWAY") % network] = _away
	return out


func _internet_label() -> String:
	return tr(&"LOBBY_ADDRESS_AWAY") % tr(&"LOBBY_INTERNET")


## Ekrana yazılanlar: internet adresinin yerinde rakam değil ne yapılacağı durur.
func shown() -> Dictionary[String, String]:
	var out := addresses()
	if _internet != "" and out.has(_internet_label()):
		if _copied == _internet:
			out[_internet_label()] = tr(&"LOBBY_COPIED")
		else:
			out[_internet_label()] = tr(&"LOBBY_READY") if has_button else tr(&"LOBBY_COPY_KEY") % KeyBinds.label(Controls.PAUSE)
	elif _door == UiSession.DoorState.OPENING and _book.members.size() < Tuning.MAX_PLAYERS:
		out[_internet_label()] = tr(&"LOBBY_SEARCHING")
	return out


## Kapı açılmadıysa nedeni ve ne yapılacağı. Sanal ağ açıksa gerekmez.
func trouble() -> String:
	if _problem == &"" or _away != "" or _book.members.size() >= Tuning.MAX_PLAYERS:
		return ""
	return tr(_problem) + " " + tr(&"LOBBY_TRY_FRIEND")


func _letter(label: String) -> float:
	return _WORDS if label == _internet_label() else _DIGITS


func _column(label: String, text: String) -> float:
	return maxf(StretchType.width(StretchType.upper(label), 26.0, _label), StretchType.width(StretchType.upper(text), _letter(label), _digits))


func _wide(lines: Dictionary[String, String]) -> float:
	var out := -_GAP
	for label in lines:
		out += _column(label, lines[label]) + _GAP
	return out


## Adreslerin altındaki tek cümle.
func note() -> String:
	if _session.is_steam_room() and _book.members.size() < Tuning.MAX_PLAYERS:
		return tr(&"LOBBY_STEAM_ROOM")
	return trouble()


func _draw() -> void:
	if _session == null:
		return
	var lines := shown()
	var fit := minf(1.0, (size.x - 40.0) / maxf(_wide(lines), 1.0))
	var x := (size.x - _wide(lines) * fit) * 0.5
	for label in lines:
		var wide := _column(label, lines[label]) * fit
		var middle := x + wide * 0.5
		StretchType.draw_centered(self, StretchType.upper(label), Vector2(middle, 26.0), 26.0 * fit, _label)
		StretchType.draw_centered(self, StretchType.upper(lines[label]), Vector2(middle, 76.0), _letter(label) * fit, _digits)
		x += wide + _GAP * fit
	StretchType.draw_centered(self, StretchType.upper(note()), Vector2(size.x * 0.5, 26.0 if lines.is_empty() else 118.0), 26.0, _label)
