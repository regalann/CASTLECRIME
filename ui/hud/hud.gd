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

var _paused := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for part: Control in [give, interact, hiding, crew, pockets, loot, candle, wheel, owner_face]:
		add_child(part)
	give.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	interact.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hiding.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wheel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pockets.size = Vector2(Pockets.LEFT + Pockets.RIGHT, 200)
	_place(crew, Vector2(0, 1), Rect2(20, -330, 480, 330))
	_place(candle, Vector2(1, 1), Rect2(-260, -330, 240, 330))
	_place(loot, Vector2(1, 1), Rect2(-560, -330, 270, 330))
	loot.shows_way_out = true
	resized.connect(_make_room)
	_make_room()
	_place(owner_face, Vector2(0.5, 0), Rect2(-420, 0, 840, 220))
	EventBus.emote_wheel_changed.connect(func(_open: bool, _pick: int) -> void: _show_parts())


func setup(book: CrewBook) -> void:
	crew.setup(book)
	give.setup(book)
	interact.setup(book)
	hiding.setup(book)
	wheel.setup(book)
	pockets.setup(book)
	book.changed.connect(_make_room)
	_make_room()
	EventBus.player_grabbed.connect(func(id: int, _obstacle: int) -> void:
		if id == book.local_id:
			own_toast.emit(&"TOAST_GRABBED"))


## Duraklatmada yalnızca şato sahibi görünür: oyun sürüyor, uyanıp uyanmadığı bilinsin.
func set_paused(on: bool) -> void:
	_paused = on
	_show_parts()


## Emote çarkı ortadaki ipuçlarının yerine açılır.
func _show_parts() -> void:
	for part: Control in [crew, loot, candle, pockets, wheel]:
		part.visible = not _paused
	for part: Control in [give, interact, hiding]:
		part.visible = not _paused and not wheel.is_open()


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
