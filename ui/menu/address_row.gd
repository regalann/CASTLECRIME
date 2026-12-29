class_name AddressRow
extends Control
## Odada yer varken arkadaşlara okunacak adresler, yan yana. Sesli okunacağı için rakamlar iridir.
## Düğümün üst kenarının ortasından aşağı çizilir.

## Sanal ağ odadayken açılırsa adresi bu kadar sonra çıkar (sn).
const EVERY := 5.0
const _GAP := 90.0

var _session: UiSession
var _book: CrewBook
var _home := ""
var _away := ""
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
	queue_redraw()


## { yazı: adres }. Bekleyen olsa da görünür.
func addresses() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if _book.members.size() >= Tuning.MAX_PLAYERS:
		return out
	if _home != "":
		out[tr(&"LOBBY_ADDRESS")] = _home
	if _away != "":
		out[tr(&"LOBBY_ADDRESS_AWAY") % ("Hamachi" if _away.begins_with("25.") else "Radmin VPN")] = _away
	return out


func _draw() -> void:
	if _session == null:
		return
	var shown := addresses()
	var wides: Array[float] = []
	var x := size.x * 0.5 + _GAP * 0.5
	for label in shown:
		wides.append(maxf(StretchType.width(StretchType.upper(label), 26.0, _label), StretchType.width(shown[label], 42.0, _digits)))
		x -= (wides[-1] + _GAP) * 0.5
	for i in wides.size():
		var middle := x + wides[i] * 0.5
		StretchType.draw_centered(self, StretchType.upper(shown.keys()[i]), Vector2(middle, 26.0), 26.0, _label)
		StretchType.draw_centered(self, shown.values()[i], Vector2(middle, 76.0), 42.0, _digits)
		x += wides[i] + _GAP
