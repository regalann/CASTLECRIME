extends TestCase
## Oyun iki dillidir: Türkçe ve İngilizce (docs/tasarim.md, 5. bölüm, kural 8).
## Oyuncunun gördüğü her yazı ui/lang/tr.po ve ui/lang/en.po içinde bir anahtarla durur.
## Burası bütün masaların oyuna gönderdiği anahtarları denetler; arayüzün kendi yazıları ui/tests/test_ui_text.gd içindedir.

const K := LevelMarker.Kind
## Başka masaların arayüze gönderdiği anahtarların ön ekleri.
const PREFIXES := "ACTION|BLOCK|SWITCH|TOAST|ITEM|HIDE|OBSTACLE|CASTLE|GIVE"
## Şatodaki noktanın ekranda adı olan türleri ve adının ön eki.
const MARKER_NAMES: Dictionary[int, String] = { K.LOOT: "ITEM_", K.TOOL: "ITEM_", K.HIDE: "HIDE_", K.HAZARD: "OBSTACLE_" }
## Oyuncunun görmediği yerler: denemeler, geliştirme araçları, testler.
const NOT_PLAYED := ["/tests/", "/demo/", "/dev/", "/showcase/", "res://tools/", "res://tests/"]
## Yalnızca Türkçede bulunan harfler; İngilizce metinde çıkarsa çeviri unutulmuştur.
const TURKISH_ONLY := "çğıöşüÇĞİÖŞÜ"
## Dilin kendi adı her dilde aynı yazılır.
const SAME_IN_EVERY_LANGUAGE: Array[String] = ["SET_TURKISH", "SET_ENGLISH"]

var texts: Dictionary[String, Dictionary] = {}   # dil -> anahtar -> metin
var _missing: Dictionary[String, bool] = {}       # aynı eksik bir kez yazılsın


func before_each() -> void:
	for code: String in UiSettings.LANGUAGES:
		var file := load("res://ui/lang/%s.po" % code) as Translation
		texts[code] = {}
		for key in file.get_message_list():
			texts[code][String(key)] = String(file.get_message(key))


func test_game_has_turkish_and_english() -> void:
	equal("diller", UiSettings.LANGUAGES, ["tr", "en"])
	check("Türkçe metin var", texts.tr.size() > 200)
	equal("iki dilde aynı sayıda metin", texts.en.size(), texts.tr.size())


## Bir masa kendi klasöründe yeni bir uyarı, eylem, engel ya da eşya anahtarı kullanırsa iki dilde de karşılığı olmalı.
func test_every_key_sent_by_any_desk_is_in_both_languages() -> void:
	var prefixed := RegEx.create_from_string("\"((?:%s)_[A-Z0-9_]*[A-Z0-9])\"" % PREFIXES)
	var subject := RegEx.create_from_string("InteractOffer\\.new\\([^)\\n]*?,\\s*&\"([A-Z0-9_]+)\"")
	var seen := 0
	for path in _played_scripts():
		var source := FileAccess.get_file_as_string(path)
		for found in prefixed.search_all(source) + subject.search_all(source):
			seen += 1
			_in_both(found.get_string(1), path)
	check("anahtar bulundu", seen > 40)


## Odadan çıkış nedenleri ana menüde yazıyla gösterilir.
func test_every_reason_for_leaving_a_room_is_in_both_languages() -> void:
	var reason := RegEx.create_from_string("&\"(net_[a-z_]+)\"")
	var seen := 0
	for path in _played_scripts():
		if not path.begins_with("res://net/"):
			continue
		for found in reason.search_all(FileAccess.get_file_as_string(path)):
			# Oyuncunun kendi çıkışı açıklama istemez.
			if StringName(found.get_string(1)) != Net.REASON_LEFT:
				seen += 1
				_in_both(found.get_string(1), path)
	check("neden bulundu", seen >= 4)


## On şatoda alınan, saklanılan ve dikkat edilen her şeyin iki dilde adı vardır.
func test_everything_in_the_castles_has_a_name_in_both_languages() -> void:
	var seen := 0
	for day in CastleList.PATHS.size():
		var level := (load(CastleList.PATHS[day]) as PackedScene).instantiate() as Level
		level.day = day + 1
		add_child(level)
		for kind: int in MARKER_NAMES:
			for marker in level.markers(kind):
				seen += 1
				_in_both(MARKER_NAMES[kind] + String(marker.tag).to_upper(), "%d. şato" % (day + 1))
		level.free()
	check("şatolarda adı olan şeyler bulundu", seen > 100)
	for castle in Castles.LIST:
		_in_both("CASTLE_" + String(castle.id).to_upper(), "core/castles.gd")
		for tag: StringName in castle.new:
			_in_both("OBSTACLE_" + String(tag).to_upper(), "core/castles.gd")


## Türkçe metin İngilizce dosyaya kopyalanıp unutulmasın.
func test_english_is_really_english() -> void:
	for key: String in texts.en:
		if SAME_IN_EVERY_LANGUAGE.has(key):
			continue
		for ch in TURKISH_ONLY:
			check("İngilizcesi Türkçe kalmış: %s (\"%s\")" % [key, texts.en[key]], not texts.en[key].contains(ch))


## Dil seçilince bütün metinler o dilden gelir, kaydedilir ve geri okunur.
func test_choosing_a_language_changes_and_keeps_it() -> void:
	var path := UiSettings.path
	var language := UiSettings.language
	UiSettings.path = "user://language_test.cfg"
	for code: String in UiSettings.LANGUAGES:
		UiSettings.language = code
		UiSettings.apply_language()
		equal("seçilen dil", TranslationServer.get_locale(), code)
		for key: String in ["MENU_HOST", "TOAST_OWNER_AWAKE", "ACTION_TAKE", "ITEM_CROWN", "CASTLE_CAT_CASTLE"]:
			equal("%s (%s)" % [key, code], tr(key), texts[code][key])
		UiSettings.write()
		UiSettings.language = ""
		UiSettings.read()
		equal("dil saklandı", UiSettings.language, code)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiSettings.path))
	UiSettings.path = path
	UiSettings.language = language
	UiSettings.apply_language()


## Paketteki oku-beni notu iki dildedir ve düğmeleri oyunda yazdığı gibi anar.
func test_package_note_is_in_both_languages() -> void:
	var notes := { "tr": "res://tools/OKUBENI.txt", "en": "res://tools/README.txt" }
	var build := FileAccess.get_file_as_string("res://tools/build_windows.sh")
	for code: String in notes:
		var note := FileAccess.get_file_as_string(notes[code])
		check("%s yok" % notes[code], note != "")
		check("%s pakete giriyor" % notes[code], build.contains("tools/" + notes[code].get_file()))
		for key: String in ["MENU_HOST", "MENU_JOIN", "MENU_READY", "MENU_START", "MENU_SETTINGS", "LOBBY_ADDRESS"]:
			check("%s oyundaki \"%s\" yazısını anmıyor" % [notes[code], texts[code][key]], note.contains("\"%s\"" % texts[code][key]))
		for line in note.split("\n"):
			check("%s: satır 80 harften uzun" % notes[code], line.length() <= 80)
	equal("iki notta aynı sayıda bölüm", FileAccess.get_file_as_string(notes.en).count("\n\n"), FileAccess.get_file_as_string(notes.tr).count("\n\n"))


## Oyuncunun gördüğü yazı koda ya da sahneye gömülmez; anahtarla çağrılır.
func test_no_text_for_players_is_written_in_code() -> void:
	var in_script := RegEx.create_from_string("\\.(?:text|placeholder_text|tooltip_text|title)\\s*=\\s*\"[^\"]*\\p{L}{2}")
	var in_scene := RegEx.create_from_string("(?m)^(?:text|placeholder_text|tooltip_text|title) = \"[^\"]*\\p{L}{2}")
	var seen := 0
	for path in ProjectFiles.find(["gd", "tscn"]):
		if not _played(path):
			continue
		seen += 1
		var found := (in_scene if path.ends_with(".tscn") else in_script).search(FileAccess.get_file_as_string(path))
		check("%s içinde koda gömülü yazı: %s" % [path, found.get_string() if found else ""], found == null)
	check("dosya bulundu", seen > 100)


func _in_both(key: String, where: String) -> void:
	for code: String in texts:
		var ok: bool = texts[code].get(key, "").strip_edges() != ""
		if ok or not _missing.has(key + code):
			check("%s: %s metni yok (%s)" % [where, key, code], ok)
		if not ok:
			_missing[key + code] = true


func _played(path: String) -> bool:
	for part: String in NOT_PLAYED:
		if path.contains(part):
			return false
	return true


func _played_scripts() -> Array[String]:
	return ProjectFiles.find(["gd"]).filter(_played)
