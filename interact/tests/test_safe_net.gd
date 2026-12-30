extends InteractNetCase
## Kasa gerçek istemcilerle: anahtarı istemci çalar, kapağı istemci açar, sonradan katılan açık kasayı görür.

const SAFE := &"safe:0"

func test_client_robs_the_safe() -> void:
	var a := await _join("Ada")
	check("istemci girdi", a != 0)
	if a == 0:
		return
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await _wait(0.3)
	var body := stage.spawner.bodies[a]
	var key := hub.items.item(ItemWorld.OWNER_KEY)
	var safe := hub.thing(SAFE) as WallSafe
	var gold := safe.gold()
	equal("külçe istemcide de gizli", await link.ask(a, &"is_shown", [gold.item_id]), false)
	check("anahtarın yanında yer var", await stage.stand_by(body, key.grab_point(), 0.6, 1.3, key.marker.floor_y))
	equal("istemciye önerilen", await link.ask(a, &"offer_of", [stage.key_of(key)]), InteractOffer.STEAL)
	await link.ask(a, &"interact", [stage.key_of(key)])
	await _wait(0.3)
	equal("istemci çaldı", [key.state, key.holder], [GameItem.State.HELD, a])
	await _same("anahtarı çalınca", a)
	EventBus.height_changed.emit(a, safe.marker.needed_height() + 0.05)
	await _wait(0.5)
	check("kasanın önünde yer var", await stage.stand_by(body, safe.grip(), 0.5, 1.2, safe.marker.floor_y))
	await _wait(4.5)   # yatak odasının tavanı alçaktı, burada doğrulur
	await link.ask(a, &"interact", [SAFE])
	await _wait(0.3)
	equal("istemci açtı", [safe.state, key.state], [WallSafe.OPEN, GameItem.State.USED])
	equal("kendi makinesinde de", [await link.ask(a, &"state_of", [SAFE]), await link.ask(a, &"is_shown", [gold.item_id])], [WallSafe.OPEN, true])
	var b := await _join("Bora")
	check("üçüncü girdi", b != 0)
	if b == 0:
		return
	equal("sonradan katılanda açık", [await link.ask(b, &"state_of", [SAFE]), await link.ask(b, &"is_shown", [gold.item_id])], [WallSafe.OPEN, true])
	await _same("sonradan katılan", b)
	check("külçenin önünde yer var", await stage.stand_by(body, gold.grab_point(), 0.6, 1.3, safe.marker.floor_y))
	await link.ask(a, &"interact", [stage.key_of(gold)])
	await _wait(0.3)
	equal("külçeyi aldı", [gold.holder, gold.slot], [a, InteractTuning.HANDS])
	await _same("külçeyi alınca", b)
