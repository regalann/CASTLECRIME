extends TestCase
## Metinler: iki dil eksiksiz mi, oyunun kullandığı her anahtarın karşılığı ve her harfin çizimi var mı?

var texts: Dictionary[String, Dictionary] = {}   # dil -> anahtar -> metin


func before_each() -> void:
	for code: String in UiSettings.LANGUAGES:
		var file := load("res://ui/lang/%s.po" % code) as Translation
		texts[code] = {}
		for key in file.get_message_list():
			texts[code][String(key)] = String(file.get_message(key))


func test_both_languages_have_the_same_keys() -> void:
	for key: String in texts.tr:
		check("İngilizcesi var: " + key, texts.en.has(key))
		check("Türkçesi boş değil: " + key, texts.tr[key].strip_edges() != "")
	for key: String in texts.en:
		check("Türkçesi var: " + key, texts.tr.has(key))
		check("İngilizcesi boş değil: " + key, texts.en[key].strip_edges() != "")


func test_placeholders_match() -> void:
	for key: String in texts.tr:
		for mark: String in ["%d", "%s"]:
			equal("%s içinde %s sayısı" % [key, mark], texts.en.get(key, "").count(mark), texts.tr[key].count(mark))


func test_every_letter_can_be_drawn() -> void:
	var before := TranslationServer.get_locale()
	for code: String in texts:
		TranslationServer.set_locale(code)
		for key: String in texts[code]:
			for ch in StretchType.upper(texts[code][key]).replace("\n", " "):
				if not StretchGlyphs.has(ch):
					check("%s/%s: '%s' harfi alfabede yok" % [code, key, ch], false)
	check("Ğ var", StretchGlyphs.has("Ğ"))
	TranslationServer.set_locale(before)


## Arayüz kodundaki ve başka masaların yaydığı bütün anahtarlar.
func test_keys_used_in_code_exist() -> void:
	var literal := RegEx.create_from_string("&\"([A-Z]+(?:_[A-Z0-9]+)+)\"")
	var toast := RegEx.create_from_string("\"(TOAST_[A-Z_]+)\"")
	var seen := 0
	for path in _scripts("res://"):
		var source := FileAccess.get_file_as_string(path)
		var in_ui := path.begins_with("res://ui/") and not path.contains("/tests/")
		for found in (literal if in_ui else toast).search_all(source):
			var key := found.get_string(1)
			if key.ends_with("_") or path.contains("/tests/"):
				continue
			seen += 1
			check("%s: %s çevrilmemiş" % [path, key], texts.tr.has(key))
	check("anahtar bulundu", seen > 40)


func test_castles_obstacles_and_loot_have_names() -> void:
	for castle in Castles.LIST:
		_named("CASTLE_" + String(castle.id).to_upper())
		for tag: StringName in castle.new:
			_named("OBSTACLE_" + String(tag).to_upper())
	for file in ResourceLoader.list_directory("res://assets/loot/"):
		if file.ends_with(".glb"):
			_named("ITEM_" + file.get_basename().to_upper())


func test_numbers_follow_the_language() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("tr")
	equal("türkçe metre", UiText.metres(1.85), "1,85")
	equal("türkçe para", UiText.money(7450), "7.450")
	equal("üç basamak", UiText.money(450), "450")
	equal("milyon", UiText.money(1234567), "1.234.567")
	TranslationServer.set_locale("en")
	equal("ingilizce metre", UiText.metres(1.85), "1.85")
	equal("ingilizce para", UiText.money(7450), "7,450")
	equal("çevrilmemiş eşya ham anahtar göstermez", UiText.title(&"ITEM_SOMETHING_NEW"), "SOMETHING NEW")
	TranslationServer.set_locale(before)


func _named(key: String) -> void:
	check("adı yok: " + key, texts.tr.has(key))


func _scripts(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		if not inner.begins_with(".") and inner != "addons" and inner != "build":
			out.append_array(_scripts(folder.path_join(inner)))
	return out
