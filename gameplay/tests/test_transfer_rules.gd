extends TestCase
## Aktarım geometrisi, bakış hantallığı ve tuş düzeni.

const TICK := 1.0 / 60.0

func test_body_distance() -> void:
	var zero := Vector3.ZERO
	near("boy farkı mesafe sayılmaz", TransferRules.body_distance(zero, 1.0, Vector3(1.5, 0, 0), 2.7), 1.5)
	check("balkondaki arkadaş uzaktır", TransferRules.body_distance(zero, 1.85, Vector3(0, 4, 0), 1.85) > Tuning.TRANSFER_RANGE)

func test_rate() -> void:
	near("normal boyda saniyede 25 cm", TransferRules.rate(Tuning.HEIGHT_BASE), 0.25)
	near("cüce de aynı hızda verir", TransferRules.rate(Tuning.HEIGHT_MIN), 0.25)
	near("dev boyu oranında hızlı verir", TransferRules.rate(Tuning.HEIGHT_BASE * 3.0), 0.75)
	# Sahip devi çoğu odada 7-11 sn'de görür; dev o sürede normal boya inebilmeli.
	var height := 5.8
	var seconds := 0.0
	while height > Tuning.HEIGHT_BASE and seconds < 60.0:
		height -= TransferRules.rate(height) * TICK
		seconds += TICK
	check("5,80 m'lik dev 9 sn'den önce normal boya iner (%.1f sn)" % seconds, seconds < 9.0)

func test_aim() -> void:
	var eye := Vector3(0, 2.5, 0)
	check("uzun biri aşağı bakıp kısa arkadaşını hedefler",
			TransferRules.aim_miss(eye, Vector3(0, -0.8, -1), Vector3(0, 0, -1.5), 1.0) < Tuning.TRANSFER_AIM_RADIUS)
	check("arkadaki hedeflenmez", TransferRules.aim_miss(eye, Vector3.FORWARD, Vector3(0, 0, 1.5), 2.7) == INF)
	check("yandaki hedeflenmez", TransferRules.aim_miss(eye, Vector3.FORWARD, Vector3(1.5, 0, -0.5), 2.7) > Tuning.TRANSFER_AIM_RADIUS)

func test_turning() -> void:
	near("normal boy anında döner", LookRules.turn_step(0.1, Tuning.HEIGHT_BASE, TICK), 0.1)
	near("kısa boy anında döner", LookRules.turn_step(0.1, Tuning.HEIGHT_MIN, TICK), 0.1)
	check("uzun boy ağır döner", LookRules.turn_step(0.1, Tuning.HEIGHT_MAX, TICK) < 0.02)
	check("uzun boyun dönüş hızı sınırlı",
			LookRules.turn_step(PI, Tuning.HEIGHT_MAX, TICK) <= deg_to_rad(Tuning.TURN_RATE_MAX[-1]) * TICK + 0.0001)

func test_controls_added_once() -> void:
	Controls.ensure_actions()
	var before := InputMap.action_get_events(Controls.JUMP).size()
	Controls.ensure_actions()
	equal("tuşlar iki kez eklenmez", InputMap.action_get_events(Controls.JUMP).size(), before)

## Baş öne düşer, dünya döner, ayılırken durulur; sıçramadan başlar ve biter.
func test_dizziness() -> void:
	near("yerinden başlar", LookRules.dizziness(0.0, 1.7).length(), 0.0)
	check("önce başı öne düşer", LookRules.dizziness(0.06, 1.64).x < -deg_to_rad(Tuning.DIZZY_NOD) * 0.5)
	var most := 0.0
	var before := LookRules.dizziness(0.0, 1.7)
	for i in 102:
		var now := LookRules.dizziness((i + 1) / 60.0, 1.7 - (i + 1) / 60.0)
		most = maxf(most, absf(now.z))
		check("%d. karede sıçramaz" % i, now.distance_to(before) < deg_to_rad(6.0))
		before = now
	check("ufuk yatar: %.1f derece" % rad_to_deg(most), most > deg_to_rad(Tuning.DIZZY_ROLL) * 0.6 and most <= deg_to_rad(Tuning.DIZZY_ROLL))
	near("durulur", before.length(), 0.0, 0.002)
