extends TestCase
## Dart: sıra almak, üç ok atmak, puan, sırayı bırakmak.

const KEY := &"dart"

var stage: HeistStage
var hub: Interaction
var darts: Darts
var me: PlayerBody
var friend: PlayerBody

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	hub = stage.interaction
	darts = hub.darts
	await stage.open_hideout(HeistStage.hideout_state())
	me = stage.player(1)
	friend = stage.player(2)
	_stand(friend, 3.0, 1.2)
	_stand(me, 2.6)
	await frames(5)

## Tahtanın önünde, duvardan `away` m uzakta.
func _stand(body: PlayerBody, away: float, side := 0.0) -> void:
	var at := darts.to_global(Vector3(side, 0.0, away))
	body.teleport(Vector3(at.x, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].floor_y + 0.03, at.z))

func _offer(body: PlayerBody) -> Array:
	var o := stage.offer_for(body, KEY)
	return [o.action, o.subject, o.blocker] if o else []

## Okun `target`a (tahtanın eksenlerinde) saplanması için bakılacak yön: düşüşü kadar yukarı.
func _look_for(body: PlayerBody, target: Vector2) -> Vector3:
	var eye := body.global_position + Vector3.UP * body.eye_height()
	var goal := darts.to_global(Vector3(target.x, target.y, 0.0))
	var aim := goal
	for i in 12:
		var way := eye.direction_to(aim)
		var from := eye + way * body.height * Darts.HAND
		var closing := -(darts.global_basis.inverse() * way).z * DartFlight.speed(body.height)
		var time := darts.to_local(from).z / closing
		aim = goal - DartFlight.GRAVITY * time * time * 0.5
	return eye.direction_to(aim)

func _throw(body: PlayerBody, target := Vector2.ZERO) -> int:
	var before := darts.throws.size()
	hub.request_use(body.peer_id, _look_for(body, target))
	if darts.throws.size() == before:
		return -1
	return darts.throws.back()[3]

func test_three_darts_then_the_next_player() -> void:
	equal("ok alınır", _offer(me), [InteractOffer.TAKE, &"DARTS", &""])
	hub.request_interact(1, KEY)
	equal("nasıl atılacağı yazar", _offer(me), [InteractOffer.THROW_DART, &"DARTS_3", &""])
	check("E'nin işi değil", stage.offer_for(me, KEY).passive)
	equal("arkadaşı bekler", _offer(friend), [InteractOffer.TAKE, &"DARTS", InteractOffer.DART_TURN])
	equal("orta", _throw(me), Darts.BULL)
	equal("art arda atılmaz", _throw(me), -1)
	await frames(60)
	equal("üçlü yirmi", _throw(me, Vector2(0.0, 0.198)), 60)
	await frames(60)
	equal("ıska", _throw(me, Vector2(0.6, 0.0)), 0)
	equal("üç ok da atıldı", [darts.total, darts.darts_left(), _throw(me)], [110, 0, -1])
	await frames(30)
	check("puan okunana kadar sıra onda", darts.thrower == 1)
	await frames(120)
	equal("eli yazıldı, sıra boş", [darts.thrower, darts.best], [0, { 1: 110 }])
	equal("oklar tahtada kalır", darts.throws.size(), 3)
	var board := stage.level.find_children("*", "ScoreBoard", true, false)[0] as ScoreBoard
	check("kara tahtada: %s" % board._dart.text, "1  110" in board._dart.text)
	stage.cards.view = { "wins": { 1: 1, 2: 3 } }
	stage.cards.changed.emit()
	equal("kâğıtta kazananlar, çoktan aza", board._cards.text.split("\n").slice(1), PackedStringArray(["2  3", "1  1"]))
	hub.request_interact(2, KEY)
	equal("sıradaki okları toplar", [darts.thrower, darts.throws, darts.darts_left()], [2, [], 3])

func test_flight_is_what_everyone_sees() -> void:
	hub.request_interact(1, KEY)
	_throw(me)
	darts._fly(0, 0.0)
	var flying: Vector3 = darts._darts[0].global_position
	await frames(60)
	await process_frames()
	var stuck: Vector3 = darts._darts[0].global_position
	check("yolda başlar, tahtada durur", flying.distance_to(stuck) > 0.5)
	var at := darts.to_local(stuck)
	check("ortaya saplandı: %s" % at, Vector2(at.x, at.y).length() < 0.035 and absf(at.z) < 0.01)
	check("burnu duvara bakar", darts._darts[0].global_basis.z.normalized().dot(darts.global_basis.z) > 0.8)

func test_the_line() -> void:
	_stand(me, 1.2)
	await frames(3)
	equal("önünden ok alınmaz", _offer(me)[2], InteractOffer.BEHIND_LINE)
	_stand(me, 2.6)
	await frames(3)
	hub.request_interact(1, KEY)
	_stand(me, 1.2)
	await frames(3)
	equal("önünden atılmaz", [_offer(me)[2], _throw(me)], [InteractOffer.BEHIND_LINE, -1])
	_stand(me, 6.0)
	await frames(3)
	equal("giden sırayı bırakır, eli sayılmaz", [darts.thrower, darts.best], [0, {}])

func test_nobody_locks_the_board() -> void:
	hub.request_interact(1, KEY)
	_throw(me)
	hub.seats.sit(1, 0)
	await frames(3)
	equal("masaya oturan bırakır", darts.thrower, 0)
	hub.request_interact(2, KEY)
	darts._idle = Darts.PATIENCE
	await frames(2)
	equal("oyalanan bırakır", darts.thrower, 0)
	hub.request_interact(2, KEY)
	friend.free()
	EventBus.player_left.emit(2)
	equal("odadan çıkan bırakır", darts.thrower, 0)
	hub.seats.stand(1)
	_stand(me, 2.6)
	await frames(3)
	hub.request_interact(1, KEY)
	_throw(me)
	await stage.travel(HeistStage.hideout_state())
	equal("yola çıkınca yarım el silinir", [darts.thrower, darts.throws, darts.best], [0, [], {}])

func test_every_size_can_play() -> void:
	for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, HeightRules.tallest_possible(Tuning.MAX_PLAYERS)]:
		stage.set_height(me, height)
		_stand(me, 2.6)
		await frames(5)
		hub.request_interact(1, KEY)
		equal("%.2f m boyla orta" % height, _throw(me), Darts.BULL)
		darts._end_turn(false)

func test_friend_in_the_way_is_stunned() -> void:
	hub.request_interact(1, KEY)
	_stand(friend, 1.2)
	await frames(3)
	equal("tahtaya varmaz", _throw(me), 0)
	await frames(40)
	check("arkadaş sersemledi", friend.is_stunned())

## El titreyince kamera da sallanır: ok nişan noktasının gösterdiği yöne gider.
func test_the_crosshair_shows_the_shaking_hand() -> void:
	var rig: PlayerRig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	stage.set_height(me, HeightRules.tallest_possible(Tuning.MAX_PLAYERS))
	me.rotation.y = darts.global_rotation.y
	await frames(5)
	await process_frames()
	var still := rig.look_direction()
	hub.request_interact(1, KEY)
	var most := 0.0
	for i in 60:
		await process_frames()
		most = maxf(most, still.angle_to(rig.look_direction()))
	check("dev nişan alırken eli oynar: %.3f" % most, most > 0.01)
	var look := rig.look_direction()
	hub.request_use(1, look)
	var speed: Vector3 = darts.throws.back()[1]
	check("nişan noktasına gider", speed.normalized().angle_to(look) < 0.001)
	darts._end_turn(false)
	await process_frames()
	await process_frames()
	check("sırası bitince durulur", rig.sway == Vector2.ZERO)
