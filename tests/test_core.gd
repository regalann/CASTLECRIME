extends TestCase
## core/ kuralları. Sayıları değil, tasarımın söz verdiği davranışı dener;
## tuning.gd değişince yalnızca tasarım bozulursa kalır.

const B := Tuning.HEIGHT_BASE

func test_height_effects_direction() -> void:
	near("normal boy hızı", HeightRules.speed_mult(B), 1.0)
	near("normal boy adım sesi", HeightRules.step_noise_mult(B), 1.0)
	near("normal boy perdesi", HeightRules.voice_pitch(B), 1.0)
	var h := Tuning.HEIGHT_MIN
	while h + 0.05 <= Tuning.HEIGHT_MAX:
		var t := h + 0.05
		check("%.2f m'den uzayınca yavaşlar" % h, HeightRules.speed_mult(t) < HeightRules.speed_mult(h))
		check("%.2f m'den uzayınca adım sesi artar" % h, HeightRules.step_noise_mult(t) > HeightRules.step_noise_mult(h))
		check("%.2f m'den uzayınca ses kalınlaşır" % h, HeightRules.voice_pitch(t) < HeightRules.voice_pitch(h))
		check("%.2f m'den uzayınca uzanma artar" % h, HeightRules.reach(t) > HeightRules.reach(h))
		h = t

func test_transfer() -> void:
	var r := HeightRules.transfer(B, B, 0.3)
	near("veren kısalır", r[0], B - 0.3)
	near("alan uzar", r[1], B + 0.3)
	near("veren alt sınırda durur", HeightRules.transfer(1.1, 2.0, 5.0)[0], Tuning.HEIGHT_MIN)
	near("alan üst sınırda durur", HeightRules.transfer(B, 2.6, 5.0)[1], Tuning.HEIGHT_MAX)
	r = HeightRules.transfer(1.5, 2.0, -0.5)
	check("eksi miktarla boy çalınamaz", r[0] == 1.5 and r[1] == 2.0)

## Bir gün boyunca rastgele aktarım: toplam sabit, herkes sınırların içinde.
func test_team_height_is_conserved() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var team: Array[float] = [B, B, B, B, B]
	var lowest := B
	var highest := B
	for i in int(Tuning.HEIST_TIME * 60.0):
		var a := rng.randi_range(0, 4)
		var b := (a + rng.randi_range(1, 4)) % 5
		var r := HeightRules.transfer(team[a], team[b], Tuning.TRANSFER_RATE / 60.0)
		team[a] = r[0]
		team[b] = r[1]
		lowest = minf(lowest, minf(r[0], r[1]))
		highest = maxf(highest, maxf(r[0], r[1]))
	near("takımın toplam boyu", team[0] + team[1] + team[2] + team[3] + team[4], B * 5, 0.001)
	check("kimse sınırı aşmaz", lowest >= Tuning.HEIGHT_MIN - 0.0001 and highest <= Tuning.HEIGHT_MAX + 0.0001)

func test_cat_scare_height() -> void:
	check("normal boy kediyi korkutamaz", not HeightRules.scares_cat(B))
	check("tek arkadaş yeterince boy verebilir", HeightRules.scares_cat(HeightRules.transfer(B, B, 10.0)[1]))

func test_hearing() -> void:
	equal("çömelen 1,5 m'den duyulmaz", NoiseRules.perceived(Tuning.STEP_CROUCH, 1.5), 0.0)
	check("koşan 6 m'den duyulur", NoiseRules.perceived(Tuning.STEP_RUN, 6.0) > 0.0)
	check("yakın olan daha çok duyulur", NoiseRules.perceived(1.0, 1.0) > NoiseRules.perceived(1.0, 5.0))
	equal("sessizlik duyulmaz", NoiseRules.perceived(0.0, 0.0), 0.0)

func test_noise_meter() -> void:
	equal("sıfırın altına inmez", NoiseRules.meter_after(1.0, 0.0, 60.0), 0.0)
	equal("üst sınırı aşmaz", NoiseRules.meter_after(99.0, 500.0, 0.1), Tuning.METER_MAX)
	var walk := Tuning.STEP_WALK * 2.0  # saniyede 2 adım
	var run := Tuning.STEP_RUN * 3.0    # saniyede 3 adım
	equal("tek yürüyen sahibi uyandırmaz", seconds_to_wake(walk), INF)
	check("beş koşan, beş yürüyenden çabuk uyandırır", seconds_to_wake(run * 5) < seconds_to_wake(walk * 5))
	check("bağırmak konuşmaktan çabuk uyandırır", seconds_to_wake(Tuning.VOICE_SHOUT) < seconds_to_wake(Tuning.VOICE_NORMAL))
	print("  sahip kaç saniyede uyanır (inf: günde hiç):")
	print("    1 yürüyen %.0f | 5 yürüyen %.0f | 5 koşan %.0f" % [seconds_to_wake(walk), seconds_to_wake(walk * 5), seconds_to_wake(run * 5)])
	for n in [1, 2, 3, 5]:
		print("    aralıksız konuşan %d: %.0f, 5 kişi yürürken: %.0f" % [n, seconds_to_wake(Tuning.VOICE_NORMAL * n), seconds_to_wake(Tuning.VOICE_NORMAL * n + walk * 5)])

func test_quota() -> void:
	equal("ilk gün", DayRules.quota(1), Tuning.QUOTA_FIRST_DAY)
	for day in range(1, 30):
		check("%d. günden sonra hedef artar" % day, DayRules.quota(day + 1) > DayRules.quota(day))

func test_event_bus_is_loaded() -> void:
	var bus := get_node_or_null("/root/EventBus")
	check("EventBus otomatik yükleniyor", bus != null and bus.has_signal("height_changed"))

## Saniyede bu kadar gürültüyle sahibin uyanma süresi; bir gün içinde uyanmazsa INF.
func seconds_to_wake(per_second: float) -> float:
	var m := 0.0
	for i in int(Tuning.HEIST_TIME * 10.0):
		m = NoiseRules.meter_after(m, per_second * 0.1, 0.1)
		if m >= Tuning.METER_MAX:
			return (i + 1) * 0.1
	return INF
