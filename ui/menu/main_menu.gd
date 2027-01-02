class_name MainMenu
extends MenuScreen
## Açılış: raftaki başlık, ipte sallanan ad levhası, altta seçenekler. Menünün gecesi (visuals/) hazır olunca duvar
## silinir, hazır değilse ya da hiç yoksa duvar kalır.

signal settings_requested
signal quit_requested

const SHELF := 350.0       # rafın ekranın tepesinden uzaklığı; altındaki geniş yer arkadaki sahnenindir
const MESSAGE := 32.0
const MESSAGE_WIDE := 660.0
const WALL_FADE := 0.7     # sn
## Kelimeler değişince ilk anda basılan sayılmaz: çift tıkın ikincisi yeni gelen kelimeye düşer, orada "Baştan başla" olabilir.
const DEAF := 400   # ms

## Kayıt varsa ana ekran "Devam et" mi "Yeni oyun" mu diye sorar, kiminle oynanacağını sonra.
enum Step { HOME, START_OVER, COMPANY }

var title := TitleSign.new()
var name_edit := StretchEdit.new()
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

var save: SaveStore:
	set(value):
		save = value
		_read_save()
		_refresh()

var _session: UiSession
var _message := &""
var _step := Step.HOME
var _saved: RunState        # kayıt yoksa null
var _starts_over := false   # oyun açılınca eski kayıt silinecek
var _words_changed := -DEAF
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
	add_child(name_edit)
	name_edit.anchor_left = 0.5
	name_edit.anchor_right = 0.5
	name_edit.offset_left = -210.0
	name_edit.offset_right = 210.0
	name_edit.offset_top = SHELF + 92.0
	name_edit.offset_bottom = SHELF + 154.0
	name_edit.text_submitted.connect(func(_text: String) -> void: menu.grab_focus())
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
	name_edit.hint = &"NAME_DEFAULT"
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
	name_edit.focus_neighbor_top = name_edit.get_path_to(language)
	language.focus_neighbor_bottom = language.get_path_to(name_edit)
	rooms.focus_neighbor_top = rooms.get_path_to(name_edit)
	rooms.focus_neighbor_bottom = rooms.get_path_to(menu)
	session.rooms_changed.connect(_refresh)
	session.started.connect(_on_started)


func open() -> void:
	if not visible:
		_read_save()
	super()


func _read_save() -> void:
	_step = Step.HOME
	_starts_over = false
	var data := save.read() if save else {}
	# Özel eşya isteyen kapılar da sayılır (world.tscn'de entry_items açık), yoksa yazan şato oyundakinden farklı olabilir
	_saved = null if data.is_empty() else RunState.from_save(data, true)


## Bağlantı koptuysa nedeni burada görünür.
func show_message(key: StringName) -> void:
	_message = key
	_refresh()


func _refresh() -> void:
	_on_steam = _session != null and _session.has_steam()
	_steam_closed = _session != null and _session.is_steam_closed()
	if _message == &"MENU_STEAM_CLOSED" and not _steam_closed:
		_message = &""
	_hang_rooms()
	menu.focus_neighbor_top = menu.get_path_to(rooms if rooms.visible else name_edit)
	name_edit.focus_neighbor_bottom = name_edit.get_path_to(rooms if rooms.visible else menu)
	if _message == &"MENU_CONNECTING":
		menu.set_items([&"MENU_CANCEL"])
	else:
		menu.set_items(_items())
	queue_redraw()


func _items() -> Array[StringName]:
	if _step == Step.START_OVER:
		return [&"MENU_CANCEL", &"MENU_START_OVER"]
	if _step == Step.HOME and _saved:
		return [&"MENU_CONTINUE", &"MENU_NEW_GAME", &"MENU_SETTINGS", &"MENU_QUIT"]
	var items: Array[StringName] = [&"MENU_HOST"]
	if _on_steam or _steam_closed:
		items.push_front(&"MENU_HOST_STEAM")
	if _step == Step.COMPANY:
		items.append(&"MENU_BACK")
	else:
		items.append_array([&"MENU_SETTINGS", &"MENU_QUIT"])
	return items


func _go(step: Step) -> void:
	_step = step
	if step == Step.HOME:
		_starts_over = false
	_words_changed = Time.get_ticks_msec()
	_refresh()
	menu.select_first()


## Steam'siz pakette sorulacak bir şey yoktur, oyun hemen açılır.
func _ask_company() -> void:
	if _on_steam or _steam_closed:
		_go(Step.COMPANY)
	else:
		_host_alone()


func _host_alone() -> void:
	if _session.host(_player_name()) != OK:
		_message = &"MENU_HOST_FAILED"


## Eski kayıt ancak yeni oyun gerçekten açılınca silinir; vazgeçen ya da odası kurulamayan ilerlemesini kaybetmez.
func _on_started() -> void:
	if _starts_over and _session.is_host():
		var error := save.erase()
		if error != OK:
			push_warning("Eski kayıt silinemedi: %s" % error_string(error))
	_starts_over = false


## Arkadaşların odaları ad levhasının altına asılır; bir neden yazıyorsa onun altına iner.
func _hang_rooms() -> void:
	if _session != null:
		rooms.set_rooms(_session.rooms())
	var had_focus := rooms.has_focus()
	rooms.visible = rooms.count() > 0 and not asleep and _message != &"MENU_CONNECTING" and _step == Step.HOME
	if had_focus and not rooms.visible:
		menu.grab_focus()
	var lines := message_lines()
	rooms.most = 3 if lines[0] == "" else 2
	rooms.offset_top = SHELF + (194.0 if lines[0] == "" else 214.0 + lines.size() * MESSAGE * 1.4)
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
	if Time.get_ticks_msec() - _words_changed < DEAF:
		return
	_message = &""
	match key:
		&"MENU_CONTINUE":
			_starts_over = false
			_ask_company()
		&"MENU_NEW_GAME":
			_go(Step.START_OVER)
		&"MENU_START_OVER":
			_starts_over = true
			_ask_company()
		&"MENU_BACK":
			_go(Step.HOME)
		&"MENU_HOST":
			_host_alone()
		&"MENU_HOST_STEAM":
			if _session.is_steam_closed():
				_message = &"MENU_STEAM_CLOSED"
			elif _session.host_steam() != OK:
				_message = &"MENU_HOST_FAILED"
		&"MENU_CANCEL":
			if _step == Step.START_OVER:
				_go(Step.HOME)
			else:
				_session.leave()
		&"MENU_SETTINGS":
			settings_requested.emit()
		&"MENU_QUIT":
			quit_requested.emit()
	_refresh()


func _on_room_chosen(room: int) -> void:
	_message = &"MENU_CONNECTING"
	_words_changed = Time.get_ticks_msec()
	if _session.join_room(room) != OK:
		_message = &"net_connect_failed"
	_refresh()


## Esc ve koldaki geri düğmesi.
func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and _step != Step.HOME and MenuKeys.pressed(event, &"ui_cancel"):
		_message = &""
		_go(Step.HOME)
		get_viewport().set_input_as_handled()


func _player_name() -> String:
	var typed := name_edit.text.strip_edges()
	UiSettings.player_name = typed
	UiSettings.write()
	return typed if typed != "" else tr(&"NAME_DEFAULT")


## Paketleme betiğinin yazdığı sürüm; kaynaktan çalışınca boştur ve görünmez.
static func version_text() -> String:
	var version := String(ProjectSettings.get_setting("application/config/version", ""))
	return "" if version == "" else String(TranslationServer.translate(&"MENU_VERSION")) % version


func _draw() -> void:
	# Sağ altta, zeminin üstünde: "sürümleriniz farklı" denince kimin paketi eski, buradan anlaşılır
	var version := StretchType.upper(version_text())
	StretchType.draw(self, version, Vector2(size.x - 40.0 - StretchType.width(version, 24.0, _text), size.y - 24.0), 24.0, _text)
	# Levhanın sol kenarından başlar; ekip solda, şato sağda kalır
	var at := Vector2(name_edit.position.x, SHELF + 208.0)
	for line in message_lines():
		StretchType.draw(self, line, at, MESSAGE, _note if _message != &"" or _step == Step.START_OVER else _text)
		at.y += MESSAGE * 1.4


## Levhanın altında yazan: önce bir şeyin neden olmadığı, yoksa seçilen adımın sözü.
func _words() -> String:
	if _message != &"":
		return tr(_message)
	if asleep:
		return ""
	if _step == Step.START_OVER:
		return tr(&"MENU_ERASES") % _saved_place()
	# Kayıt varken arkadaşlar sonraki adımda sorulur; Steam orada istenir
	if _steam_closed and (_step == Step.COMPANY or _saved == null):
		return tr(&"MENU_STEAM_CLOSED")
	if _starts_over:
		return tr(&"MENU_FROM_START")
	return tr(&"MENU_SAVED") % _saved_place() if _saved else ""


## Sıradaki şato ile kasadaki para.
func _saved_place() -> Array:
	return [UiText.title("CASTLE_" + String(Castles.for_day(_saved.day).id).to_upper()), UiText.money(_saved.hideout.money)]


## Uzun yazı ortasından iki satıra bölünür; çeviride satır başı varsa oradan.
func message_lines() -> PackedStringArray:
	var why := StretchType.upper(_words())
	if why.contains("\n"):
		return why.split("\n")
	if StretchType.width(why, MESSAGE, _note) <= MESSAGE_WIDE:
		return [why]
	var cut := -1
	for i in why.length():
		if why[i] == " " and (cut < 0 or absi(i * 2 - why.length()) < absi(cut * 2 - why.length())):
			cut = i
	return [why.left(cut), why.substr(cut + 1)]
