extends TestCase
## Kâğıt masasının sandalyeleri: oturmak, kalkmak, dolu sandalye, yola çıkınca kalkmak.

var stage: HeistStage
var hub: Interaction
var me: PlayerBody
var friend: PlayerBody
var rig: PlayerRig

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	hub = stage.interaction
	await stage.open_hideout(HeistStage.hideout_state())
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position, HeistStage.THIEF)
	friend = stage.player(2, spawns[1].global_position, HeistStage.THIEF)
	rig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	await frames(5)

func _key(chair: int) -> StringName:
	return StringName("seat:%d" % chair)

func _chair(chair: int) -> Vector3:
	return hub.thing(_key(chair)).global_position

func _go(body: PlayerBody, chair: int) -> void:
	check("%d. sandalyenin yanında yer yok" % chair, await stage.stand_by(body, _chair(chair) + Vector3.UP * 0.6, 0.6, 1.5))

func _sit(body: PlayerBody, chair: int) -> void:
	await _go(body, chair)
	hub.request_interact(body.peer_id, _key(chair))
	await frames(3)

func test_every_size_sits_and_sees_the_table() -> void:
	for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, HeightRules.tallest_possible(Tuning.MAX_PLAYERS)]:
		stage.set_height(me, height)
		for chair in CardTable.CHAIRS:
			await _go(me, chair)
			var from := me.global_position
			var eye := from + Vector3.UP * me.eye_height()
			var best := hub.input.best_offer(me, eye, eye.direction_to(_chair(chair) + Vector3.UP * 0.6))
			equal("%.2f m, bakılan sandalye önerilir" % height, [best[0], (best[1] as InteractOffer).action], [_key(chair), InteractOffer.SIT])
			hub.request_interact(1, _key(chair))
			await frames(2)
			equal("masa biliyor", stage.cards.view.seats[chair], 1)
			check("sandalyede", me.global_position.distance_to(_chair(chair)) < 0.05 and not me.movement_enabled and me.collision_layer == 0)
			await frames(90)
			var sight := rig.camera.global_position
			check("%.2f m: göz masanın üstünde (%.2f m)" % [height, sight.y], sight.y > 0.95 and sight.y < 4.4)
			var look := rig.look_direction()
			var ahead := Vector2(look.x, look.z).angle_to(Vector2(_middle().x - _chair(chair).x, _middle().z - _chair(chair).z))
			check("masaya bakıyor", absf(ahead) < 0.4 and look.y < 0.0)
			check("kendi ellerini görür", me.visible)
			var up := hub.input.best_offer(me, sight, rig.look_direction())
			equal("kalkmak önerilir", [up[0], (up[1] as InteractOffer).action], [_key(chair), InteractOffer.STAND])
			hub.request_interact(1, _key(chair))
			await frames(2)
			check("kalktığı yere döner", me.global_position.distance_to(from) < 0.3 and me.movement_enabled and me.collision_layer != 0)
			equal("sandalye boş", stage.cards.view.seats[chair], CardTable.EMPTY)

func _middle() -> Vector3:
	var out := Vector3.ZERO
	for chair in CardTable.CHAIRS:
		out += _chair(chair) / CardTable.CHAIRS
	return out

func test_taken_chair_and_busy_hands() -> void:
	await _sit(friend, 2)
	await _go(me, 2)
	equal("dolu sandalye", stage.offer_for(me, _key(2)).blocker, InteractOffer.SEAT_TAKEN)
	hub.request_interact(1, _key(2))
	equal("oturulmaz", stage.cards.view.seats, [0, 0, 2, 0])
	check("oturan itilmez", hub.pranks.target_of(me, me.global_position.direction_to(friend.global_position)) == null)
	await _sit(friend, 1)
	equal("otururken başka sandalyeye geçilmez", stage.cards.view.seats, [0, 0, 2, 0])
	check("otururken haritaya uzanılmaz", hub.input.best_offer(friend, _chair(2) + Vector3.UP, Vector3.FORWARD)[0] == _key(2))
	await _sit(me, 0)
	stage.cards.ask(&"batak")
	equal("boş kalanlara misafir oturur", stage.cards.view.seats, [1, CardTable.GUEST, 2, CardTable.GUEST])
	var third := stage.player(3, _chair(1) + Vector3(0.0, 0.05, 1.0))
	await _go(third, 1)
	equal("misafir yerini verir", stage.offer_for(third, _key(1)).blocker, &"")

func test_leaving_stands_everyone_up() -> void:
	await _sit(me, 0)
	await _sit(friend, 1)
	await stage.travel(HeistStage.hideout_state())
	await frames(3)
	for body: PlayerBody in [me, friend]:
		check("%d ayakta" % body.peer_id, body.movement_enabled and body.collision_layer != 0 and not hub.is_settled(body.peer_id))
	check("sandalyeler kalktı", hub.thing(_key(0)) == null)

func test_player_who_leaves_frees_the_chair() -> void:
	await _sit(friend, 3)
	friend.free()
	EventBus.player_left.emit(2)
	stage.cards.answer(2, &"stand")
	await frames(3)
	equal("boşaldı", stage.cards.view.seats, [0, 0, 0, 0])
	await _sit(me, 3)
	equal("başkası oturur", hub.seats.chair_of(1), 3)

func test_guests_sit_on_the_empty_chairs() -> void:
	stage.cards.answer(1, &"sit", 0)
	await frames(3)
	check("oyun başlamadan misafir yok", hub.seats._guests.is_empty())
	stage.cards.answer(1, &"batak")
	await frames(3)
	equal("üç boş sandalyede misafir", hub.seats._guests.keys(), [1, 2, 3])
	for chair in [1, 2, 3]:
		var guest: CardGuest = hub.seats._guests[chair]
		check("%d. sandalyede oturur" % chair, guest.global_position.distance_to(_chair(chair)) < 0.05)
		equal("on üç kâğıdı var", guest.held(), 13)
	stage.cards.answer(1, &"stand")
	await frames(3)
	check("masa dağılınca giderler", hub.seats._guests.is_empty())
