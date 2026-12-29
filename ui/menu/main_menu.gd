class_name MainMenu
extends MenuScreen
## Açılış: raftaki başlık, ipte sallanan ad levhası, altta seçenekler. Menünün gecesi (visuals/) hazır olunca duvar
## silinir, hazır değilse ya da hiç yoksa duvar kalır.

signal settings_requested
signal quit_requested

const SHELF := 350.0       # rafın ekranın tepesinden uzaklığı; altındaki geniş yer arkadaki sahnenindir
const CHAIN := 128.0       # alt alta iki levhanın arası
const MESSAGE := 32.0
const MESSAGE_WIDE := 660.0
const WALL_FADE := 0.7     # sn
## Enter'a üst üste basan, başlayan bağlantıyı hemen iptal etmesin.
const DEAF := 600   # ms

var title := TitleSign.new()
var name_edit := StretchEdit.new()
var address_edit := StretchEdit.new()
var rooms := FriendRooms.new()
## Sol üst köşede; dil ayarlara girmeden değişsin.
var language := LanguagePick.new()
## Açılış resminin aynısı: kelimeler yok, mum ortada. Arkadaki gece ilk kez çizilirken oyun donabilir; oyuncu o sırada
## hazır görünen ama kıpırdamayan bir menüye değil buna bakar.
var asleep := false:
	set(value):
		if asleep == value:
			return
		asleep = value
		for part: Control in [menu, name_edit, language]:
			part.visible = not value
		_candle.visible = value
		backdrop.per_metre = 0.0 if value else 68.0   # rakamlar dile göre yazılır
		title.set_process(not value)
		if value:
			backdrop.jump_light(_candle_foot() - Vector2(0.0, 90.0))
		_refresh()
		if visible and not value:
			menu.grab_focus()
## Arkada menünün gecesi var.
var over_scene := false:
	set(value):
		if over_scene == value:
			return
		over_scene = value
		if _fade:
			_fade.kill()
		if value and visible:
			_fade = create_tween()
			_fade.tween_property(backdrop, ^"wall", 0.0, WALL_FADE)
		else:
			backdrop.wall = 0.0 if value else 1.0

var _session: UiSession
var _joining := false
var _message := &""
var _connect_began := 0
var _on_steam := false
var _steam_closed := false
var _fade: Tween
var _candle := Control.new()


func _init() -> void:
	super()
	resized.connect(func() -> void: backdrop.shelf_height = size.y - SHELF)
	title.anchor_right = 1.0
	title.offset_top = SHELF - 270.0
	title.offset_bottom = SHELF
	add_child(title)
	for edit: StretchEdit in [name_edit, address_edit]:
		add_child(edit)
		edit.anchor_left = 0.5
		edit.anchor_right = 0.5
		edit.offset_left = -210.0
		edit.offset_right = 210.0
		edit.offset_top = SHELF + 92.0
		edit.offset_bottom = SHELF + 154.0
		edit.text_submitted.connect(func(_text: String) -> void: menu.grab_focus())
	address_edit.text_submitted.connect(func(address: String) -> void:
		if address.strip_edges() != "":
			_on_chosen(&"MENU_CONNECT"))
	_candle.hide()
	_candle.draw.connect(_draw_candle)
	add_child(_candle)
	add_child(language)
	language.offset_left = 60.0
	language.offset_top = 12.0
	language.offset_right = 60.0 + language.custom_minimum_size.x
	language.offset_bottom = 12.0 + language.custom_minimum_size.y
	name_edit.title = &"LABEL_NAME"
	name_edit.max_length = NetConfig.MAX_NAME_LENGTH
	address_edit.title = &"LABEL_ADDRESS"
	name_edit.hint = &"NAME_DEFAULT"
	address_edit.max_length = 64
	# Ad levhasının altına asılır; iki yandaki ekip ve şato açık kalır
	address_edit.offset_top += CHAIN
	address_edit.offset_bottom += CHAIN
	add_child(rooms)
	rooms.anchor_left = 0.5
	rooms.anchor_right = 0.5
	rooms.offset_left = -210.0
	rooms.offset_right = 210.0
	rooms.chosen.connect(_on_room_chosen)
	menu.chosen.connect(_on_chosen)


func setup(session: UiSession) -> void:
	_session = session
	name_edit.text = UiSettings.player_name
	address_edit.text = UiSettings.last_address
	name_edit.focus_neighbor_top = name_edit.get_path_to(language)
	address_edit.focus_neighbor_top = address_edit.get_path_to(name_edit)
	language.focus_neighbor_bottom = language.get_path_to(name_edit)
	address_edit.focus_neighbor_bottom = address_edit.get_path_to(menu)
	rooms.focus_neighbor_top = rooms.get_path_to(name_edit)
	rooms.focus_neighbor_bottom = rooms.get_path_to(menu)
	session.rooms_changed.connect(_refresh)


## Bağlantı koptuysa nedeni burada görünür.
func show_message(key: StringName) -> void:
	_message = key
	_joining = false
	_refresh()


func _refresh() -> void:
	_on_steam = _session != null and _session.has_steam()
	_steam_closed = _session != null and _session.is_steam_closed()
	address_edit.visible = _joining and not asleep
	_hang_rooms()
	var middle: Control = address_edit if _joining else rooms if rooms.visible else null
	menu.focus_neighbor_top = menu.get_path_to(middle if middle else name_edit)
	name_edit.focus_neighbor_bottom = name_edit.get_path_to(middle if middle else menu)
	if _message == &"MENU_CONNECTING":
		menu.set_items([&"MENU_CANCEL"])
	elif _joining:
		menu.set_items([&"MENU_CONNECT", &"MENU_BACK"])
	else:
		var items: Array[StringName] = [&"MENU_HOST", &"MENU_JOIN", &"MENU_SETTINGS", &"MENU_QUIT"]
		if _on_steam:
			items.push_front(&"MENU_HOST_STEAM")
		menu.set_items(items)
	queue_redraw()


## Arkadaşların odaları ad levhasının altına asılır; bir neden yazıyorsa onun altına iner.
func _hang_rooms() -> void:
	if _session != null:
		rooms.set_rooms(_session.rooms())
	var had_focus := rooms.has_focus()
	rooms.visible = rooms.count() > 0 and not _joining and not asleep and _message != &"MENU_CONNECTING"
	if had_focus and not rooms.visible:
		menu.grab_focus()
	rooms.most = 3 if _message == &"" else 2
	rooms.offset_top = SHELF + (194.0 if _message == &"" else 214.0 + message_lines().size() * MESSAGE * 1.4)
	rooms.offset_bottom = rooms.offset_top + rooms.custom_minimum_size.y


## Steam menü açıkken de açılıp kapanabilir.
func _process(delta: float) -> void:
	if asleep:
		return
	super(delta)
	if visible and _session != null and (_session.has_steam() != _on_steam or _session.is_steam_closed() != _steam_closed):
		_refresh()


func _candle_foot() -> Vector2:
	return Vector2(size.x * 0.5, size.y - FLOOR + 6.0)


func _draw_candle() -> void:
	var ink := Ink.new(4.0)
	Candle.draw(ink, _candle_foot(), 52.0, 26.0, 0.0)
	ink.flush(_candle)


func _on_chosen(key: StringName) -> void:
	if key == &"MENU_CANCEL" and Time.get_ticks_msec() - _connect_began < DEAF:
		return
	_message = &""
	match key:
		&"MENU_HOST":
			if _session.host(_player_name()) != OK:
				_message = &"MENU_HOST_FAILED"
		&"MENU_HOST_STEAM":
			if _session.host_steam() != OK:
				_message = &"MENU_HOST_FAILED"
		&"MENU_JOIN":
			_joining = true
			address_edit.grab_focus.call_deferred()
		&"MENU_CONNECT":
			var address := address_edit.text.strip_edges()
			UiSettings.last_address = address
			if address == "" or _session.join(address, _player_name()) != OK:
				_message = &"MENU_BAD_ADDRESS"
			else:
				_message = &"MENU_CONNECTING"
				_connect_began = Time.get_ticks_msec()
		&"MENU_CANCEL":
			_session.leave()
		&"MENU_BACK":
			_joining = false
		&"MENU_SETTINGS":
			settings_requested.emit()
		&"MENU_QUIT":
			quit_requested.emit()
	_refresh()


func _on_room_chosen(room: int) -> void:
	_message = &"MENU_CONNECTING"
	_connect_began = Time.get_ticks_msec()
	if _session.join_room(room) != OK:
		_message = &"net_connect_failed"
	_refresh()


func _player_name() -> String:
	var typed := name_edit.text.strip_edges()
	UiSettings.player_name = typed
	UiSettings.write()
	return typed if typed != "" else tr(&"NAME_DEFAULT")


func _unhandled_input(event: InputEvent) -> void:
	if visible and _joining and event.is_action_pressed(&"ui_cancel"):
		_on_chosen(&"MENU_BACK")
		menu.grab_focus()
		get_viewport().set_input_as_handled()


## Paketleme betiğinin yazdığı sürüm; kaynaktan çalışınca boştur ve görünmez.
static func version_text() -> String:
	var version := String(ProjectSettings.get_setting("application/config/version", ""))
	return "" if version == "" else String(TranslationServer.translate(&"MENU_VERSION")) % version


func _draw() -> void:
	# Sağ altta, zeminin üstünde: "sürümleriniz farklı" denince kimin paketi eski, buradan anlaşılır
	var version := StretchType.upper(version_text())
	StretchType.draw(self, version, Vector2(size.x - 40.0 - StretchType.width(version, 24.0, _text), size.y - 24.0), 24.0, _text)
	# Levhanın sol kenarından başlar; ekip solda, şato sağda kalır
	var at := Vector2(name_edit.position.x, SHELF + 208.0 + (CHAIN if _joining else 0.0))
	for line in message_lines():
		StretchType.draw(self, line, at, MESSAGE, _note if _message != &"" else _text)
		at.y += MESSAGE * 1.4


## Uzun neden iki satıra bölünür. Neden yoksa ve Steam kapalıysa onu açması söylenir.
func message_lines() -> PackedStringArray:
	var key := _message
	if key == &"" and _steam_closed and not _joining and not asleep:
		key = &"MENU_STEAM_CLOSED"
	var why := StretchType.upper(tr(key)) if key != &"" else ""
	if StretchType.width(why, MESSAGE, _note) <= MESSAGE_WIDE:
		return [why]
	var cut := -1
	for i in why.length():
		if why[i] == " " and (cut < 0 or absi(i * 2 - why.length()) < absi(cut * 2 - why.length())):
			cut = i
	return [why.left(cut), why.substr(cut + 1)]
