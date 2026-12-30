extends TestCase
## Arkadaşlar arası şakalar: atılan eşya sersemletir, boş el iter. Boy istemenin yerine geçemezler.

const EAST := Vector3.RIGHT  # avluda bu yönde 13 m boşluk var

var stage: HeistStage
var hub: Interaction
var me: PlayerBody
var friend: PlayerBody
var stuns: Array = []
var shoves: Array = []
var owner_hits := 0

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	hub = stage.interaction
	EventBus.player_stunned.connect(func(id: int, by: int, seconds: float) -> void: stuns.append([id, by, seconds]))
	EventBus.player_shoved.connect(func(id: int, by: int, push: Vector3) -> void: shoves.append([id, by, push]))
	EventBus.owner_struck.connect(func(_id: int, _from: Vector3) -> void: owner_hits += 1)
	me = stage.player(1, _yard())
	friend = stage.player(2, _yard() + EAST * 2.5)
	await stage.steps(5)

func _yard() -> Vector3:
	return stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position

func _seconds(time: float) -> void:
	await stage.steps(ceili(time * 60.0))

func _face(body: PlayerBody, other: PlayerBody) -> Vector3:
	var chest := other.global_position + Vector3.UP * other.body_height * 0.7
	var look := (chest - body.global_position - Vector3.UP * body.eye_height()).normalized()
	body.rotation.y = atan2(-look.x, -look.z)
	return look

## İkisi de verilen boyda, aralarında gap kadar yer varken yan yana durur.
func _pair(mine: float, theirs: float, gap: float) -> void:
	for body: PlayerBody in [me, friend]:
		stage.set_height(body, mine if body == me else theirs)
	me.teleport(_yard())
	friend.teleport(_yard() + EAST * gap)
	for n in 180:
		await stage.steps(1)
		if absf(me.body_height - mine) + absf(friend.body_height - theirs) < 0.01 and friend.is_on_floor() and n > 5:
			break
	stuns.clear()
	shoves.clear()

func test_thrown_item_stuns_and_empties_the_hand() -> void:
	var mine := stage.low_item()
	hub.items.take(1, mine)
	var theirs := stage.low_item()
	hub.items.take(2, theirs)
	var pocketed := stage.low_item()
	hub.items.take(2, pocketed)
	hub.items.select(2, 0)
	hub.request_use(1, _face(me, friend))
	await _seconds(0.6)
	equal("kim, kimden", stuns.map(func(s: Array) -> Array: return s.slice(0, 2)), [[2, 1]])
	near("küçük eşya", stuns[0][2] if stuns else 0.0, InteractTuning.STUN_TIME, 0.01)
	check("sersem", friend.is_stunned() and not me.is_stunned())
	equal("elindekini düşürür", theirs.state, GameItem.State.LOOSE)
	equal("cebindeki kalır", [pocketed.state, pocketed.holder], [GameItem.State.HELD, 2])
	equal("sahibe çarpmış sayılmaz", owner_hits, 0)

	# Sersemken yürümez, zıplamaz, eli tutmaz.
	var at := friend.global_position
	friend.move_input = Vector2(0.0, -1.0)
	friend.wants_jump = true
	hub.request_select(2, 1)
	hub.request_use(2, _face(friend, me))
	hub.request_drop(2)
	await _seconds(0.4)
	check("kıpırdayamaz", friend.global_position.distance_to(at) < 0.05)
	equal("atamaz, bırakamaz", pocketed.state, GameItem.State.HELD)
	friend.wants_jump = false
	await _seconds(InteractTuning.STUN_TIME)
	check("ayılır ve yürür", not friend.is_stunned() and friend.global_position.distance_to(at) > 0.5)
	friend.move_input = Vector2.ZERO

func test_nobody_is_kept_stunned() -> void:
	hub.pranks.stun(2, 1, 1.0)
	hub.pranks.stun(2, 1, 1.0)
	equal("sersemken yeniden sersemlemez", stuns.size(), 1)
	await _seconds(1.0 + InteractTuning.STUN_GUARD * 0.8)
	hub.pranks.stun(2, 1, 1.0)
	equal("ayılınca da bir süre korunur", stuns.size(), 1)
	await _seconds(InteractTuning.STUN_GUARD * 0.3)
	hub.pranks.stun(2, 1, 1.0)
	equal("sonra yine olur", stuns.size(), 2)

func test_only_a_throw_stuns() -> void:
	await _pair(Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE, 0.9)
	_face(me, friend)
	var i := stage.low_item()
	hub.items.take(1, i)
	hub.items.drop_forced(1)
	await _seconds(0.8)
	hub.items.take(1, i)
	hub.items.put_down(1)
	await _seconds(0.5)
	# Yerde duran eşyaya koşarak çarpar.
	friend.teleport(Vector3(i.global_position.x, me.global_position.y, i.global_position.z) + EAST * 1.2)
	friend.rotation.y = PI * 0.5
	friend.move_input = Vector2(0.0, -1.0)
	friend.wants_run = true
	await _seconds(0.8)
	friend.move_input = Vector2.ZERO
	equal("düşen, konan, tekmelenen eşya sersemletmez", stuns.size(), 0)

## Yukarı atan, eşyayı kendi kafasına yer.
func test_what_goes_up_comes_down() -> void:
	hub.items.take(1, stage.low_item())
	hub.request_use(1, Vector3(0.0, 1.0, -0.02).normalized())
	await _seconds(0.3)
	equal("elinden çıkarken kendine çarpmaz", stuns.size(), 0)
	# Eşya önünden çıkar; altına yürür.
	var i: GameItem = hub.items.all().filter(func(g: GameItem) -> bool: return g.state == GameItem.State.LOOSE)[0]
	me.teleport(Vector3(i.global_position.x, me.global_position.y, i.global_position.z))
	await _seconds(2.0)
	equal("kendi attığı kendine düşer", stuns.map(func(s: Array) -> Array: return s.slice(0, 2)), [[1, 0]])

func test_heavier_item_stuns_longer() -> void:
	near("tüy gibi", InteractRules.stun_time(0.2), InteractTuning.STUN_TIME, 0.001)
	check("ağırlaştıkça uzar", InteractRules.stun_time(6.0) > InteractRules.stun_time(2.0))
	near("en ağırı", InteractRules.stun_time(22.0), InteractTuning.STUN_TIME_HEAVY, 0.001)
	var big := stage.tool(&"grandfather_clock")
	hub.items.take(1, big)
	friend.teleport(me.global_position + EAST * 1.6)
	await _seconds(0.2)
	hub.request_use(1, _face(me, friend))
	await _seconds(0.8)
	near("kucağındaki büyük eşya", stuns[0][2] if stuns else 0.0, InteractRules.stun_time(big.mass), 0.01)

## Büyük eşya elden yavaş çıkar; dibindekine atılınca da onun içinde belirir. İkisinde de sersemletir.
func test_big_items_stun_at_every_distance() -> void:
	near("ağır olan yavaşken de sersemletir", InteractRules.stun_speed(22.0), InteractTuning.STUN_SPEED_HEAVY, 0.001)
	near("hafif olan hızlı gelmeli", InteractRules.stun_speed(0.5), InteractTuning.STUN_SPEED, 0.001)
	var tags: Array[StringName] = []
	for i: GameItem in hub.items.all():
		if not i.large or i.tag in tags:
			continue
		tags.append(i.tag)
		for gap: float in [0.62, 0.8, 1.2, 1.6]:
			await _pair(Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE, gap)
			hub.items.take(1, i)
			hub.request_use(1, _face(me, friend))
			await _seconds(0.8)
			equal("%s, %.1f m" % [i.tag, gap], stuns, [[2, 1, InteractRules.stun_time(i.mass)]])
			hub.pranks._safe_until.clear()
		i.release(i.home.origin)  # sıradakinin yolunda durmasın
	check("büyük eşya var", tags.size() > 1)

## Uzun olan uzağa savurur, dev bir de sersemletir. Savrulmanın kendisi player/ testlerindedir.
func test_shove_depends_on_height() -> void:
	for pair: Vector2 in [Vector2(0.5, 1.85), Vector2(1.85, 1.85), Vector2(3.2, 0.5)]:
		await _pair(pair.x, pair.y, 1.0)
		var what := "%.2f m, %.2f m'yi iter" % [pair.x, pair.y]
		hub.request_use(1, _face(me, friend))
		equal("%s: kim, kimden" % what, shoves.map(func(s: Array) -> Array: return s.slice(0, 2)), [[2, 1]])
		var push: Vector3 = shoves[0][2]
		near("%s: baktığı yöne" % what, Vector2(push.x, push.z).normalized().dot(Vector2.RIGHT), 1.0, 0.01)
		await stage.steps(2)
		near("%s: gövde savrulur" % what, friend.velocity.x, push.x, 0.8)
		equal("%s: sersemler mi" % what, stuns.size(), 1 if pair.x > pair.y * InteractTuning.SHOVE_STUN_RATIO else 0)
		await _seconds(InteractTuning.SHOVE_COOLDOWN)

func test_shove_rules() -> void:
	var by_ratio: Array[float] = []
	for ratio: float in [0.05, 0.3, 0.6, 1.0, 1.7, 3.7, 14.5]:
		var push := InteractRules.shove_velocity(EAST, ratio)
		by_ratio.append(push.x)
		var rise := push.y * push.y / (2.0 * 9.8)
		check("%.2f kat: %.2f m havalanır, zıplamaktan yükseğe değil" % [ratio, rise], rise <= MovementRules.jump_height(Tuning.HEIGHT_MIN))
		check("%.2f kat: ağın payını aşmaz" % ratio, push.length() < BodyTuning.SHOVE_TOP)
	var sorted := by_ratio.duplicate()
	sorted.sort()
	equal("uzadıkça artar", by_ratio, sorted)

func test_shove_needs_an_empty_hand_and_a_near_friend() -> void:
	hub.request_use(1, _face(me, friend))
	equal("kolu yetmez", shoves.size(), 0)
	await _pair(Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE, 1.0)
	hub.request_use(1, -_face(me, friend))
	equal("başka yere bakıyor", shoves.size(), 0)
	hub.request_use(1, _face(me, friend))
	hub.request_use(1, _face(me, friend))
	equal("peş peşe itilmez", shoves.size(), 1)
	await _seconds(InteractTuning.SHOVE_COOLDOWN + 0.1)
	await _pair(Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE, 1.0)
	hub.items.take(1, stage.low_item())
	hub.request_use(1, _face(me, friend))
	equal("elinde eşya varken onu atar", shoves.size(), 0)

func test_hidden_friend_is_safe() -> void:
	await _pair(Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE, 1.0)
	var spot := stage.spot(&"wardrobe")
	hub.hiding.enter(2, spot)
	me.teleport(spot.global_transform * Vector3(0.0, 0.0, 1.2))
	await _seconds(0.2)
	check("saklanan itilemez", hub.pranks.target_of(me, _face(me, friend), 0.5) == null)
	hub.pranks.stun(2, 1, 1.0)
	equal("sersemlemez de", stuns.size(), 0)

## İpucu, host kararıyla aynı hesaptır.
func test_hint_follows_the_empty_hand() -> void:
	await _pair(Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE, 1.0)
	var target := [0]
	EventBus.shove_target_changed.connect(func(id: int) -> void: target[0] = id)
	_face(me, friend)
	var rig: PlayerRig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	await _seconds(0.2)
	await process_frames()
	await _seconds(0.1)
	equal("arkadaşı itebilir", target[0], 2)
	hub.items.take(1, stage.low_item())
	await _seconds(0.1)
	equal("eli doluyken itemez", target[0], 0)
	hub.items.put_down(1)
	await _seconds(0.1)
	equal("boşalınca yine", target[0], 2)
	hub.pranks.stun(1, 2, 1.0)
	await _seconds(0.1)
	equal("sersemken itemez", target[0], 0)
	check("dünyası döner", absf(rig.camera.global_rotation.z) > 0.0)
