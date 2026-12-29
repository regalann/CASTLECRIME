extends CampaignCase
## On gece, en az kişiyle. En çok kişiyle olanı test_campaign_five.gd; ikisi yan yana çalışsın diye ayrıdır.

func test_two_players_win_all_ten_days() -> void:
	await _win_all_days(2)

## Herkes boyunu bir arkadaşa verdi, dev olan oyundan çıktı: kalanlar normal boya döner, raflar iner,
## en yüksek eşya hâlâ alınabilir.
func test_giant_leaves_during_the_heist() -> void:
	if not await _open_room(3):
		return
	var director: GameDirector = main.world.get_node("Director")
	if not await _start_heist(director, 1):
		return
	_enter_castle()
	var giant: int = friends[0]
	var other: int = friends[1]
	var highest: GameItem = _loot().back()
	var before := stage.marker_of(highest).needed_height()
	_go_to_van()
	await frames(5)
	var at := main.world.players.local_body().global_position
	Net.movement.teleport(giant, at + Vector3(0, 0, 1))
	Net.movement.teleport(other, at + Vector3(0.75, 0, 0.75))
	await frames(15)
	EventBus.height_give_requested.emit(1, giant)
	await link.ask(other, &"give", [giant])
	var all_given := await _until(func() -> bool:
		return Net.height_of(giant) >= HeightRules.tallest_possible(3) - 0.001, 15.0)
	check("iki cüce bir dev yaptı: %.2f m" % Net.height_of(giant), all_given)
	link.ask(giant, &"leave", [], 0.1)
	check("dev çıktı", await _until(func() -> bool: return Net.players.size() == 2))
	friends.erase(giant)
	await frames(10)
	near("host normal boyuna döndü", Net.height_of(1), Tuning.HEIGHT_BASE, 0.001)
	near("arkadaş normal boyuna döndü", Net.height_of(other), Tuning.HEIGHT_BASE, 0.001)
	var needed := stage.marker_of(highest).needed_height()
	check("raf indi: %.2f m yerine %.2f m boy ister" % [before, needed],
			needed < before and needed <= HeightRules.tallest_possible(2))
	_check_items_on_shelves()
	equal("kalan iki kişi en yüksek eşyayı alır", await _steal(main.world.players.local_body(), highest), &"")
	stage.queue_free()
