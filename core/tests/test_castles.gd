extends TestCase
## Şato sırası, hedefler ve engel eşikleri: docs/satolar.md içindeki sözler.

const B := Tuning.HEIGHT_BASE

func test_ten_castles() -> void:
	equal("şato sayısı", Castles.count(), 10)
	var ids := {}
	for castle in Castles.LIST:
		ids[castle.id] = true
	equal("kimlikler farklı", ids.size(), 10)
	equal("10. günden sonra son şatoda kalır", Castles.for_day(11).id, Castles.for_day(10).id)

func test_every_castle_is_different() -> void:
	var seen: Array[StringName] = []
	for day in range(1, Castles.count() + 1):
		var castle := Castles.for_day(day)
		check("%s en az bir, en çok iki yeni engel tanıtır" % castle.id, castle.new.size() in [1, 2])
		for tag: StringName in castle.new:
			check("%s ilk kez görülür" % tag, not tag in seen)
		for tag: StringName in castle.back:
			check("%s daha önce tanıtılmıştır" % tag, tag in seen)
		seen.append_array(castle.new)

func test_last_day() -> void:
	check("yalnızca 10. gün sondur", Castles.is_last_day(10) and not Castles.is_last_day(9))

func test_quota_grows_and_scales() -> void:
	for day in range(1, 11):
		if day > 1:
			check("%d. gün hedefi artar" % day, DayRules.quota(day) > DayRules.quota(day - 1))
			check("%d. gün ganimeti artar" % day, Castles.loot_total(day) > Castles.loot_total(day - 1))
		equal("beş kişi tam hedef", DayRules.quota(day, 5), DayRules.quota(day))
		for players in range(2, 6):
			check("%d kişinin hedefi daha azdan yüksek" % players, DayRules.quota(day, players) > DayRules.quota(day, players - 1))
		check("%d. günde beş kişi ganimetin dörtte birini bırakabilir" % day, DayRules.quota(day) <= Castles.loot_total(day) * 0.75)
		check("%d. günde beş kişi ganimetin yarısından çoğunu götürmeli" % day, DayRules.quota(day) > Castles.loot_total(day) * 0.5)
		check("%d. günde hedef kasasız da tutar" % day, DayRules.quota(day) <= Castles.loot_total(day) * (0.75 - CastleTuning.SAFE_SHARE))
	print("  gün | hedef 5 / 2 / 1 kişi | şatodaki toplam")
	for day in range(1, 11):
		print("  %3d | %5d / %d / %d | %d" % [day, DayRules.quota(day), DayRules.quota(day, 2), DayRules.quota(day, 1), Castles.loot_total(day)])

## Zorunlu engeller iki kişiyle, tek aktarımla aşılabilir.
func test_heists_shorten_by_chapter() -> void:
	equal("soygunun dakikası", range(1, 11).map(func(day: int) -> float: return DayRules.heist_time(day) / 60.0),
			[10.0, 10.0, 10.0, 9.5, 9.5, 9.5, 9.0, 9.0, 9.0, 9.0])

func test_two_players_are_enough() -> void:
	var r := HeightRules.transfer(B, B, 0.5)
	check("50 cm: biri ince, öbürü kalın sesli", ObstacleRules.is_thin_voice(r[0]) and ObstacleRules.is_deep_voice(r[1]))
	check("50 cm: biri kaz çobanı, öbürü yüksek kola yetişir", ObstacleRules.herds_geese(r[0]) and ObstacleRules.reaches_high_part(r[1]))
	check("50 cm: uzun olan gelgitte yürür", ObstacleRules.can_wade(r[1], CastleTuning.TIDE_DEPTH))
	check("50 cm: uzun olan rüzgârda durur", ObstacleRules.wind_factor(r[1]) == 0.0)
	r = HeightRules.transfer(B, B, 0.35)
	check("35 cm yüksek kola yeter", ObstacleRules.reaches_high_part(r[1]))
	check("yüksek parçaya yetişen boy ile tutma yüksekliği uyumlu", HeightRules.reach(CastleTuning.TALL) >= CastleTuning.HIGH_REACH - 0.001)

func test_normal_height_solves_nothing_alone() -> void:
	check("yüksek kola yetişmez", not ObstacleRules.reaches_high_part(B))
	check("sesi ne ince ne kalın", not ObstacleRules.is_thin_voice(B) and not ObstacleRules.is_deep_voice(B))
	check("kazlar ondan kaçmaz", not ObstacleRules.herds_geese(B))
	check("tahta gıcırdar", ObstacleRules.creak_mult(B) > 1.0)
	check("gelgitte yüzer", not ObstacleRules.can_wade(B, CastleTuning.TIDE_DEPTH))
	check("rüzgâr onu biraz iter", ObstacleRules.wind_factor(B) > 0.0 and ObstacleRules.wind_factor(B) < 1.0)

## Göz tepeden 12 cm aşağıda, çömelince boy %60 (player/body_tuning.gd).
func test_portrait_and_fog() -> void:
	check("tablo normal boyu görür", ObstacleRules.portrait_sees(B - 0.12))
	check("tablo çömeleni görmez", not ObstacleRules.portrait_sees(B * 0.6 - 0.12))
	check("tablo kısayı görmez", not ObstacleRules.portrait_sees(1.55 - 0.12))
	check("tablo uzunu görmez", not ObstacleRules.portrait_sees(2.20 - 0.12))
	check("siste ayakta duran öksürmez, çömelen öksürür", not ObstacleRules.coughs(B) and ObstacleRules.coughs(B * 0.6))

func test_penguins_follow_only_a_clear_leader() -> void:
	equal("en uzunun peşine takılırlar", ObstacleRules.penguin_leader({ 1: 1.6, 7: 2.1 }), 7)
	equal("boylar yakınsa şaşırırlar", ObstacleRules.penguin_leader({ 1: 1.85, 7: 1.90, 9: 1.2 }), 0)
	equal("tek kişiyi izlerler", ObstacleRules.penguin_leader({ 4: 1.0 }), 4)

func test_cycles() -> void:
	check("soygun çansız başlar", not ObstacleRules.cycle_on(0.0, CastleTuning.GONG_PERIOD, CastleTuning.GONG_TIME))
	check("dönemin sonunda çan çalar", ObstacleRules.cycle_on(70.0, CastleTuning.GONG_PERIOD, CastleTuning.GONG_TIME))
	var high := 0.0
	for i in int(Tuning.HEIST_TIME):
		high += 1.0 if ObstacleRules.cycle_on(i, CastleTuning.TIDE_PERIOD, CastleTuning.TIDE_HIGH_TIME) else 0.0
	check("gelgit soygunun yarısından azını kaplar", high < Tuning.HEIST_TIME / 2.0)

## Bugünkü sayılarla engellerin sayaca etkisi: tek hata bağışlanır, üst üste hata sahibi uyandırır.
func test_noise_budget() -> void:
	for noise: float in [CastleTuning.CUCKOO_NOISE, CastleTuning.PORTRAIT_NOISE, CastleTuning.GLASS_BREAK_NOISE,
			CastleTuning.PARROT_NOISE, CastleTuning.SOLDIER_NOISE, CastleTuning.MIMIC_NOISE]:
		check("tek hata (%s) sahibi uyandırmaz" % noise, noise <= Tuning.METER_MAX / 4.0)
	var flock := CastleTuning.GOOSE_HONK * CastleTuning.GOOSE_COUNT
	check("susturulmayan kaz sürüsü sahibi uyandırır", flock > NoiseRules.meter_decay(Tuning.MAX_PLAYERS))

## Kişi sayısına göre yükseklik: her ekip her şeye yetişir, kalabalık ekip daha yükseğe çıkmak zorundadır.
func test_heights_follow_crew_size() -> void:
	near("beş kişinin devi", HeightRules.tallest_possible(Tuning.MAX_PLAYERS), Tuning.HEIGHT_MAX)
	for players in range(1, Tuning.MAX_PLAYERS + 1):
		for planned: float in [1.2, 2.00, 2.20, 2.45, 2.65]:
			var needed := HeightRules.needed_height(planned, players)
			check("%d kişi %.2f m isteyen eşyaya yetişir" % [players, needed], needed <= HeightRules.tallest_possible(players) - 0.04)
			if players >= 4:
				check("%d kişide biri eksikken de yetişilir" % players, needed <= HeightRules.tallest_possible(players - 1) - 0.04)
			if players == 2:
				near("iki kişide planda yazan boy", needed, planned)
			if players > 1 and planned > Tuning.ONE_GIVER_HEIGHT:
				check("kalabalık ekipte daha yüksek", needed > HeightRules.needed_height(planned, players - 1))
	check("üç kişide en yükseği iki arkadaşın boyunu ister", HeightRules.needed_height(2.65, 3) > HeightRules.tallest_possible(2))
	check("beş kişide en yükseği üç arkadaşın boyunu ister", HeightRules.needed_height(2.65, 5) > HeightRules.tallest_possible(3))
	near("tek arkadaşla alınan eşya kalabalıkta da öyle kalır", HeightRules.needed_height(2.00, 5), 2.00)
	near("alçak odada tavanın altında kalır", HeightRules.reach(HeightRules.needed_height(2.65, 5, 3.4)), 3.4)

func test_effects_continue_from_dwarf_to_giant() -> void:
	var last := [INF, INF, 0.0]
	for h: float in [Tuning.HEIGHT_MIN, 0.75, Tuning.HEIGHT_SMALL, B, Tuning.HEIGHT_TALL, 4.0, Tuning.HEIGHT_MAX]:
		var now := [HeightRules.speed_mult(h), HeightRules.voice_pitch(h), HeightRules.step_noise_mult(h)]
		check("%.2f m bir kısasından yavaş, kalın sesli ve gürültülü" % h, now[0] < last[0] and now[1] < last[1] and now[2] > last[2])
		last = now
	equal("üç değerli dizi 2,70'te durur", HeightRules.curve(4.0, [1.0, 2.0, 3.0]), 3.0)
	equal("üç değerli dizi 1,00'da durur", HeightRules.curve(0.6, [1.0, 2.0, 3.0]), 1.0)
