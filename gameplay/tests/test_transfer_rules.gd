extends TestCase
## Aktarım geometrisi, bakış hantallığı ve tuş düzeni.

const TICK := 1.0 / 60.0

func test_body_distance() -> void:
	var zero := Vector3.ZERO
	near("boy farkı mesafe sayılmaz", TransferRules.body_distance(zero, 1.0, Vector3(1.5, 0, 0), 2.7), 1.5)
	check("balkondaki arkadaş uzaktır", TransferRules.body_distance(zero, 1.85, Vector3(0, 4, 0), 1.85) > Tuning.TRANSFER_RANGE)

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
