extends TestCase
## Uzayan alfabe ve yaylar.

func test_every_glyph_builds_at_every_height() -> void:
	for ch in StretchGlyphs.SUPPORTED:
		if ch == " ":
			continue
		for height: float in [40.0, 100.0, 300.0]:
			var glyph := StretchGlyphs.of(ch, height, StretchGlyphs.HEAVY, 5.0)
			check("'%s' %d boyunda çiziliyor" % [ch, height], glyph != null and glyph.fill.size() >= 3)


func test_stretching_grows_up_not_sideways() -> void:
	for ch in "AĞİOSW05":
		var short := StretchGlyphs.of(ch, 100.0, StretchGlyphs.HEAVY, 0.0)
		var tall := StretchGlyphs.of(ch, 300.0, StretchGlyphs.HEAVY, 0.0)
		near("'%s' eni aynı" % ch, tall.width, short.width)
		near("'%s' 200 birim uzadı" % ch, _top(short) - _top(tall), 200.0, 1.0)


func _top(glyph: StretchGlyphs) -> float:
	var top := 0.0
	for point in glyph.fill:
		top = minf(top, point.y)
	return top


func test_upper_knows_turkish_i() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("tr")
	equal("türkçe", StretchType.upper("ışık indi"), "IŞIK İNDİ")
	TranslationServer.set_locale("en")
	equal("ingilizce", StretchType.upper("hide in"), "HIDE IN")
	TranslationServer.set_locale(before)


func test_springs_settle_and_stop() -> void:
	var springs := Springs.new(2, 0.0)
	springs.goal[0] = 100.0
	var steps := 0
	while springs.step(1.0 / 60.0) and steps < 600:
		steps += 1
	check("on saniyeden önce durur", steps < 600)
	near("hedefe varır", springs.value[0], 100.0, 0.5)
	near("öbürü yerinde kalır", springs.value[1], 0.0, 0.5)


## Seçilen kelime ne kadar uzarsa diğerleri toplam o kadar kısalır; oyunun kuralı menüde de geçerlidir.
func test_menu_height_is_conserved() -> void:
	for count in range(2, 6):
		for chosen in count:
			var total := 0.0
			var heights := StandingMenu.heights_for(count, chosen)
			for height in heights:
				total += height
			near("%d kelimede toplam boy" % count, total, count * StandingMenu.NORMAL, 0.01)
			equal("seçilen en uzunu", heights[chosen], Array(heights).max())


## Uzayıp kısalma süs değil bilgi: okunurluğu bozacak kadar büyümesin.
func test_size_differences_stay_gentle() -> void:
	for count in range(2, 6):
		var heights := StandingMenu.heights_for(count, 0)
		check("menüde en uzun, en kısanın 1,7 katını geçmez", heights[0] <= heights[1] * 1.7)
		check("menüde hiçbir kelime ezilmez", heights[1] >= 85.0)
	var toast := Toast.new()
	for key: StringName in [&"TOAST_OWNER_AWAKE", &"TOAST_OWNER_SLEEPLESS", &"TOAST_OWNER_STROLL", &"TOAST_OWNER_ASLEEP", &"TOAST_QUOTA_REACHED", &"TOAST_GRABBED"]:
		toast._key = key
		for i in 24:
			check("uyarı harfi okunur", toast._goal(i) >= 90.0 and toast._goal(i) <= 140.0)
	toast.free()
