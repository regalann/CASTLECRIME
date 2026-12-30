class_name HeistPlayer
extends Node
## Oyunu kendi başına oynayan hırsız: eşya toplar, arabaya taşır, boy verir, saklanır, yanındaki her şeyi kullanır.
## Tuşa basan oyuncunun yaptığı istekleri yapar, hiçbir kuralı atlamaz. heist_trial.gd her süreçte bir tane açar.

const STUCK_AFTER := 0.8      # sn
const WALK_LIMIT := 25.0      # sn, tek bir hedefe en çok bu kadar yürür
const CORNER := 0.5           # m, yolun köşesine varmış sayılır
const GIVE_RANGE := 2.0       # m
const POUR_LIMIT := 25.0      # sn, başta boy aktarmaya en çok bu kadar uğraşırlar
const TALL_ENOUGH := CastleTuning.DEEP_VOICE + 0.05  # m; kollara yetişir, sesi kalındır, veren arkadaşınınki incelir
const THROW_RANGE := 4.0      # m, elindeki eşyayı bu kadar yakındaki arkadaşının ya da sahibin kafasına atar
const DARE_RANGE := 9.0       # m, uyanık sahibi bu kadar yakında görünce ona eşya atmaya kalkışabilir
const SHOVE_RANGE := 1.2      # m
const CHASE_TIME := 3.0       # sn, şaka yapacağı arkadaşının peşinden bu kadar koşar
const HIDE_LIMIT := 15.0      # sn, sahip gitmese de saklandığı yerde en çok bu kadar kalır
const HOLD_FROM := 4.0        # m, uyanık sahip bundan yakınsa nefesini tutar
const SNEAK_FROM := 8.0       # m, anahtarı çalmaya giden yatağa bu kadar kala çömelir
const SAFE_FROM := 7.0        # m, sahip bundan uzaktaysa çıkmayı düşünür
## Sesli kilidin istediği ses.
const VOICES: Dictionary[StringName, StringName] = {
	InteractOffer.NEEDS_DEEP_VOICE: &"deep", InteractOffer.NEEDS_THIN_VOICE: &"thin",
}
## Host'un kararıyla olan şeyler. Her makine hepsini aynı sayıda görmeli.
const SHARED_EVENTS: Array[StringName] = [
	&"item_picked_up", &"item_dropped", &"item_secured",
	&"hide_entered", &"hide_exited", &"hide_state_changed", &"hide_held", &"height_flow_started",
	&"player_caught", &"player_freed", &"player_grabbed", &"player_released", &"player_stunned", &"player_shoved",
	&"player_emoted",
	&"cat_state_changed", &"owner_state_changed", &"owner_sleep_changed", &"owner_dazed",
	&"obstacle_state_changed", &"castle_cycle_changed",
]

var main: GameMain
var phase := EventBus.Phase.LOBBY
var day := 0
var playing := false
var _mischief := 0.0          # sıradaki hedefin bir arkadaş olma olasılığı
var _seen: Dictionary[StringName, int] = {}
var _money := Vector2i.ZERO   # arabadaki ganimet ve günün hedefi
var _emotes: Dictionary[int, StringName] = {}   # oyuncu -> süren emote
## Neyi kaç kez kullandı: hangi şeylerin hiç denenmediğini gösterir.
var _used: Dictionary[StringName, int] = {}
var _visited: Dictionary[StringName, bool] = {}
var _frame_ms: Array[float] = []
var _walked := INF            # m, bu gece kendi yürüdüğü yol; hiç oynamadıysa sonsuz
var _idle := 0.0              # sn, yürüyebilecekken geçen süre: tutsak, saklı, oturan ve sersem sayılmaz
var _last_at := Vector3.ZERO
var _random := RandomNumberGenerator.new()
var _end := 0
var _chatter: Chatter         # yalnızca --talk ile
var _heard: Dictionary[int, bool] = {}
var _thief := 0              # yalnızca --safe ile: anahtarı sahipten çalan
var _cracker := 0            # kasayı açan dev
var _sneaks := false         # hedefine yaklaşınca çömelir

## Asıl oyunu açar; çağırmadan önce bir kare beklenmiş olmalı.
static func open(tree: SceneTree) -> HeistPlayer:
	var player := HeistPlayer.new()
	player.main = MainBot.open_main(tree)
	tree.root.add_child(player)
	return player

func _ready() -> void:
	for event in SHARED_EVENTS:
		EventBus.connect(event, _on_shared_event.bind(event))
	EventBus.loot_total_changed.connect(func(total: int, quota: int) -> void: _money = Vector2i(total, quota))
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.player_emoted.connect(_on_player_emoted)
	EventBus.player_left.connect(func(peer_id: int) -> void: _emotes.erase(peer_id))

func _on_player_emoted(peer_id: int, emote: StringName) -> void:
	if emote:
		_emotes[peer_id] = emote
	else:
		_emotes.erase(peer_id)

func _process(delta: float) -> void:
	if _chatter:
		for id: int in Net.players:
			var mouth := main.voice.get_speaker(id)
			if mouth and mouth.talking:
				_heard[id] = true
	if playing:
		_frame_ms.append(delta * 1000.0)
		if is_in_castle():
			var step := _last_at.distance_to(_body().global_position)
			if step < 1.0:  # daha uzunu ışınlanmaktır
				_walked += step
			_last_at = _body().global_position
			if is_open() and _is_free():
				_idle += delta

func _on_phase_changed(new_phase: EventBus.Phase, new_day: int) -> void:
	phase = new_phase
	day = new_day

func _on_shared_event(...args: Array) -> void:
	var event: StringName = args.back()
	_seen[event] = _seen.get(event, 0) + 1

func forget_events() -> void:
	_seen.clear()

func seen(event: StringName) -> int:
	return _seen.get(event, 0)

## Şatoda ya da üste miyiz? Yolda ve şato kurulurken değiliz.
func is_in_castle() -> bool:
	return main.world != null and not main.world.is_waiting() and _hub().day != Interaction.NOTHING

func is_heist_open() -> bool:
	return is_open() and not _hub().in_hideout()

## Soygunda ya da üste: bir şeylere dokunulabilir.
func is_open() -> bool:
	return is_in_castle() and _hub().is_open

# --- Oynamak ---

## `giant` verilirse önce herkes boyunu ona aktarır. Yoksa host `tall` olana biraz boy verir: yüksek kollara o
## yetişir, kalın sesli odur; kısalan host'un sesi de incelir. Süre bundan sonra başlar.
## mischief: arkadaşlarına ne kadar bulaşacağı, 0-1. talks: oynarken konuşur. robs: `tall` sahibin anahtarını çalıp
## `giant`a götürür, kasayı o açar.
func play(seconds: float, giant: int, tall: int, mischief: float, talks := false, robs := false) -> void:
	playing = true
	_thief = tall if robs else 0
	_cracker = giant if robs else 0
	_mischief = mischief
	if talks:
		_open_mouth()
		_chatter.start()
	_frame_ms.clear()
	_walked = 0.0
	_idle = 0.0
	_used.clear()
	_visited.clear()
	main.world.set_controls_enabled(false)
	_end = Time.get_ticks_msec() + int((seconds + POUR_LIMIT) * 1000.0)
	if robs:
		await _pour_into(giant, (_hub().thing(&"safe:0") as WallSafe).marker.needed_height() + 0.1)
	elif giant:
		await _pour_into(giant, Net.players.size() * Tuning.HEIGHT_BASE - (Net.players.size() - 1) * Tuning.HEIGHT_MIN)
	elif Net.is_host() or Net.my_id() == tall:
		await _pour_into(tall, TALL_ENOUGH)
	_end = Time.get_ticks_msec() + int(seconds * 1000.0)
	while _is_on():
		await _do_something()
	if is_in_castle():
		_stand_still()
	if _chatter:
		_chatter.stop()
	playing = false

func _hub() -> Interaction:
	return main.world.get_node(^"Interaction")

func _body() -> PlayerBody:
	return main.world.players.local_body()

func _is_on() -> bool:
	return Time.get_ticks_msec() < _end and is_open()

func _is_free() -> bool:
	return not _hub().is_settled(Net.my_id()) and not _hub().jail.has(Net.my_id()) and not _body().is_stunned()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _stand_still() -> void:
	var body := _body()
	body.move_input = Vector2.ZERO
	body.wants_run = false
	body.wants_crouch = false
	body.wants_jump = false
	EventBus.height_give_requested.emit(Net.my_id(), 0)

## Arkadaşının yanına gidip boyu `until` olana kadar verir; alan olduğu yerde bekler.
func _pour_into(friend: int, until: float) -> void:
	var me := Net.my_id()
	var limit := Time.get_ticks_msec() + POUR_LIMIT * 1000.0
	while Time.get_ticks_msec() < limit and is_open() and Net.players.has(friend) and Net.height_of(friend) < until - 0.01:
		var before := Net.height_of(me)
		if me != friend and before > Tuning.HEIGHT_MIN + 0.001:
			await _walk_to(main.world.players.bodies[friend].global_position, true, GIVE_RANGE * 0.65)
			EventBus.height_give_requested.emit(me, friend)
			await _wait(1.0)
			while is_open() and Net.height_of(me) < before and Net.height_of(friend) < until:  # akış sürüyor
				before = Net.height_of(me)
				await _wait(0.3)
		await _wait(0.1)
	if is_open():
		_stand_still()

func _do_something() -> void:
	var me := Net.my_id()
	for spot in _hide_spots():
		if spot.occupant == me:
			await _stay_hidden(spot)
			return
	if _hub().seats.is_seated(me):
		await _play_cards()
		return
	if not _is_free():
		await _wait(0.5)
		return
	if me in [_thief, _cracker] and await _rob(me):
		return
	var goal := _pick_goal()
	await _walk_to(_place_of(goal), goal is VanLoad or goal is HighSwitch)
	if not (_is_on() and _is_free() and is_instance_valid(goal)):
		return
	if goal is HighSwitch and InteractRules.flat_distance(_body().global_position, goal.global_position) < InteractTuning.ARM * 2.0:
		_visited[(goal as HighSwitch).key] = true
	if goal is PlayerBody:
		if _chance(maxf(_mischief, 0.5)):
			await _prank(goal)
		else:
			await _give_to((goal as PlayerBody).peer_id)
	elif not (goal is Interactable and await _use(goal)):
		await _use_nearby()
	if _is_on() and _is_free():
		await _fool_around()

## Kasa soygununda sıradaki iş. Yapacak bir şeyi yoksa ya da sahip uyanıksa false; o zaman ötekiler gibi oynar.
func _rob(me: int) -> bool:
	var hub := _hub()
	var safe := hub.thing(&"safe:0") as WallSafe
	var gold := safe.gold()
	var key := hub.items.item(ItemWorld.OWNER_KEY)
	var goal: Interactable
	if _owner_distance() < INF:
		return false
	if me == _thief and key.holder == me:
		await _walk_to(main.world.players.bodies[_cracker].global_position, true, GIVE_RANGE)
		if _is_on() and _is_free():
			hub.request_select(me, key.slot)
			await _wait(0.3)
			hub.request_drop(me)
			await _wait(1.0)
		return true
	if me == _thief and key.state == GameItem.State.RESTING or me == _cracker and key.state == GameItem.State.LOOSE:
		goal = hub.thing(StringName("item:%d" % key.item_id))
	elif me == _thief:
		return false
	elif key.holder == me:
		goal = safe
	elif gold.holder == me:
		goal = hub.thing(&"van:0")
	elif safe.state == WallSafe.OPEN and gold.is_free():
		goal = hub.thing(StringName("item:%d" % gold.item_id))
	elif safe.state == WallSafe.SHUT:   # kasanın önünde hırsızı bekler; dev gezerse sahibi uyandırır
		if InteractRules.flat_distance(_body().global_position, safe.grip()) > GIVE_RANGE:
			await _walk_to(safe.grip(), true)
		await _wait(0.5)
		return true
	else:
		return false
	_sneaks = me == _thief
	await _walk_to(_beside(key.global_position) if _sneaks else _place_of(goal), true)
	_sneaks = false
	if not (_is_on() and _is_free() and await _use(goal)):
		await _wait(0.5)
	return true

## Yatakla duvar arasındaki anahtara uzanılacak yer: çevresinde, yolun en yakınına vardığı nokta.
func _beside(at: Vector3) -> Vector3:
	var body := _body()
	var map := body.get_world_3d().navigation_map
	var best := at
	var nearest := INF
	for i in 12:
		var spot := at + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
		var path := NavigationServer3D.map_get_path(map, body.global_position, spot, true)
		var left := InteractRules.flat_distance(path[-1], spot) if path else INF
		if left < nearest:
			nearest = left
			best = spot
	return best

## Tutsak arkadaş, sahip uyanıksa saklanacak yer, yüklü cep, boy vereceği arkadaş, bir canlı; çoğu zaman da
## şatodaki şeylerden biri. Az bulunan türler de denensin diye önce tür seçilir, sonra daha önce gitmediği
## yakınlardakilerden biri.
func _pick_goal() -> Node3D:
	var hub := _hub()
	if hub.jail.door and not hub.jail.is_empty() and _chance(0.4):
		return hub.jail.door
	var refuge := _nearest_refuge()
	if refuge and _owner_distance() < INF and _chance(0.5):
		return refuge
	if hub.items.loot_value(Net.my_id()) > 0 and _chance(0.6):
		return hub.thing(&"van:0")
	var closet := _nearest_full_closet()
	if closet and _chance(_mischief):
		return closet
	var lever := _nearest_lever()
	if lever and _chance(0.5):
		return lever
	if _nearest_friend(INF) and _chance(_mischief):
		return main.world.players.bodies[_nearest_friend(INF)]
	var creatures := get_tree().get_nodes_in_group(&"obstacles")
	if creatures and _chance(0.1):
		return creatures[_random.randi() % creatures.size()]
	var kinds: Dictionary[StringName, Array] = {}
	for thing: Interactable in hub._things.values():
		# "everywhere" olanların kendi yeri yoktur, yanından geçerken kullanılırlar.
		if thing.everywhere or _visited.has(thing.key) or (thing is ItemHandle and not _can_take((thing as ItemHandle).item)):
			continue
		kinds.get_or_add(thing.get_script().get_global_name(), []).append(thing)
	if kinds.is_empty():
		_visited.clear()
		return _body()
	var kind := &"ItemHandle"
	if not kinds.has(kind) or _chance(0.4):
		kind = kinds.keys()[_random.randi() % kinds.size()]
	var here := _body().global_position
	kinds[kind].sort_custom(func(a: Interactable, b: Interactable) -> bool:
		return _place_of(a).distance_squared_to(here) < _place_of(b).distance_squared_to(here))
	var goal: Interactable = kinds[kind][_random.randi() % mini(kinds[kind].size(), 4)]
	_visited[goal.key] = true
	return goal

## Boyunun yettiği, daha önce yanına varmadığı en yakın yüksek kol, sürgü ya da kapak.
func _nearest_lever() -> HighSwitch:
	var here := _body().global_position
	var best: HighSwitch
	for thing: Interactable in _hub()._things.values():
		if thing is HighSwitch and not _visited.has(thing.key) and _body().height >= CastleTuning.TALL \
				and (best == null or here.distance_to(thing.global_position) < here.distance_to(best.global_position)):
			best = thing
	return best

func _hide_spots() -> Array[HideSpot]:
	var out: Array[HideSpot] = []
	out.assign(_hub()._things.values().filter(func(thing: Interactable) -> bool: return thing is HideSpot))
	return out

## Boyunun sığdığı en yakın boş saklanma yeri.
func _nearest_refuge() -> HideSpot:
	return _nearest_spot(func(spot: HideSpot) -> bool: return spot.occupant == 0 and _body().height <= spot.max_height)

## İçinde arkadaşı olan, kapağını kimsenin tutmadığı en yakın dolap ya da sandık.
func _nearest_full_closet() -> HideSpot:
	return _nearest_spot(func(spot: HideSpot) -> bool: return spot.occupant != 0 and spot.has_door() and spot.holder() == 0)

func _nearest_spot(fits: Callable) -> HideSpot:
	var here := _body().global_position
	var best: HideSpot
	for spot in _hide_spots():
		if fits.call(spot) and (best == null \
				or here.distance_to(spot.global_position) < here.distance_to(best.global_position)):
			best = spot
	return best

func _owner() -> CastleOwner:
	return get_tree().get_first_node_in_group(&"castle_owner") as CastleOwner

## Uyanık sahibin uzaklığı (m); uyuyorsa sonsuz.
func _owner_distance() -> float:
	var lord := _owner()
	if lord == null or lord.state == EventBus.OwnerState.SLEEPING:
		return INF
	return lord.global_position.distance_to(_body().global_position)

## Elinde eşya var ve uyanık sahip önünde: kafasına atılabilir.
func _can_hit_owner() -> bool:
	return _hub().items.active_item(Net.my_id()) != null and _owner_distance() < DARE_RANGE \
			and not InteractRules.out_of_sight(_body(), _owner().global_position + Vector3.UP * CreatureTuning.OWNER_TALL * 0.7)

## Sahip yakındayken nefesini tutar, bazen dışarıyı görmek için kapağı aralar. Sahip kulpu tutunca çoğu
## kapağı yüzüne çarpıp kaçar. Arkadaşı kapağı tutarsa zorlar. Şakacılar uzun kalır ki tutmaya yetişen olsun.
## Süre bitince bazısı içeride kalır: saklıyken görülen de karşılaştırılsın.
func _stay_hidden(spot: HideSpot) -> void:
	var me := Net.my_id()
	var hub := _hub()
	var curious := _chance(0.3)
	var brave := _chance(0.8)
	var patience := _random.randf_range(1.0, 4.0 + 8.0 * _mischief)
	var limit := Time.get_ticks_msec() + HIDE_LIMIT * 1000.0
	var pose := 0
	while patience > 0.0 and Time.get_ticks_msec() < limit and _is_on() and hub.hiding.is_hidden(me):
		var away := _owner_distance()
		var wanted := HideSpot.HOLDING if away < HOLD_FROM else (HideSpot.AJAR if curious else 0)
		if wanted != pose:
			pose = wanted
			hub.request_hide_pose(me, pose)
			_count({ 0: &"nefes alma", HideSpot.HOLDING: &"nefes tutma", HideSpot.AJAR: &"kapak aralama" }[pose])
		if brave and spot.state & HideSpot.HANDLE:
			_count(&"kapağı çarpma")
			break
		if spot.holder():
			await _push_lid(spot)
			pose = 0
			continue
		await _wait(0.1)
		if away > SAFE_FROM:
			patience -= 0.1
	if is_open() and hub.hiding.is_hidden(me) and (_is_on() or _chance(0.5)):
		hub.request_interact(me, spot.key)
	await _wait(0.5)

## Dışarıdan tutulan kapağa yüklenir. Arkadaşı o sırada bırakırsa kapaklanır, bırakmazsa kapak onun yüzüne çarpar.
func _push_lid(spot: HideSpot) -> void:
	var me := Net.my_id()
	var hub := _hub()
	var offer := spot.offer(_body())
	if offer == null or offer.action != InteractOffer.FORCE_OUT:
		await _wait(0.1)
		return
	_count(&"kapağı zorlama")
	hub.request_hide_pose(me, HideSpot.PUSHING)
	var until := Time.get_ticks_msec() + int(offer.hold_time * 1000.0)
	while Time.get_ticks_msec() < until and _is_on() and spot.holder() and hub.hiding.is_hidden(me):
		await get_tree().physics_frame
	if is_open() and hub.hiding.is_hidden(me):
		if spot.holder():
			hub.request_interact(me, spot.key)
			await _wait(0.5)
		hub.request_hide_pose(me, 0)

## Oyun başlatır, sırası gelince kâğıt atar. Kimi oyunun ortasında kalkar, kimi yola çıkılırken hâlâ oturur.
func _play_cards() -> void:
	var me := Net.my_id()
	var hub := _hub()
	var table := _table()
	var limit := Time.get_ticks_msec() + _random.randf_range(4.0, 12.0) * 1000.0
	while Time.get_ticks_msec() < limit and _is_on() and hub.seats.is_seated(me):
		if table.view.get("turn", -1) < 0:
			_count(&"kâğıt oyunu")
			table.ask(CardTable.GAMES.keys().pick_random())
		elif table.view.moves:
			_count(&"kâğıt atma")
			table.ask(&"play", table.view.moves.pick_random())
		await _wait(0.5)
	if is_open() and hub.seats.is_seated(me) and (_is_on() or _chance(0.5)):
		_count(&"masadan kalkma")
		hub.request_interact(me, StringName("seat:%d" % hub.seats.chair_of(me)))
		await _wait(0.5)

## Atış çizgisinin biraz gerisi.
func _dart_line() -> Vector3:
	return _hub().darts.to_global(Vector3(_random.randf_range(-0.4, 0.4), 0.0, _hub().darts._line + 0.3))

## Sırası gelen üç oku da atar; kimi atmadan gider.
func _throw_darts() -> void:
	var me := Net.my_id()
	var darts := _hub().darts
	while _is_on() and _is_free() and darts.thrower == me and darts.darts_left() > 0 and _chance(0.9):
		var way := darts.global_position - _body().global_position - Vector3.UP * _body().eye_height()
		_face(way)
		_count(&"dart atma")
		_hub().request_use(me, way.normalized() + Vector3(0.0, _random.randf_range(0.0, 0.1), 0.0))
		await _wait(0.8)

func _table() -> CardTable:
	return main.world.get_node(^"CardTable")

func _count(what: StringName) -> void:
	_used[what] = _used.get(what, 0) + 1

func _chance(part: float) -> bool:
	return _random.randf() < part

## Boyunun yettiği eşya. Arada bir yetmeyene de gider: "boyun yetmiyor" ipucu da denensin.
func _can_take(item: GameItem) -> bool:
	if item.state == GameItem.State.RESTING and item.grab_point().y > item.marker.floor_y + _body().reach():
		return _chance(0.05)
	return item.is_free()

func _place_of(goal: Node3D) -> Vector3:
	if goal is DartBoard:
		return _dart_line()
	if goal is VanLoad:  # alanın kendisi şatonun köşesindedir, şekli arabanın yanında
		return (get_tree().get_first_node_in_group(&"level_extraction").get_child(0) as Node3D).global_position
	return (goal as ItemHandle).item.global_position if goal is ItemHandle else goal.global_position

func _face(way: Vector3) -> void:
	_body().rotation.y = atan2(-way.x, -way.z)

func _walk_to(goal: Vector3, upright := false, near := CORNER) -> void:
	var body := _body()
	var path := NavigationServer3D.map_get_path(body.get_world_3d().navigation_map, body.global_position, goal, true)
	if _sneaks:   # yol mobilyadan yarım metre uzakta biter
		path.append(goal)
	body.wants_run = _chance(0.4)
	body.wants_crouch = not (upright or body.wants_run) and _chance(0.3)
	var limit := Time.get_ticks_msec() + WALK_LIMIT * 1000.0
	var corner := 1
	var stuck := 0
	var last := body.global_position
	var since := 0.0
	while corner < path.size() and stuck < 4 and Time.get_ticks_msec() < limit and _is_on() and _is_free():
		var way := path[corner] - body.global_position
		way.y = 0.0
		if way.length() < (near if corner == path.size() - 1 else CORNER):
			corner += 1
			continue
		_face(way)
		if _sneaks:
			body.wants_run = false
			body.wants_crouch = body.global_position.distance_to(goal) < SNEAK_FROM
		body.move_input = Vector2(0, -1)
		await get_tree().physics_frame
		since += get_physics_process_delta_time()
		if since > STUCK_AFTER and _is_on():
			if _can_hit_owner() and _chance(maxf(_mischief, 0.3)):
				await _prank(_owner())
			elif body.global_position.distance_to(last) < CORNER:
				stuck += 1
				await _get_past()
			last = body.global_position
			since = 0.0
	if is_in_castle():
		_body().move_input = Vector2.ZERO
		if _body().wants_crouch:  # çömelen yükseğe uzanamaz
			_body().wants_crouch = false
			await _wait(0.3)

## Önünü kapatan kapıyı açar; kapı yoksa zıplar.
func _get_past() -> void:
	for thing in _hub().things_near(_body().global_position):
		if thing is Door and thing.state == Door.CLOSED and await _use(thing):
			return
	_body().wants_jump = true
	await _wait(0.3)
	if is_in_castle():
		_body().wants_jump = false

func _use_nearby() -> void:
	var things := _hub().things_near(_body().global_position)
	while things and _is_on():
		if await _use(things.pop_at(_random.randi() % things.size())):
			return

## Şu an kullanılamıyorsa false.
func _use(thing: Interactable) -> bool:
	var offer := thing.offer(_body())
	if offer and VOICES.has(offer.blocker) and VoiceLock.fits(_body().height, VOICES[offer.blocker]):
		_count(&"sesli kilide mırıldanma")
		await _hum(CastleTuning.VOICE_LOCK_TIME + 1.0)
		return true
	if offer == null or offer.blocker or offer.passive or offer.action in [InteractOffer.END_DAY, InteractOffer.DEPART]:
		return false
	var hub := _hub()
	var key := thing.key
	_count(thing.get_script().get_global_name())
	if offer.hold_time > 0.0:
		await _wait(offer.hold_time)
	if not _is_on():
		return true
	hub.request_interact(Net.my_id(), key)
	await _wait(_random.randf_range(1.0, 3.0) if offer.sustained else 0.3)
	if thing is DartBoard:
		await _throw_darts()
	if offer.sustained and is_open():
		hub.request_release(Net.my_id(), key)
	return true

func _give_to(friend: int) -> void:
	EventBus.height_give_requested.emit(Net.my_id(), friend)
	await _wait(_random.randf_range(0.5, 2.5))
	EventBus.height_give_requested.emit(Net.my_id(), 0)

func _hum(seconds: float) -> void:
	EventBus.humming_changed.emit(Net.my_id(), true)
	await _wait(seconds)
	EventBus.humming_changed.emit(Net.my_id(), false)

## Arkadaşının ya da sahibin peşinden koşar; elinde eşya varsa kafasına atar, eli boşsa iter.
func _prank(victim: Node3D) -> void:
	var body := _body()
	var armed := _hub().items.active_item(Net.my_id()) != null
	var limit := Time.get_ticks_msec() + CHASE_TIME * 1000.0
	while victim != body and _is_on() and _is_free() and is_instance_valid(victim) and Time.get_ticks_msec() < limit:
		var way := victim.global_position - body.global_position
		_face(way)
		if way.length() <= (THROW_RANGE if armed else SHOVE_RANGE):
			body.move_input = Vector2.ZERO
			_count((&"sahibe eşya atma" if victim is CastleOwner else &"eşya atma") if armed else &"itme")
			var tall := (victim as PlayerBody).body_height if victim is PlayerBody else CreatureTuning.OWNER_TALL
			_hub().request_use(Net.my_id(), way + Vector3.UP * (tall * 0.7 - body.eye_height()))
			await _wait(0.5)
			return
		body.move_input = Vector2(0, -1)
		await get_tree().physics_frame
	if is_in_castle():
		_body().move_input = Vector2.ZERO

## Yandaki arkadaşa boy vermek ya da şaka yapmak, eşya fırlatmak, bırakmak, mırıldanmak, emote yapmak.
func _fool_around() -> void:
	var me := Net.my_id()
	var hub := _hub()
	match _random.randi() % 10:
		0:
			var friend := _nearest_friend(GIVE_RANGE)
			if friend:
				await _give_to(friend)
		1:
			hub.request_use(me, InteractRules.forward(_body()) + Vector3.UP * 0.2)
		2:
			hub.request_drop(me)
		3:
			hub.request_select(me, _random.randi() % (InteractTuning.POCKETS + 1))
		4:
			await _hum(_random.randf_range(0.5, 2.0))
		5, 6:
			var friend := _nearest_friend(THROW_RANGE)
			if friend:
				await _prank(main.world.players.bodies[friend])
		7, 8:
			_count(&"emote")
			EventBus.emote_requested.emit(me, Emotes.ALL.pick_random())
			await _wait(_random.randf_range(0.5, 3.0))
			if _chance(0.5):  # yoksa süresi dolunca ya da yürüyünce biter
				EventBus.emote_requested.emit(me, &"")

func _nearest_friend(within: float) -> int:
	var best := 0
	for id: int in main.world.players.bodies:
		var away: float = main.world.players.bodies[id].global_position.distance_to(_body().global_position)
		if id != Net.my_id() and away < within:
			within = away
			best = id
	return best

func _open_mouth() -> void:
	if _chatter == null:
		_chatter = Chatter.open(main.voice, _random.randf_range(100.0, 240.0))

## Mikrofonunu ayarlardan kapatıp açar, sonra bağırır.
func call_out() -> void:
	_heard.clear()
	_open_mouth()
	await _chatter.switch_mic()
	_chatter.shout(1.5)
	await _wait(2.5)

# --- Gördüğünü anlatmak ---

func heard() -> Array:
	return _heard.keys()

## Bu makinede görünen durum.
func report() -> Dictionary:
	if main.world == null:
		return {}
	var hub := _hub()
	var players := {}
	# Herkes yakalanınca soygun hemen biter; host sonuncuyu hücreye koymaz, ama artık bir önemi yoktur.
	for id: int in main.world.players.bodies:
		players[id] = { "boy": Net.height_of(id), "yer": main.world.players.bodies[id].global_position,
				"saklı": hub.hiding.is_hidden(id), "tutsak": hub.is_open and hub.jail.has(id),
				"oturuyor": hub.seats.is_seated(id), "şapka": Net.players[id].hat if Net.players.has(id) else -1 }
	var items := {}
	for item in hub.items.all():
		if item.state != GameItem.State.RESTING:
			items[item.item_id] = { "durum": item.state, "tutan": item.holder, "sıra": item.slot, "değer": item.value }
			if item.state == GameItem.State.LOOSE:
				items[item.item_id]["yer"] = item.global_position
	var things := {}
	for thing: Interactable in hub._things.values():
		if thing.state != thing.first_state:
			things[String(thing.key)] = thing.state
	var creatures := {}
	for creature: Creature in (main.world.get_node(^"Creatures") as Creatures)._all:
		var kind := String(creature.get_script().get_global_name())
		creatures["%s %d" % [kind, creatures.size()]] = { "durum": creature.get(&"state"), "yer": creature.global_position }
	var night := []
	var shelves := {}
	for level: Level in main.world.find_children("*", "Level", true, false):
		night = [level.night_seed, level.star(), NightRules.surprise(level.night_seed, level.day), (main.world.get_node(^"Creatures") as Creatures).dark]
		for item in hub.items.all():
			if item.state == GameItem.State.RESTING:
				shelves["%d %s" % [item.item_id, item.tag]] = item.global_position
	var talking := Net.players.keys().filter(main.voice.is_talking)
	talking.sort()
	var cards := _table().view.duplicate()
	for own: String in ["me", "hand", "moves"]:  # herkes kendi elini görür
		cards.erase(own)
	return { "gün": hub.day, "gece": night, "raf": shelves, "soygun sürüyor": hub.is_open, "üs": hub.stations.state, "masa": cards,
			"dart": [hub.darts.thrower, hub.darts.total, hub.darts.throws, hub.darts.best] if hub.in_hideout() else [],
			"film": _is_film_open(), "ganimet ve hedef": _money, "oyuncu": players, "eşya": items, "kapı ve kol": things,
			"canlı": creatures, "konuşan": talking, "emote": _emotes, "olay sayısı": _seen }

## Yeni geceye önceki geceden kalanlar; hiçbiri olmamalı. Her makine bütün oyunculara kendi gözüyle bakar.
func leftovers() -> Array[String]:
	var out := stuck_bodies()
	if _is_film_open():
		out.append("film kapanmamış")
	return out

func stuck_bodies() -> Array[String]:
	var out: Array[String] = []
	for id: int in main.world.players.bodies:
		var body: PlayerBody = main.world.players.bodies[id]
		if not body._can_move():
			out.append("%s yürüyemiyor" % Net.players[id].name)
		if body.carried_mass > 0.0:
			out.append("%s eli boşken yük taşıyor" % Net.players[id].name)
	if not is_nan(main.world.rig()._nook):
		out.append("kendi kamerası saklandığı ya da oturduğu yerde kalmış")
	return out

func _is_film_open() -> bool:
	return (get_tree().get_first_node_in_group(Finale.GROUP) as Finale).visible

## Kullandıkları, yürüdüğü yol (m) ve kare süreleri: [en uzun, yüzde 99'u bundan kısa] (ms).
func summary() -> Dictionary:
	_frame_ms.sort()
	var count := _frame_ms.size()
	return { "used": _used, "walked": _walked, "idle": _idle, "frames": [_frame_ms.back(), _frame_ms[int(count * 0.99)]] if count else [0.0, 0.0] }
