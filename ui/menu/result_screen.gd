class_name ResultScreen
extends MenuScreen
## Gün sonu: para yeniden sayılır, rakamlar hedef rafına uzanır. Yetmezse altında kalır. 10. günden sonra zafer.

const SHELF := 404.0

var loot := LootReach.new()
var row := CrewRow.new()

var _session: UiSession
var _phase := EventBus.Phase.RESULTS
var _day := 1
var _total := 0
var _quota := 0
var _verdict := Springs.new(24, 0.0)
var _delay := 0.0


func _init() -> void:
	super()
	backdrop.shelf_height = SHELF
	loot.letter = 116.0
	row.per_metre = 108.0
	row.giant = 3.6   # başlığın altında kalsın
	row.spacing = 132.0
	row.name_size = 22.0
	for part: Control in [loot, row]:
		add_child(part)
		part.anchor_left = 0.5
		part.anchor_right = 0.5
		part.anchor_top = 1.0
		part.anchor_bottom = 1.0
		part.offset_top = -SHELF - 560.0
		part.offset_bottom = -SHELF + 14.0
	row.offset_left = -830.0
	row.offset_right = -110.0
	loot.offset_left = 60.0
	loot.offset_right = 780.0
	_verdict.damping = 10.0
	menu.chosen.connect(_on_chosen)
	EventBus.loot_total_changed.connect(func(total: int, quota: int) -> void:
		_total = total
		_quota = quota
		if visible:
			_play())


func setup(session: UiSession, book: CrewBook) -> void:
	_session = session
	row.setup(book)


func show_result(phase: EventBus.Phase, day: int) -> void:
	_phase = phase
	_day = day
	_refresh()
	_play()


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
	if key == &"MENU_LEAVE":
		_session.leave()
	else:
		EventBus.phase_advance_requested.emit()


func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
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
		line = _castle_line(&"RESULT_NEXT", _day + 1)
	elif _phase == EventBus.Phase.GAME_OVER:
		line = _castle_line(&"RESULT_BACK_TO", Castles.chapter_start(_day))
	if line != "":
		_write(line, Vector2(x, size.y - SHELF + 70.0), 30.0, _note)
	if not _session.is_host():
		_write(tr(&"LOBBY_WAIT_HOST"), Vector2(x, size.y - SHELF + 114.0), 26.0, _text)


func _castle_line(key: StringName, day: int) -> String:
	return "%s: %s, %s %s" % [tr(key), UiText.title("CASTLE_" + String(Castles.for_day(day).id).to_upper()),
		tr(&"HUD_TARGET"), UiText.money(DayRules.quota(day, row.book.members.size()))]
