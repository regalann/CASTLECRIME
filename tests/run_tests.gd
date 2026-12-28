extends SceneTree
## godot --headless --path . --script res://tests/run_tests.gd
var failed := 0
var count := 0

func check(name: String, ok: bool) -> void:
	count += 1
	if not ok:
		failed += 1
		printerr("HATA: ", name)

## Verilen kişi sayısı ve adım temposuyla sayacın dolma süresi; 600 sn'de dolmazsa INF.
func time_to_wake(per_second: float) -> float:
	var m := 0.0
	for i in 6000:
		m = NoiseRules.meter_after(m, per_second * 0.1, 0.1)
		if m >= Tuning.METER_MAX:
			return (i + 1) * 0.1
	return INF

func _init() -> void:
	var b := Tuning.HEIGHT_BASE
	check("normal boy hız 1", is_equal_approx(HeightRules.speed_mult(b), 1.0))
	check("uzun yavaş, kısa hızlı", HeightRules.speed_mult(2.5) < 1.0 and HeightRules.speed_mult(1.2) > 1.0)
	check("uzun gürültülü, kısa sessiz", HeightRules.step_noise_mult(2.5) > 1.0 and HeightRules.step_noise_mult(1.2) < 1.0)
	check("uzun kalın, kısa ince ses", HeightRules.voice_pitch(2.5) < 1.0 and HeightRules.voice_pitch(1.2) > 1.0)
	var r := HeightRules.transfer(b, b, 0.3)
	check("aktarım", is_equal_approx(r[0], b - 0.3) and is_equal_approx(r[1], b + 0.3))
	r = HeightRules.transfer(1.1, 2.0, 5.0)
	check("veren alt sınırda durur", is_equal_approx(r[0], 1.0) and is_equal_approx(r[1], 2.1))
	r = HeightRules.transfer(b, 2.6, 5.0)
	check("alan üst sınırda durur", is_equal_approx(r[1], 2.7))
	check("toplam korunur", is_equal_approx(r[0] + r[1], b + 2.6))
	check("normal boy kediyi korkutamaz", not HeightRules.scares_cat(b))
	check("tek arkadaş kediyi korkutacak kadar verebilir", HeightRules.scares_cat(HeightRules.transfer(b, b, 0.35)[1]))
	check("çömelen uzaktan duyulmaz", NoiseRules.perceived(Tuning.STEP_CROUCH, 1.5) == 0.0)
	check("koşan 6 m'den duyulur", NoiseRules.perceived(Tuning.STEP_RUN, 6.0) > 0.0)
	var one_walk := time_to_wake(Tuning.STEP_WALK * 2.0)
	var five_walk := time_to_wake(Tuning.STEP_WALK * 2.0 * 5)
	var five_run := time_to_wake(Tuning.STEP_RUN * 3.0 * 5)
	check("tek yürüyen sahibi uyandırmaz", one_walk == INF)
	check("beş koşan beş yürüyenden çabuk uyandırır", five_run < five_walk)
	check("hedef her gün artar", DayRules.quota(1) == 500 and DayRules.quota(2) > DayRules.quota(1))
	print("sahip uyanma süresi: 5 yürüyen %.0f sn, 5 koşan %.0f sn, 1 bağıran %.0f sn" % [five_walk, five_run, time_to_wake(Tuning.VOICE_SHOUT)])
	print("hedefler: ", [1, 2, 3, 4, 5].map(DayRules.quota))
	print("%d kontrol, %d hata" % [count, failed])
	quit(1 if failed else 0)
