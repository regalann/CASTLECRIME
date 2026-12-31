class_name FriendsNote
extends Control
## Steam odasını kurana, arkadaşlarının nereden gireceğini söyleyen tek cümle. Steam'in davet penceresi her bilgisayarda
## açılamaz. Oda dolunca ve tek başına oynarken susar. Düğümün üst kenarının ortasından aşağı çizilir.

const LETTER := 26.0

var _session: UiSession
var _book: CrewBook
var _style := StretchStyle.small()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()


func setup(session: UiSession, book: CrewBook) -> void:
	_session = session
	_book = book
	book.changed.connect(queue_redraw)
	visibility_changed.connect(queue_redraw)


func text() -> String:
	if _session.is_steam_room() and _book.members.size() < Tuning.MAX_PLAYERS:
		return tr(&"LOBBY_STEAM_ROOM")
	return ""


func _draw() -> void:
	if _session != null:
		StretchType.draw_centered(self, StretchType.upper(text()), Vector2(size.x * 0.5, LETTER), LETTER, _style)
