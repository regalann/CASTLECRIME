class_name Hud
extends Control
## Soygun sırasındaki ekran. Her şey boyla ölçülür ve ekranın tabanında dikilir; şato sahibi üst kattadır.

## Yalnızca bu oyuncunun göreceği uyarı. EventBus.toast_requested host'tan herkese gider.
signal own_toast(key: StringName)

var crew := CrewRow.new()
var owner_face := OwnerFace.new()
var candle := CandleClock.new()
var loot := LootReach.new()
var give := GiveView.new()
var interact := InteractView.new()
var hiding := HideView.new()
var pockets := Pockets.new()
var wheel := EmoteWheel.new()
var hideout := HideoutView.new()
## Steam odasını kuran üste tek başınayken önünde durur; ilk arkadaş gelince Esc menüsünde kalır.
var friends_note := FriendsNote.new()
var cards := CardScreen.new()

## Üste gezerken soygunun göstergeleri yerine kasa ve gecenin şatosu görünür.
var in_hideout := false:
	set(value):
		in_hideout = value
		_show_parts()

var _paused := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for part: Control in [give, interact, hiding, crew, pockets, loot, candle, hideout, friends_note, cards, wheel, owner_face]:
		add_child(part)
	give.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	interact.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hiding.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wheel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hideout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cards.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	friends_note.anchor_right = 1.0
	pockets.size = Vector2(Pockets.LEFT + Pockets.RIGHT, 200)
	_place(crew, Vector2(0, 1), Rect2(20, -330, 480, 330))
	_place(candle, Vector2(1, 1), Rect2(-260, -330, 240, 330))
	_place(loot, Vector2(1, 1), Rect2(-560, -330, 270, 330))
	loot.shows_way_out = true
	resized.connect(_make_room)
	_make_room()
	_place(owner_face, Vector2(0.5, 0), Rect2(-420, 0, 840, 220))
	EventBus.emote_wheel_changed.connect(func(_open: bool, _pick: int) -> void: _show_parts())
	cards.seated_changed.connect(_show_parts)


func setup(session: UiSession, book: CrewBook, base: HideoutBook) -> void:
	crew.setup(book)
	give.setup(book)
	interact.setup(book, base)
	hideout.setup(base)
	friends_note.setup(session, book)
	cards.setup(book)
	hiding.setup(book)
	wheel.setup(book)
	pockets.setup(book)
	book.changed.connect(_make_room)
	book.changed.connect(_show_parts)
	_make_room()
	EventBus.player_grabbed.connect(func(id: int, _obstacle: int) -> void:
		if id == book.local_id:
			own_toast.emit(&"TOAST_GRABBED"))


## Duraklatmada yalnızca şato sahibi görünür: oyun sürüyor, uyanıp uyanmadığı bilinsin.
func set_paused(on: bool) -> void:
	_paused = on
	_show_parts()


## Kâğıt masasında mı? Fare serbesttir, masanın dışındaki göstergeler çekilir.
func at_table() -> bool:
	return in_hideout and cards.is_seated()


## Emote çarkı ortadaki ipuçlarının yerine açılır.
func _show_parts() -> void:
	wheel.visible = not _paused
	crew.visible = not _paused and not at_table()
	cards.visible = not _paused and at_table()
	cards.wheel_open = wheel.is_open()
	for part: Control in [loot, candle, pockets]:
		part.visible = not _paused and not in_hideout
	hideout.visible = not _paused and in_hideout and not at_table()
	friends_note.offset_top = 212.0 if hideout.shows_way_out else 156.0
	friends_note.visible = hideout.visible and crew.book and crew.book.members.size() == 1
	owner_face.visible = not in_hideout
	for part: Control in [give, interact, hiding]:
		part.visible = not _paused and not wheel.is_open() and not at_table()


## Cepler ortada durur. Gösterge boyu büyükken ekip ile para arasına sığsınlar diye sola kayar ve küçülürler.
func _make_room() -> void:
	const LOOT_WIDE := 565.0  # beş haneli hedefin rafı
	var friends := crew.book.members.size() if crew.book else Tuning.MAX_PLAYERS
	var crew_end := crew.position.x + crew.spacing * friends + 10.0
	var grow := minf((size.x - crew_end - LOOT_WIDE) / pockets.size.x, 1.0)
	var middle := minf(size.x * 0.5, size.x - LOOT_WIDE - Pockets.RIGHT * grow)
	pockets.scale = Vector2.ONE * grow
	pockets.position = Vector2(middle - Pockets.LEFT * grow, size.y - pockets.size.y * grow)


static func _place(part: Control, corner: Vector2, rect: Rect2) -> void:
	part.anchor_left = corner.x
	part.anchor_right = corner.x
	part.anchor_top = corner.y
	part.anchor_bottom = corner.y
	part.offset_left = rect.position.x
	part.offset_top = rect.position.y
	part.offset_right = rect.end.x
	part.offset_bottom = rect.end.y
