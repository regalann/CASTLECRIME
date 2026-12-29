extends BodyTestCase
## Üste alınan keçe tabanlar herkesin adımını hafifletir (HideoutCatalog.SOLES_STEP_NOISE).

const Gait := MovementRules.Gait

func buy(level: int) -> void:
	var upgrades := { &"felt_soles": level } if level else {}
	EventBus.hideout_changed.emit({ "money": 0, "upgrades": upgrades, "tools": [], "castle": 1, "open": 1 })

func test_every_level_is_quieter() -> void:
	fresh()
	var p := spawn(1.85)
	await frames(10)
	var bare: float = p.step_loudness(Gait.WALK)
	near("keçesiz adım", bare, MovementRules.step_loudness(Gait.WALK, 1.85))
	for level in HideoutCatalog.SOLES_STEP_NOISE.size():
		buy(level)
		p.move_input = Vector2(0, -1)
		noises.clear()
		await frames(90)
		check("%d. basamakta yürür" % level, noises.size() >= 2)
		for noise in noises:
			near("%d. basamağın adımı" % level, noise.loudness, bare * HideoutCatalog.SOLES_STEP_NOISE[level])
		p.move_input = Vector2.ZERO
		await frames(30)
	buy(0)
	near("yeni oyunda keçe gider", p.step_loudness(Gait.WALK), bare)

func test_landing_is_softer_too() -> void:
	fresh()
	var p := spawn(1.85, Vector3(0, 1.5, 0))
	buy(3)
	await frames(60)
	var bare := MovementRules.step_loudness(Gait.RUN, 1.85) * MovementRules.landing_mult(1.85, 1.5)
	near("yere iniş", noises[-1].loudness, bare * HideoutCatalog.SOLES_STEP_NOISE[3], 0.02)

func test_late_friend_has_them_too() -> void:
	fresh()
	var host := spawn(1.85)
	await frames(2)
	buy(2)
	var late := spawn(1.85, Vector3(3, 0, 0), 2)
	near("sonradan gelen de keçelidir", late.step_loudness(Gait.RUN), host.step_loudness(Gait.RUN))
	near("ikinci basamak", late.step_loudness(Gait.RUN), MovementRules.step_loudness(Gait.RUN, 1.85) * HideoutCatalog.SOLES_STEP_NOISE[2])
	fresh()
	near("yeni odaya keçe taşınmaz", spawn(1.85).step_loudness(Gait.WALK), MovementRules.step_loudness(Gait.WALK, 1.85))

func test_only_feet() -> void:
	fresh()
	var p := spawn(1.85)
	await frames(2)
	buy(3)
	near("kulaç aynı kalır", p.step_loudness(Gait.SWIM), MovementRules.step_loudness(Gait.SWIM, 1.85))
	var item := loot(2.0, Vector3(3, 2, 0))
	await frames(90)
	var hits := noises.filter(func(n: Dictionary) -> bool: return n.kind != EventBus.NoiseKind.STEP)
	check("düşen eşya ses çıkarır", hits.size() >= 1)
	var loud: float = hits[0].loudness
	noises.clear()
	buy(0)
	item.free()
	loot(2.0, Vector3(3, 2, 0))
	await frames(90)
	hits = noises.filter(func(n: Dictionary) -> bool: return n.kind != EventBus.NoiseKind.STEP)
	near("düşen eşyanın sesi değişmez", hits[0].loudness, loud, 0.05)
