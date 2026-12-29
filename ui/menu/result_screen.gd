class_name ResultScreen
extends MenuScreen
## Gün sonu: para yeniden sayılır, rakamlar hedef rafına uzanır. Yetmezse altında kalır. 10. günden sonra zafer.
## Arkada günün son sahnesi sürüyorsa duvar saydamdır; ekip zaten sahnededir, geri kalan her şey alta iner.

const SHELF := 404.0
const LOOT_WIDE := 720.0
const VEIL := 0.35         # sahnenin üstündeki karanlık
const VEIL_IN := 0.5       # sn
## Filmi geçmek ya da zıplamak için basılan tuş, açılan menüden "Ayrıl"ı seçmesin.
const DEAF := 0.8          # sn

var loot := LootReach.new()
var row := CrewRow.new()

var _session: UiSession
var _phase := EventBus.Phase.RESULTS
var _day := 1
var _total := 0
var _quota := 0
var _verdict := Springs.new(24, 0.0)
var _delay := 0.0
var _open_for := 0.0
var _hideout: HideoutBook
var _loss := StretchStyle.small(UiPalette.ALARM)


func _init() -> void:
	super()
	row.per_metre = 108.0
	row.giant = 3.6   # başlığın altında kalsın
	row.spacing = 132.0
	row.name_size = 22.0
	for part: Control in [loot, row]:
		add_child(part)
	_stand(row, 0.5, -110.0, SHELF)
	_lay_out(false)
	_verdict.damping = 10.0
	menu.chosen.connect(_on_chosen)
	EventBus.loot_total_changed.connect(func(total: int, quota: int) -> void:
		_total = total
		_quota = quota
		if visible:
			_play())


func setup(session: UiSession, book: CrewBook, hideout: HideoutBook) -> void:
	_session = session
	_hideout = hideout
	hideout.changed.connect(queue_redraw)
	row.setup(book)


func show_result(phase: EventBus.Phase, day: int, over_film := false) -> void:
	_phase = phase
	_day = day
	_open_for = 0.0
	_lay_out(over_film)
	if over_film:
		backdrop.veil = 0.0
		create_tween().tween_property(backdrop, ^"veil", VEIL, VEIL_IN)
	_refresh()
	_play()


func _lay_out(over_film: bool) -> void:
	backdrop.see_through = over_film
	backdrop.shelf_height = 0.0 if over_film else SHELF
	backdrop.per_metre = 0.0 if over_film else 68.0
	row.visible = not over_film
	loot.letter = 88.0 if over_film else 116.0
	menu.offset_right = -LOOT_WIDE + 100.0 if over_film else 0.0
	if over_film:
		_stand(loot, 1.0, -90.0, FLOOR)
	else:
		_stand(loot, 0.5, 780.0, SHELF)


## Parçayı tabandan `height` yukarıya diker; sağ kenarı `anchor` çizgisinden `right` uzaktadır.
static func _stand(part: Control, anchor: float, right: float, height: float) -> void:
	part.anchor_left = anchor
	part.anchor_right = anchor
	part.anchor_top = 1.0
	part.anchor_bottom = 1.0
	part.offset_left = right - LOOT_WIDE
	part.offset_right = right
	part.offset_top = -height - 560.0
	part.offset_bottom = -height + 14.0


func won() -> bool:
	return _phase != EventBus.Phase.GAME_OVER


func _play() -> void:
	loot.replay(_total, _quota)
	_verdict.reset(24, 0.0)
	_delay = 1.0


func _refresh() -> void:
	if _session == null:
		return
	if not _session.is_host():
		menu.set_items([&"MENU_LEAVE"])
	else:
		var next := &"MENU_NEXT_DAY"
		if _phase == EventBus.Phase.GAME_OVER:
			next = &"MENU_RETRY"
		elif _phase == EventBus.Phase.VICTORY:
			next = &"MENU_NEW_RUN"
		menu.set_items([next, &"MENU_LEAVE"])
	queue_redraw()


func _on_chosen(key: StringName) -> void:
	if _open_for < DEAF:
		return
	if key == &"MENU_LEAVE":
		_session.leave()
	else:
		EventBus.phase_advance_requested.emit()


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	_open_for += delta
	_delay -= delta
	if _delay <= 0.0:
		for i in _verdict.goal.size():
			# Kazanınca harfler uzar, kaybedince çöker
			_verdict.goal[i] = 124.0 if won() else 88.0
	if _verdict.step(delta):
		queue_redraw()


func _draw() -> void:
	if _session == null:
		return
	var x := size.x * 0.5
	var key := &"RESULT_WON"
	if _phase == EventBus.Phase.GAME_OVER:
		key = &"RESULT_LOST"
	elif _phase == EventBus.Phase.VICTORY:
		key = &"RESULT_VICTORY"
	_big.fill = UiPalette.GOLD if won() else UiPalette.ALARM
	_big.striped = true
	StretchType.draw_centered(self, StretchType.upper(tr(key)), Vector2(x, 160), 76.0, _big, _verdict.value)
	var line := ""
	if _phase == EventBus.Phase.RESULTS:
		line = _castle_line(&"RESULT_NEXT", _hideout.next if _hideout.known else _day + 1)
	elif _phase == EventBus.Phase.GAME_OVER:
		line = _castle_line(&"RESULT_BACK_TO", _day)
	var host := _session.is_host()
	var y := size.y - SHELF + 70.0
	if backdrop.see_through:
		y = size.y - (32.0 if host or line == "" else 54.0)   # zeminin üstüne
	if line != "":
		_write(line, Vector2(x, y), 30.0, _note)
		y += 38.0 if backdrop.see_through else 44.0
	if not host:
		_write(tr(&"LOBBY_WAIT_HOST"), Vector2(x, y), 26.0, _text)
	_draw_safe()


## Gecenin kasaya etkisi, paranın altında: hedefi aşan ganimet girer, kaybedilen gecede kefalet çıkar.
func safe_text() -> String:
	if _hideout.gained == 0:
		return ""
	var amount := UiText.money(absi(_hideout.gained))
	return "%s: +%s" % [tr(&"RESULT_SAFE"), amount] if _hideout.gained > 0 else "%s: -%s" % [tr(&"RESULT_BAIL"), amount]


func _draw_safe() -> void:
	if safe_text() == "":
		return
	var film := backdrop.see_through
	var at := Vector2(loot.position.x + loot.middle_x(), size.y - (FLOOR - 50.0 if film else SHELF - 70.0))
	_write(safe_text(), at, 30.0, _note if _hideout.gained > 0 else _loss)
	_write("%s: %s" % [tr(&"HIDEOUT_SAFE"), UiText.money(_hideout.money)], at + Vector2(0, 36.0 if film else 44.0), 26.0, _text)


func _castle_line(key: StringName, day: int) -> String:
	return "%s: %s, %s %s" % [tr(key), UiText.title("CASTLE_" + String(Castles.for_day(day).id).to_upper()),
		tr(&"HUD_TARGET"), UiText.money(DayRules.quota(day, row.book.members.size()))]
