extends TestCase
## Olayların görüntüsü doğru yerde ve doğru zamanda mı: alev, su, kırıklar, nefes, notalar.

const VISUALS := preload("res://visuals/visuals.tscn")

class Player extends Node3D:
	var peer_id := 3
	var height := 1.8
	var body_height := 1.8
	var gait := MovementRules.Gait.WALK

class Jumper extends Player:
	var grounded := true
	func is_grounded() -> bool:
		return grounded

class Walker extends Node3D:
	signal foot_down(side: int, position: Vector3)

## Ekransız makinede basılan izin rengi geri okunamaz; basarken yazılır.
class Ledger extends Footprints:
	var sizes: Array[float] = []
	var coats: Array[Color] = []
	func stamp(at: Vector3, yaw: float, side: int, size: float, coat: Color) -> void:
		super(at, yaw, side, size, coat)
		sizes.append(size)
		coats.append(coat)

class Pool extends HazardZones:
	func is_submerged(_point: Vector3) -> bool:
		return true

class Beast extends Node3D:
	var obstacle_id := 5
	var tag: StringName
	var state := 0
	var sign_height := 1.0

class Cat extends Node3D:
	var cat_id := 0
	var state := EventBus.CatState.SLEEPING

class Hazard extends Marker3D:
	var id := 7
	var tag: StringName
	var zone := AABB(Vector3.ZERO, Vector3(8, 3, 8))
	var settings := {}

class Loot extends Node3D:
	var item_id := 9
	var tag := &"vase_tall"
	var size := Vector3(0.4, 0.8, 0.4)
	var star := false

var atmosphere: CastleAtmosphere
var effects: WorldEffects

func before_each() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	atmosphere = visuals.get_node(^"Atmosphere")
	effects = visuals.get_node(^"Effects")

func _in_group(node: Node3D, group: StringName, at := Vector3.ZERO) -> Node3D:
	node.add_to_group(group)
	add_child(node)
	node.position = at
	return node

func _creature(tag: StringName) -> Beast:
	var creature := Beast.new()
	creature.tag = tag
	creature.add_child((load("res://assets/characters/%s.glb" % tag) as PackedScene).instantiate())
	_in_group(creature, &"obstacles")
	# Durum her değişimde yeniden bildirilir; görüntü bir kez takılmalı.
	for state in [0, 1, 0]:
		EventBus.obstacle_state_changed.emit(5, tag, state)
	return creature

## Olayın o an çıkardığı parçacıklar.
func _bursts() -> Array[GPUParticles3D]:
	var found: Array[GPUParticles3D] = []
	found.assign(effects.get_children().filter(func(n: Node) -> bool: return n is GPUParticles3D and not n.is_queued_for_deletion()))
	return found

func _clear() -> void:
	for burst in _bursts():
		burst.free()

func _color(p: GPUParticles3D) -> Color:
	return (p.material_override as StandardMaterial3D).albedo_color

func test_dragon_spits_fire_only_while_roaring() -> void:
	var dragon := _creature(&"dragon")
	var found := dragon.find_children("*", "DragonBreath", true, false)
	equal("ejderhanın nefesi", found.size(), 1)
	var breath: DragonBreath = found[0]
	breath.set_process(false)
	dragon.state = DragonView.State.AWAKE
	var roared := 0
	for i in 60:
		breath._process(0.1)
		roared += int(breath.is_roaring())
		for flames in breath._fire:
			equal("alev ağzı açıkken çıkar (%d)" % i, flames.emitting, breath.is_roaring())
	near("alevin süresi", roared * 0.1, DragonBreath.ROAR.y - DragonBreath.ROAR.x, 0.11)
	check("alevin ışığı sönmedi", not breath._light.visible)

## Duman ve alev, canlandırma masasının hareketleriyle aynı anda çıkar.
func test_dragon_breath_matches_its_clips() -> void:
	check("kükreme alevden önce bitiyor", DragonBreath.ROAR.y < DragonClips.find(&"roar").length)
	for state: DragonView.State in DragonView.CLIPS:
		var breaths: float = DragonClips.find(DragonView.CLIPS[state]).length / DragonBreath.EXHALES[state].x
		near("%s nefesi hareketin süresine sığmıyor" % DragonView.CLIPS[state], breaths, roundf(breaths))

func test_ghost_glows_without_a_shadow() -> void:
	var ghost := _creature(&"ghost")
	equal("hayaletin ışığı", ghost.find_children("*", "OmniLight3D", true, false).size(), 1)
	var veil := 0
	for mesh: MeshInstance3D in ghost.find_children("Body", "MeshInstance3D", true, false):
		equal("hayaletin gölgesi", mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for i in mesh.mesh.get_surface_count():
			veil += int(mesh.get_active_material(i) is ShaderMaterial)
	equal("saydam yüzey", veil, 1)

func test_water_splashes_at_its_surface() -> void:
	atmosphere.dress_with(effects, 6, [], [])
	atmosphere.add_hazards([_in_group(_hazard(&"tide"), HazardZones.GROUP)])
	var water := atmosphere.zones.waters[0]
	water.rising = true
	water.level = 1.0
	await process_frames()
	for kind: EventBus.NoiseKind in [EventBus.NoiseKind.STEP, EventBus.NoiseKind.ITEM]:
		_clear()
		EventBus.noise_made.emit(Vector3(4, 0, 4), 2.0, kind, 3)
		check("su sıçramadı", _bursts().any(func(p: GPUParticles3D) -> bool: return _color(p) == WaterSplash.DROPS))
		for p in _bursts():
			near("sıçrama yüzeyde değil", p.global_position.y, CastleTuning.TIDE_DEPTH, 0.01)
	check("gürültü halkası suyun altında kaldı", effects.rings.get_children().any(func(r: Node3D) -> bool: return r.visible and r.global_position.y > CastleTuning.TIDE_DEPTH))
	_clear()
	EventBus.item_dropped.emit(9, Vector3(4, 0, 4))
	equal("suyun içinde toz", _bursts().size(), 0)
	EventBus.noise_made.emit(Vector3(20, 0, 4), 2.0, EventBus.NoiseKind.STEP, 3)
	equal("kuru yerde su", _bursts().size(), 0)

func _hazard(tag: StringName) -> Hazard:
	var hazard := Hazard.new()
	hazard.tag = tag
	return hazard

func test_only_giants_raise_dust() -> void:
	var player: Player = _in_group(Player.new(), &"players")
	for height: float in [0.5, 1.8, 5.0]:
		_clear()
		player.body_height = height
		EventBus.noise_made.emit(Vector3.ZERO, 1.0, EventBus.NoiseKind.STEP, 3)
		equal("%.1f m boyunda adımın tozu" % height, _bursts().size(), int(height > 3.0))

func test_landing_from_high_raises_dust() -> void:
	var player: Jumper = _in_group(Jumper.new(), &"players")
	for drop: float in [0.5, 2.0]:
		_clear()
		player.grounded = false
		player.position.y = drop
		await frames(2)
		player.position.y = 0.0
		player.grounded = true
		await frames(2)
		equal("%.1f m düşenin tozu" % drop, _bursts().size(), int(drop > 1.0))

func _rings(who: Node3D) -> Array[Node]:
	return who.find_children("*", "DizzyStars", true, false)

func test_stars_spin_until_the_daze_ends() -> void:
	var castle_owner := _in_group(Beast.new(), &"castle_owner")
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	var mark: MoodSign = castle_owner.find_children("*", "MoodSign", false, false)[0]
	EventBus.sound_requested.emit(&"owner/bonk", Vector3.ZERO)
	equal("sersemletmeyen eşyada yıldız", _rings(castle_owner).size(), 0)
	EventBus.owner_dazed.emit(0.6)
	EventBus.owner_dazed.emit(0.3)
	equal("yıldız halkası", _rings(castle_owner).size(), 1)
	await process_frames()
	var stars: DizzyStars = _rings(castle_owner)[0]
	check("yıldızlar başının üstünde değil", stars.global_position.y > castle_owner.global_position.y + 0.9)
	equal("yıldızların yanında civcivler", stars.get_child_count(), 2)
	check("başı dönerken soru işareti duruyor", not mark.visible)
	await get_tree().create_timer(0.4).timeout
	equal("kısa sersemlik uzununu kesti", _rings(castle_owner).size(), 1)
	await get_tree().create_timer(0.3).timeout
	await process_frames()
	equal("ayılınca yıldız kalmaz", _rings(castle_owner).size(), 0)
	check("ayılınca soru işareti dönmedi", mark.visible)

## Otururken belli etmez; ayağa kalkınca kulaklarından buhar çıkar, beşincide başı alev alır, uyuyunca yatışır.
func test_the_owner_gets_up_angrier_each_time() -> void:
	var castle_owner := _in_group(Beast.new(), &"castle_owner")
	EventBus.owner_dazed.emit(0.3)
	var rage := OwnerRage.of(castle_owner)
	equal("ilk sersemlik", rage.step, 1)
	var hissed := func(seconds: float) -> bool:
		var until := Time.get_ticks_msec() + int(seconds * 1000.0)
		var steam := false
		while Time.get_ticks_msec() < until:
			await get_tree().process_frame
			steam = steam or rage.is_hissing()
		return steam
	check("yerde otururken buhar çıkıyor", not await hissed.call(0.2))
	check("kalkınca buhar çıkmıyor", await hissed.call(1.8))
	for i in OwnerRage.STEPS - 1:
		check("%d. basamakta başı yanıyor" % rage.step, not rage.is_burning())
		EventBus.owner_dazed.emit(0.0)
	check("son basamakta başı yanmıyor", rage.is_burning())
	EventBus.owner_dazed.emit(0.0)
	equal("en çok beş basamak", rage.step, OwnerRage.STEPS)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	check("uyuyunca öfkesi geçmiyor", not rage.is_burning() and not await hissed.call(0.8))

## Sahip yalnızca kovalarken ve hızlıyken toz kaldırır; ikinci kovalamada tozu ikiye katlanmaz.
func test_the_chasing_owner_kicks_up_dust() -> void:
	var castle_owner := Beast.new()
	_in_group(castle_owner, &"castle_owner")
	var run := func(speed: float) -> void:
		for i in 60:
			castle_owner.position.x += speed / 60.0
			for dust: ChaseDust in castle_owner.find_children("*", "ChaseDust", false, false):
				dust._process(1.0 / 60.0)
	for again in 2:
		castle_owner.state = EventBus.OwnerState.CHASING
		EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	await process_frames()
	var found := castle_owner.find_children("*", "ChaseDust", false, false)
	equal("sahibin ardındaki toz", found.size(), 1)
	var dust: ChaseDust = found[0]
	run.call(2.0)
	check("ağır yürürken toz kalkıyor", not dust.is_blowing())
	run.call(5.0)
	check("koşarken toz kalkmıyor", dust.is_blowing())
	near("ölçülen hız", dust.speed, 5.0, 0.2)
	castle_owner.state = EventBus.OwnerState.SEARCHING
	run.call(5.0)
	check("kovalamıyorken toz kalkıyor", not dust.is_blowing())

func test_giants_shake_only_those_nearby() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var giant: Player = _in_group(Player.new(), &"players")
	var shaken := func(height: float, far: float) -> float:
		giant.body_height = height
		giant.position = Vector3(far, 0, 0)
		effects.shake._strength = 0.0
		EventBus.noise_made.emit(giant.global_position, 1.0, EventBus.NoiseKind.STEP, giant.peer_id)
		return effects.shake._strength
	check("yanındaki dev sarsmıyor", shaken.call(5.0, 2.0) > 0.03)
	check("uzaklaşınca sarsıntı azalmıyor", shaken.call(5.0, 9.0) < shaken.call(5.0, 2.0) * 0.5)
	equal("uzaktaki dev", shaken.call(5.0, 20.0), 0.0)
	equal("olağan boydaki", shaken.call(1.8, 1.0), 0.0)
	Controls.head_bob_scale = 0.0
	equal("sallanmayı kapatanda", shaken.call(5.0, 2.0), 0.0)
	Controls.head_bob_scale = 1.0
	shaken.call(5.0, 2.0)
	await process_frames()
	check("görüntü kaymadı", not is_zero_approx(camera.v_offset) or not is_zero_approx(camera.h_offset))
	await get_tree().create_timer(1.2).timeout
	check("sarsıntı dinmiyor", is_zero_approx(camera.v_offset) and is_zero_approx(camera.h_offset))
	camera.free()

## Saklanan, sahibin önünden geçtiğini ekranının titremesinden de anlar.
func test_the_owners_steps_are_felt_nearby() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var castle_owner := _in_group(Node3D.new(), &"castle_owner")
	var view := _with_view(castle_owner, "owner_view")
	var felt := func(speed: float, far: float) -> float:
		effects.shake._strength = 0.0
		view.motion.velocity = Vector3.RIGHT * speed
		view.foot_down.emit(0, Vector3(far, 0, 0))
		return effects.shake._strength
	equal("yatmadan önce", felt.call(6.0, 1.0), 0.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	check("koşan sahibin adımı hissedilmiyor", felt.call(6.0, 2.0) > 0.015)
	check("yürüyenin adımı hissedilmiyor", felt.call(1.5, 2.0) > 0.0)
	check("yürüyen koşan kadar sarsıyor", felt.call(1.5, 2.0) < felt.call(6.0, 2.0) * 0.5)
	equal("uzaktaki sahip", felt.call(6.0, 12.0), 0.0)
	camera.free()

## Feneri görüntüsü takar; ışığı burada ayarlanır: gölge düşürür, düşük kalitede düşürmez.
func test_the_owner_carries_a_real_light() -> void:
	var castle_owner := _in_group(Node3D.new(), &"castle_owner")
	var view := _with_view(castle_owner, "owner_view")
	atmosphere.quality = CastleAtmosphere.Quality.MEDIUM
	for state in [EventBus.OwnerState.SEARCHING, EventBus.OwnerState.CHASING]:
		EventBus.owner_state_changed.emit(state)
	await process_frames(2)
	var lamps := view.find_children("*", "OmniLight3D", true, false)
	equal("fener sayısı", lamps.size(), 1)
	equal("ışığı ayarlayan", get_tree().get_nodes_in_group(OwnerLantern.GROUP).size(), 1)
	var lamp: OmniLight3D = lamps[0]
	check("eşyaların gölgesi düşmüyor", lamp.shadow_enabled)
	for part: GeometryInstance3D in lamp.get_parent().find_children("*", "GeometryInstance3D", true, false):
		equal("%s ışığı örtüyor" % part.name, part.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	atmosphere.quality = CastleAtmosphere.Quality.LOW
	await process_frames(2)
	check("düşük kalitede de gölge çiziliyor", not lamp.shadow_enabled)
	atmosphere.quality = CastleAtmosphere.Quality.MEDIUM

## Kapalı kapının altından, fenerin olmadığı yana ışık sızar. Açık kapıda, uzakta ve arada duvar varken sızmaz.
func test_the_lantern_leaks_under_closed_doors() -> void:
	var door := Door.new()
	door.setup(Vector2(1.6, 3.0))
	door.opens_for_creatures = false
	add_child(door)
	var lamp := OmniLight3D.new()
	add_child(lamp)
	var lantern := OwnerLantern.new()
	lantern.light = lamp
	lantern.holder = _with_view(_in_group(Node3D.new(), &"castle_owner", Vector3(0, 0, -1)), "owner_view")
	lamp.add_child(lantern)
	var glow: DoorGlow = lantern.find_children("*", "DoorGlow", true, false)[0]
	var leak := func(at: Vector3) -> float:
		lamp.position = at
		await get_tree().create_timer(2.0 / DoorGlow.PACE).timeout
		return glow.strength(door)
	var close: float = await leak.call(Vector3(0.3, 1.1, -1.5))
	check("kapının dibindeki fener sızmıyor", close > 0.8)
	var strip: MeshInstance3D = glow.find_children("*", "MeshInstance3D", true, false)[0]
	check("ışık fenerin olduğu yana düşüyor", strip.visible and strip.global_transform.basis.z.z > 0.0)
	var further: float = await leak.call(Vector3(0.3, 1.1, 3.2))
	check("uzaklaşınca kısılmıyor", further < close * 0.7 and further > 0.0)
	check("öbür yana geçince dönmüyor", strip.global_transform.basis.z.z < 0.0)
	near("uzaktaki fener", await leak.call(Vector3(0, 1.1, 8)), 0.0)
	check("sönen şerit gizlenmiyor", not strip.visible)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(6, 6, 0.2)
	wall.add_child(shape)
	add_child(wall)
	wall.position = Vector3(0, 0, -1)
	near("arada duvar var", await leak.call(Vector3(0, 1.1, -1.6)), 0.0)
	wall.free()
	check("duvar kalkınca sızmıyor", await leak.call(Vector3(0, 1.1, -1.6)) > 0.8)
	door.state = Door.OPEN
	near("açık kapı", await leak.call(Vector3(0, 1.1, -1.6)), 0.0)
	# Şato kalkarken kapı fenerden önce silinebilir.
	door.free()
	glow._process(0.1)
	check("silinen kapıdan sonra şerit kaldı", not strip.visible)

## Kamera arkadaşının kafasına girince içini değil arkasındakini görür; burun buruna duran arkadaş görünür kalır.
func test_a_friend_around_the_eye_turns_clear() -> void:
	var eye := Camera3D.new()
	add_child(eye)
	eye.make_current()
	var friend := Player.new()
	var view := _with_view(friend, "thief_view")
	_in_group(friend, &"players")
	var own := Player.new()
	own.peer_id = Net.my_id()
	var own_view := _with_view(own, "thief_view")
	_in_group(own, &"players")
	await process_frames(3)
	var clearness := func(who: HumanView) -> Array:
		return who.find_children("*", "GeometryInstance3D", true, false).map(func(part: GeometryInstance3D) -> float: return part.transparency)
	var head := view.global_transform * view.rig.head_top(0.16)
	for far: Array in [[0.5, 0.0], [0.05, 1.0], [0.5, 0.0]]:
		eye.global_position = head + Vector3.BACK * far[0]
		await get_tree().create_timer(BodyFade.TIME * 2.0).timeout
		var seen: Array = clearness.call(view)
		check("gövdenin parçaları bulunamadı", seen.size() > 2)
		near("%.2f m'deki arkadaşın saydamlığı" % far[0], seen.min(), far[1])
		near("%.2f m'deki arkadaşın her yeri aynı" % far[0], seen.max(), far[1])
	# Silindir şapkanın içi, berelinin tepesinden yukarıdadır.
	eye.global_position = view.global_transform * view.rig.head_top(BodyStretch.HEAD + 0.32)
	for case: Array in [["hat_beanie", 0.0], ["hat_top", 1.0]]:
		(view as ThiefView).set_hat(case[0])
		await get_tree().create_timer(BodyFade.TIME * 2.0).timeout
		near("%s: tepesinin 32 cm üstünden bakana saydamlığı" % case[0], (clearness.call(view) as Array).max(), case[1])
	eye.reparent(own)
	eye.global_position = own_view.global_transform * own_view.rig.head_top(0.16)
	await get_tree().create_timer(BodyFade.TIME * 2.0).timeout
	near("kendi gövdesi saydamlaştı", (clearness.call(own_view) as Array).max(), 0.0)
	eye.free()

## İtilenin hız çizgisi, kırığı, yıldızı kendi gözünün birkaç santim önünden de geçer; orada ekranı kaplamaz.
func test_nothing_flat_covers_the_eye() -> void:
	for paint: StandardMaterial3D in [Particles.glow(Color(1, 1, 1, 0.8)), Particles.glow(Color.WHITE), Particles.matte(Color.WHITE)]:
		check("gözün dibinde silinmiyor", paint.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED)
		check("silinmesi kameranın kestiği yerden önce bitmiyor", paint.distance_fade_min_distance >= Particles.CLIP)
		check("bir adım ötede de soluk", paint.distance_fade_max_distance < 1.0)

func test_entry_items_shine_in_their_own_color() -> void:
	var loot: Loot = _in_group(Loot.new(), LootGlints.GROUP)
	check("sıradan eşya özel sanılıyor", not LootGlints.is_rare(loot))
	loot.set(&"tag", HideoutCatalog.TREASURES.keys()[0])
	check("özel eşya sıradan sanılıyor", LootGlints.is_rare(loot))
	check("etiketi olmayan eşya", not LootGlints.is_rare(_bare()))
	check("sıradan eşya gözde sanılıyor", not LootGlints.is_star(loot) and not LootGlints.is_star(_bare()))
	loot.star = true
	check("gecenin gözdesi hale taşımıyor", LootGlints.is_star(loot))

func _bare() -> Node3D:
	var bare := Node3D.new()
	add_child(bare)
	return bare

func test_only_flying_loot_leaves_a_trail() -> void:
	var loot: Loot = _in_group(Loot.new(), LootGlints.GROUP)
	EventBus.item_dropped.emit(loot.item_id, Vector3.ZERO)
	await frames(2)
	var trail: GPUParticles3D = effects.trails.get_child(0)
	check("yere konan eşya iz bırakıyor", not trail.emitting)
	for i in 8:
		loot.position.x += 0.2
		await frames(1)
	check("uçan eşyanın izi yok", trail.emitting)
	await get_tree().create_timer(0.3).timeout
	check("duran eşya iz bırakıyor", not trail.emitting)
	EventBus.item_picked_up.emit(loot.item_id, 3)
	await get_tree().create_timer(trail.lifetime + 0.1).timeout
	await process_frames()
	equal("eline alınanın izi kaldı", effects.trails.get_child_count(), 0)

func test_a_stunned_thief_sees_double() -> void:
	var other: Player = _in_group(Player.new(), &"players", Vector3(3, 0, 0))
	var own: Player = _in_group(Player.new(), &"players")
	own.peer_id = Net.my_id()
	EventBus.player_stunned.emit(other.peer_id, 0, 0.4)
	equal("arkadaşının başında yıldız", _rings(other).size(), 1)
	await process_frames()
	check("başkası sersemleyince kendi ekranın bulanmaz", not effects.dizzy.visible)
	EventBus.player_stunned.emit(own.peer_id, other.peer_id, 0.4)
	await process_frames()
	check("sersemleyenin ekranı bulanmadı", effects.dizzy.visible)
	equal("kendi başındaki yıldız önünü kapatır", _rings(own).size(), 0)
	await get_tree().create_timer(0.5).timeout
	await process_frames()
	check("ayılanın ekranı bulanık kaldı", not effects.dizzy.visible)

func test_the_prankster_laughs() -> void:
	var friend: Player = _in_group(Player.new(), &"players", Vector3(3, 0, 0))
	friend.peer_id = 5
	var prankster: Player = _in_group(Player.new(), &"players")
	EventBus.player_stunned.emit(friend.peer_id, 0, 0.1)
	EventBus.player_stunned.emit(friend.peer_id, prankster.peer_id, 0.1)
	EventBus.player_shoved.emit(friend.peer_id, prankster.peer_id, Vector3(4, 1, 0))
	await get_tree().create_timer(WorldEffects.LAUGH_AFTER + 0.1).timeout
	check("şakayı yapan gülmüyor", prankster.has_node(^"Laugh"))
	equal("bir kez güler", prankster.find_children("*", "MoodSign", false, false).size(), 1)
	check("şakayı yiyen gülüyor", not friend.has_node(^"Laugh"))
	await get_tree().create_timer(MoodSign.LAUGH_TIME * 2.0).timeout
	await process_frames()
	check("gülmesi bitmiyor", not prankster.has_node(^"Laugh"))

func test_the_dazed_do_not_laugh() -> void:
	var duel: Array[Player] = [_in_group(Player.new(), &"players"), _in_group(Player.new(), &"players", Vector3(3, 0, 0))]
	duel[1].peer_id = 5
	EventBus.player_stunned.emit(5, 3, 1.5)
	EventBus.player_stunned.emit(3, 5, 1.5)
	await get_tree().create_timer(WorldEffects.LAUGH_AFTER + 0.1).timeout
	check("başı dönen gülüyor", not duel.any(func(who: Player) -> bool: return who.has_node(^"Laugh")))

func test_a_shove_draws_lines_along_the_push() -> void:
	var friend := _in_group(Player.new(), &"players", Vector3(0, 0, 4))
	EventBus.player_shoved.emit(3, 0, Vector3.ZERO)
	equal("kımıldamayanın çizgisi", _bursts().size(), 0)
	EventBus.player_shoved.emit(3, 0, Vector3(0, 0, -5))
	equal("itilenin çizgileri", _bursts().size(), 1)
	check("çizgiler itildiği yöne uzanmıyor", _bursts()[0].global_basis.y.is_equal_approx(Vector3.FORWARD))
	var trail: GPUParticles3D = effects.trails.get_child(0)
	await frames(2)
	check("yerinden kımıldamayan iz bırakıyor", not trail.emitting)
	for i in 8:
		friend.position.z -= 0.2
		await frames(1)
	check("savrulanın izi yok", trail.emitting)

func test_dirty_shoes_leave_prints_indoors() -> void:
	var castle: Level = (load(CastleList.scene_for_day(7)) as PackedScene).instantiate()
	var layout: LevelLayout = castle.layout_script.new()
	castle.free()
	var prints := Ledger.new()
	add_child(prints)
	prints.setup(layout, CastleThemes.for_day(7))
	var player: Player = _in_group(Player.new(), &"players")
	var walker := Walker.new()
	player.add_child(walker)
	await process_frames()
	var yard: LevelLayout.Room
	var hall: LevelLayout.Room
	for room in layout.rooms:
		if room.open_sky:
			yard = room
		elif room.floor_model == LevelLayout.WOOD:
			hall = room
	var center := yard.rect.get_center()
	var snow := Vector3(center.x, yard.floor_y() + LevelLayout.FLOOR_TOP, center.y)
	var inside := Vector3(hall.rect.position.x + 2.0, hall.floor_y() + LevelLayout.FLOOR_TOP, hall.rect.position.y + 2.0)
	walker.foot_down.emit(0, inside)
	equal("temiz ayakkabının izi", prints.coats.size(), 0)
	walker.foot_down.emit(1, snow)
	prints.coats.clear()
	walker.foot_down.emit(0, inside + Vector3.UP)
	equal("masanın üstünde iz", prints.coats.size(), 0)
	walker.foot_down.emit(0, Vector3(-50, LevelLayout.FLOOR_TOP, -50))
	equal("şatonun dışında iz", prints.coats.size(), 0)
	for i in Footprints.STEPS * 2:
		walker.foot_down.emit(i % 2, inside)
	check("kar içeri taşınmadı: %d" % prints.coats.size(), prints.coats.size() in range(Footprints.STEPS - 2, Footprints.STEPS + 1))
	check("iz adım adım solmuyor", prints.coats[0].a > prints.coats[-1].a + 0.5)
	# İz, basanın boyundadır.
	walker.foot_down.emit(1, snow)
	player.height = Tuning.HEIGHT_BASE * 3.0
	walker.foot_down.emit(0, inside)
	near("devin izi üç katı", prints.sizes[-1], 3.0, 0.01)
	# Sudan çıkanın izi ıslaktır, kar silinir.
	prints.coats.clear()
	prints.zones = Pool.new()
	walker.foot_down.emit(1, inside)
	equal("suyun içinde iz", prints.coats.size(), 0)
	prints.zones.free()
	prints.zones = null
	walker.foot_down.emit(0, inside)
	check("sudan çıkanın izi ıslak değil", prints.coats.size() == 1 and Footprints.is_wet(prints.coats[0]))

func test_a_step_in_a_puddle_splashes() -> void:
	var castle: Level = (load(CastleList.scene_for_day(2)) as PackedScene).instantiate()
	var layout: LevelLayout = castle.layout_script.new()
	castle.free()
	var ground := Node3D.new()
	add_child(ground)
	var prints := Footprints.new()
	prints.puddles = Puddles.new()
	for part: Node3D in [prints.puddles, prints]:
		ground.add_child(part)
		part.call(&"setup", layout, CastleThemes.for_day(2))
	var player: Player = _in_group(Player.new(), &"players")
	var walker := Walker.new()
	player.add_child(walker)
	await process_frames()
	var before := ground.get_child_count()
	var puddle := prints.puddles._spots[0]
	walker.foot_down.emit(0, puddle.origin + puddle.basis.x)
	equal("kuru yere basınca su sıçradı", ground.get_child_count(), before)
	walker.foot_down.emit(1, puddle.origin)
	check("birikintiye basınca su sıçramadı", ground.get_child_count() > before)

func test_broken_loot_scatters_in_its_own_colors() -> void:
	var loot := _in_group(Loot.new(), LootGlints.GROUP, Vector3(2, 0, 0))
	EventBus.item_broken.emit(8, 10)
	equal("başka eşyanın kırığı", _bursts().size(), 0)
	EventBus.item_broken.emit(9, 10)
	equal("kırıkların renkleri", _bursts().map(_color), Breakage.COLORS[&"vase_tall"])
	for p in _bursts():
		check("kırık eşyanın yerinde değil", AABB(Vector3(1.8, 0, -0.2), Vector3(0.4, 0.8, 0.4)).has_point(p.global_position))
	_clear()
	loot.set(&"tag", &"yeni_eşya")
	EventBus.item_broken.emit(9, 10)
	equal("rengi bilinmeyen eşya", _bursts().map(_color), Breakage.MARBLE)

func test_glass_flies_once_when_the_case_breaks() -> void:
	equal("kırık camın durumu", WorldEffects.GLASS_BROKEN, GlassCase.BROKEN)
	equal("camın ölçüsü", Breakage.PANE, Vector2(GlassCase.PANE.y, GlassCase.PANE.z))
	var case := _hazard(&"glass")
	case.settings = { "loot": [4, 5] }
	_in_group(case, HazardZones.GROUP, Vector3(1, 1, 1))
	EventBus.obstacle_state_changed.emit(7, &"glass", GlassCase.RINGING)
	EventBus.obstacle_state_changed.emit(8, &"glass", GlassCase.BROKEN)
	equal("sağlam camın parçası", _bursts().size(), 0)
	EventBus.obstacle_state_changed.emit(7, &"glass", GlassCase.BROKEN)
	check("cam uçuşmadı", _bursts().size() > 0)
	for p in _bursts():
		near("cam vitrinin yerinde değil", p.global_position.distance_to(Vector3(1, 1.4, 1)), 0.0)

func test_notes_wear_the_color_of_the_voice() -> void:
	var player: Player = _in_group(Player.new(), &"players")
	player.height = CastleTuning.THIN_VOICE
	EventBus.humming_changed.emit(3, true)
	var notes := effects.mouths.notes_of(player)
	equal("ince sesin notası", _color(notes), MouthEffects.THIN)
	player.height = CastleTuning.DEEP_VOICE
	await process_frames()
	equal("boyu uzayanın notası", _color(notes), MouthEffects.DEEP)
	EventBus.humming_changed.emit(3, false)
	check("susunca nota çıkıyor", not notes.emitting)
	EventBus.humming_changed.emit(3, true)
	player.free()
	await process_frames()
	equal("çıkan oyuncudan kalan", effects.mouths.get_child_count(), 0)

func test_breath_shows_only_in_the_cold() -> void:
	var player := _in_group(Player.new(), &"players")
	var breath := effects.mouths.breath_of(player)
	atmosphere.use_theme(CastleThemes.for_day(1))
	await process_frames()
	check("ılık şatoda nefes", not breath.emitting)
	atmosphere.use_theme(CastleThemes.for_day(7))
	await process_frames()
	check("karda nefes yok", breath.emitting)
	player.hide()
	await process_frames()
	check("saklananı nefesi ele veriyor", not breath.emitting)
	player.show()
	atmosphere.use_theme(CastleThemes.for_day(8))
	await process_frames()
	check("nefes sonraki şatoda da çıkıyor", not breath.emitting)
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		equal("%d. şatoda soğuk" % day, theme.cold, theme.weather == CastleTheme.Weather.SNOW)

func test_only_a_player_coughs() -> void:
	_in_group(Player.new(), &"players", Vector3(0, 0, 5))
	EventBus.noise_made.emit(Vector3.ZERO, 6.0, EventBus.NoiseKind.OBSTACLE, 0)
	equal("kazın sesi öksürük sayıldı", effects.mouths.get_child_count(), 0)
	EventBus.noise_made.emit(Vector3(0, 0, 5), 6.0, EventBus.NoiseKind.OBSTACLE, 3)
	equal("öksürük", effects.mouths.get_child_count(), 1)
	var puff: GPUParticles3D = effects.mouths.get_child(0)
	check("öksürük ağzından çıkmıyor", puff.global_position.distance_to(Vector3(0, 1.5, 5)) < 0.5)

func test_the_caught_see_the_inside_of_a_sack() -> void:
	EventBus.player_caught.emit(Net.my_id() + 1)
	await process_frames()
	check("arkadaşı yakalanınca kendi ekranına çuval iner", not effects.sack.visible)
	EventBus.player_caught.emit(Net.my_id())
	await process_frames()
	check("yakalananın ekranına çuval inmedi", effects.sack.visible)
	await get_tree().create_timer(SackView.DROP + SackView.CARRY + SackView.LIFT + 0.1).timeout
	await process_frames()
	check("çuval kalkmadı", not effects.sack.visible)
	EventBus.player_caught.emit(Net.my_id())
	EventBus.session_ended.emit(&"left")
	await process_frames()
	check("oyundan çıkanın ekranında çuval kaldı", not effects.sack.visible)

func _bags() -> Array[Node]:
	return effects.find_children("*", "BaggedThief", false, false)

func test_the_owner_lifts_the_caught_thief_in_a_sack() -> void:
	var castle_owner := Beast.new()
	var holder: HumanView = (load("res://animation/owner_view.tscn") as PackedScene).instantiate()
	castle_owner.add_child(holder)
	_in_group(castle_owner, &"castle_owner", Vector3(5, 0, 5))
	var friend := Player.new()
	friend.add_child((load("res://animation/thief_view.tscn") as PackedScene).instantiate())
	_in_group(friend, &"players", Vector3(5, 0, 4))
	EventBus.player_caught.emit(friend.peer_id)
	equal("oyuna dönen tutsak, sahip uyurken", _bags().size(), 0)
	castle_owner.state = EventBus.OwnerState.SEARCHING
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	var mark: MoodSign = castle_owner.find_children("*", "MoodSign", false, false)[0]
	# Görüntü gövdesini fizik karesinde izler; sahip konduğu yere varmadan çuval eski yerinde çıkardı.
	await frames(2)
	await process_frames()
	EventBus.player_caught.emit(friend.peer_id)
	equal("sahibin elindeki çuval", _bags().size(), 1)
	await process_frames()
	var bag: BaggedThief = _bags()[0]
	var middle := bag.global_transform * -BaggedThief.HOLD
	var hand := holder.bone_socket(&"LeftHand").global_position
	check("çuval sahibin ellerinde değil: %s, eli %s" % [middle, hand], middle.distance_to(hand) < 0.8)
	check("soru işareti çuvalın önünde", not mark.visible)
	await get_tree().create_timer(BaggedThief.TIME + 0.1).timeout
	await process_frames()
	equal("sahip kollarını indirince", _bags().size(), 0)
	check("soru işareti dönmedi", mark.visible)

## Soygun, sahip birini tutarken biterse çuval ortada kalmaz.
func test_the_sack_leaves_with_its_owner() -> void:
	var castle_owner := Beast.new()
	castle_owner.state = EventBus.OwnerState.SEARCHING
	castle_owner.add_child((load("res://animation/owner_view.tscn") as PackedScene).instantiate())
	_in_group(castle_owner, &"castle_owner")
	var friend := Player.new()
	friend.add_child((load("res://animation/thief_view.tscn") as PackedScene).instantiate())
	_in_group(friend, &"players")
	EventBus.player_caught.emit(friend.peer_id)
	var bag: BaggedThief = _bags()[0]
	castle_owner.free()
	check("çuval sahnede olmayan elleri arıyor", not bag.is_processing())
	await process_frames()
	equal("sahipsiz çuval", _bags().size(), 0)

func test_a_held_lid_strains_until_it_flies_open() -> void:
	var spot := Hazard.new()
	spot.tag = &"wardrobe"
	_in_group(spot, LevelMarker.GROUPS[LevelMarker.Kind.HIDE], Vector3(3, 0, 0))
	var lids: LidEffects = effects.find_children("*", "LidEffects", false, false)[0]
	var held := 9 << HideSpot.HOLDER_SHIFT
	EventBus.hide_state_changed.emit(spot.id, held)
	await get_tree().create_timer(HideSpot.RATTLE * 1.5).timeout
	equal("yalnızca tutulan kapaktan çıkan", lids.get_child_count(), 0)
	EventBus.hide_state_changed.emit(spot.id, held | HideSpot.PUSHING)
	await get_tree().create_timer(HideSpot.RATTLE).timeout
	check("yüklenilen kapaktan toz çıkmıyor", lids.get_child_count() > 0)
	EventBus.hide_state_changed.emit(spot.id, held)
	for puff in lids.get_children():
		puff.free()
	await get_tree().create_timer(HideSpot.RATTLE * 1.5).timeout
	equal("yüklenmeyi bırakınca çıkan", lids.get_child_count(), 0)
	EventBus.hide_state_changed.emit(spot.id, HideSpot.SLAMMED)
	check("kapak fırlarken toz çıkmıyor", lids.get_child_count() > 0)

## Hırsızın veya şato sahibinin gerçek görüntüsünü taşıyan gövde.
func _with_view(who: Node3D, view: String) -> HumanView:
	var body: HumanView = (load("res://animation/%s.tscn" % view) as PackedScene).instantiate()
	who.add_child(body)
	return body

## Konuşanın yanaklarından çizgiler çıkar; rengi notalar gibi sesin inceliğidir, kendi ağzından çıkan görünmez.
func test_a_talking_friend_is_easy_to_find() -> void:
	var friend := Player.new()
	friend.height = 0.6
	_with_view(friend, "thief_view")
	_in_group(friend, &"players")
	var own := Player.new()
	own.peer_id = Net.my_id()
	_with_view(own, "thief_view")
	_in_group(own, &"players", Vector3(3, 0, 0))
	for who: Player in [friend, own]:
		EventBus.talking_changed.emit(who.peer_id, true)
	await process_frames()
	equal("kendi ağzından çıkan çizgi", own.find_children("*", "VoiceLines", true, false).size(), 0)
	var lines: VoiceLines = friend.find_children("*", "VoiceLines", true, false)[0]
	check("konuşan arkadaş belli olmuyor", lines.is_visible_in_tree())
	check("çizgiler ağzından uzakta: %s" % lines.global_position, lines.global_position.distance_to(effects.mouths._mouth_at(friend).origin) < 0.4)
	equal("ince sesin rengi", (lines.material_override as StandardMaterial3D).albedo_color, MouthEffects.THIN)
	EventBus.talking_changed.emit(friend.peer_id, false)
	lines._process(VoiceLines.SYLLABLE.y)
	check("susunca çizgiler duruyor", not lines.visible)

## Saklanma yerine giren arkadaş: gerçek görüntüsü, saklanma yerinin gerçek modeli.
func _hide_friend(tag: StringName, height: float, peer_id := 3) -> Player:
	var spot := Hazard.new()
	spot.tag = tag
	spot.id = 30 + peer_id
	spot.add_child((load("res://assets/hide_spots/hide_%s.glb" % tag) as PackedScene).instantiate())
	_in_group(spot, LevelMarker.GROUPS[LevelMarker.Kind.HIDE], Vector3(peer_id * 4.0, 0, 0))
	var friend := Player.new()
	friend.peer_id = peer_id
	friend.height = height
	(_with_view(friend, "thief_view") as ThiefView).dress(1)
	_in_group(friend, &"players", spot.position)
	friend.hide()
	EventBus.hide_entered.emit(spot.id, peer_id)
	return friend

func _heads() -> Array[Node]:
	return find_children("*", "PeekingHead", true, false)

func _settle_heads() -> void:
	await process_frames()
	for head: PeekingHead in _heads():
		for i in 90:
			head._process(1.0 / 30.0)

## Sandıkta saklananın gözleri kapağın aralığındadır; aralayınca başı çıkar, nefesini tutunca eğilir, çıkınca kalmaz.
func test_eyes_peek_out_of_the_chest() -> void:
	var friend := _hide_friend(&"chest", 1.2)
	_hide_friend(&"chest", 1.2, Net.my_id())
	await _settle_heads()
	equal("sandıktan bakan baş", _heads().size(), 1)
	var head: PeekingHead = _heads()[0]
	equal("başın yeri; kendi başını kendisi görmez", head.spot_id, 33)
	var rim := 0.74
	var gap := 0.89 * sin(-HideSpot.PARTS["chest_lid"][1] as float)
	var eyes := head.global_transform * Vector3(0.0, 0.0, 0.19)
	check("gözleri aralıkta değil: %.2f" % eyes.y, eyes.y > rim - 0.06 and eyes.y < rim + gap)
	check("başı sandığın önünden taşıyor: %.2f" % eyes.z, eyes.z < 0.37)
	EventBus.hide_state_changed.emit(33, HideSpot.AJAR)
	await _settle_heads()
	check("kapağı aralayınca başı çıkmıyor", head.is_out() and head.position.y > rim)
	EventBus.hide_state_changed.emit(33, HideSpot.HOLDING)
	await _settle_heads()
	var top := head.position.y + BodyStretch.HEAD - PeekingHead.EYES
	check("nefesini tutunca başı görünüyor: %.2f" % top, top < rim)
	EventBus.hide_exited.emit(33, friend.peer_id)
	await process_frames()
	equal("çıkanın yerinde kalan baş", _heads().size(), 0)

## Perdedeki başını dışarı uzatır, uyanık sahip yaklaşınca içeri çeker. Dolaptakinin kendi gövdesi görünür.
func test_a_head_pokes_out_of_the_curtain() -> void:
	var friend := _hide_friend(&"curtain", 1.7)
	_hide_friend(&"wardrobe", 1.7, 5)
	var castle_owner := Beast.new()
	castle_owner.state = EventBus.OwnerState.SLEEPING
	_in_group(castle_owner, &"castle_owner", Vector3(14, 0, 1))
	await _settle_heads()
	equal("perdeden bakan baş", _heads().size(), 1)
	var head: PeekingHead = _heads()[0]
	check("başı perdenin önünde değil", head.visible and head.is_out())
	near("başı kendi boyunda değil", head.position.y, 1.7 - BodyTuning.EYE_BELOW_TOP, 0.02)
	check("şapkası yok", head.find_children("*hat_bowler*", "MeshInstance3D", true, false).size() == 1)
	EventBus.talking_changed.emit(3, true)
	await _settle_heads()
	check("konuşurken çizgileri çıkmıyor", (head.find_children("*", "VoiceLines", true, false)[0] as VoiceLines).talking)
	EventBus.hide_exited.emit(33, friend.peer_id)
	EventBus.hide_entered.emit(33, friend.peer_id)
	await _settle_heads()
	head = _heads()[0]
	var lines: VoiceLines = head.find_children("*", "VoiceLines", true, false)[0]
	check("konuşurken saklanan susmuş görünüyor", lines.talking)
	castle_owner.state = EventBus.OwnerState.SEARCHING
	await _settle_heads()
	check("uyanık sahibin burnunun dibinde bakıyor", not head.visible and not lines.talking)
	castle_owner.position.x = 40.0
	await _settle_heads()
	check("sahip gidince yeniden bakmıyor", head.visible and head.is_out())
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 2)
	await process_frames()
	equal("yeni günde kalan baş", _heads().size(), 0)

## Çalınan eşyanın yerinde izi ve alanın renginde kart kalır; eşya sonra nereden alınırsa alınsın yenisi çıkmaz.
func test_a_stolen_thing_leaves_a_trace_and_a_card() -> void:
	var thief := Player.new()
	var view: ThiefView = _with_view(thief, "thief_view")
	view.dress(3)
	_in_group(thief, &"players")
	for tag: StringName in [&"crown", &"painting_portrait"]:
		var marker := LevelMarker.new()
		marker.id = 40 + tag.length()
		marker.tag = tag
		_in_group(marker, LevelMarker.GROUPS[LevelMarker.Kind.LOOT], Vector3(0, 2, 0))
		EventBus.item_picked_up.emit(marker.id + 2, thief.peer_id)
		check("%s dururken izi çıktı" % tag, not marker.has_node(^"StolenSpot"))
		for again in 2:
			EventBus.item_picked_up.emit(marker.id + 1, thief.peer_id)
		var spots := marker.find_children("*", "StolenSpot", true, false)
		equal("%s yerinde kalan iz" % tag, spots.size(), 1)
		var walled := StolenSpot.WALLED.has(tag)
		var trace: Decal = spots[0].find_children("*", "Decal", true, false)[0]
		check("%s izi yanlış yüzeyde" % tag, trace.global_basis.y.dot(Vector3.BACK if walled else Vector3.UP) > 0.99)
		var card: MeshInstance3D = spots[0].find_children("*", "MeshInstance3D", true, false)[0]
		var colors: PackedColorArray = card.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		check("%s yerindeki kart hırsızın renginde değil" % tag, Array(colors).any(func(c: Color) -> bool: return c.is_equal_approx(view.color)))
		(spots[0] as StolenSpot)._process(StolenSpot.SETTLE)
		check("%s yerindeki kart küçücük kaldı" % tag, card.scale.x >= 1.0)

func test_a_bubble_grows_on_the_sleepers_nose() -> void:
	var castle_owner := Beast.new()
	_with_view(castle_owner, "owner_view")
	_in_group(castle_owner, &"castle_owner")
	var cat := Cat.new()
	cat.add_child((load("res://animation/cat_view.tscn") as PackedScene).instantiate())
	_in_group(cat, &"cats", Vector3(5, 0, 0))
	for sleeper: Node3D in [castle_owner, cat]:
		var say := func(asleep: bool) -> void:
			if sleeper == cat:
				EventBus.cat_state_changed.emit(cat.cat_id, EventBus.CatState.SLEEPING if asleep else EventBus.CatState.STIRRING)
			else:
				EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING if asleep else EventBus.OwnerState.SEARCHING)
		var name_it := "kedinin" if sleeper == cat else "sahibin"
		say.call(true)
		await process_frames()
		var bubble: SleepBubble = sleeper.find_children("*", "SleepBubble", true, false)[0]
		check("uyuyan %s burnunda balon yok" % name_it, bubble.visible)
		check("%s balonu yüzünde değil: %s" % [name_it, bubble.global_position], bubble.global_position.distance_to(sleeper.global_position) < 2.2)
		say.call(false)
		await process_frames()
		check("%s balonu uyanınca patlamadı" % name_it, not bubble.visible)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	var bubbles := castle_owner.find_children("*", "SleepBubble", true, false)
	equal("yeniden uyuyunca balon", bubbles.size(), 1)
	EventBus.noise_meter_changed.emit(Tuning.METER_MAX * 0.5)
	near("gürültü balona yansımıyor", (bubbles[0] as SleepBubble).alarm, 0.5, 0.001)

## Her çıkışta yeniden kurulan mesh ve malzeme gölgelendiricisini de yeniden derletir, oyun bir an takılır.
func test_repeated_effects_share_their_parts() -> void:
	var loot := _in_group(Loot.new(), LootGlints.GROUP)
	for act: Callable in [
		func() -> void: EventBus.item_dropped.emit(9, Vector3.ZERO),
		func() -> void: EventBus.noise_made.emit(Vector3.ZERO, 2.0, EventBus.NoiseKind.ITEM, 0),
		func() -> void: WaterSplash.burst(effects, Vector3.ZERO, 1.0),
		func() -> void: Breakage.item(effects, loot),
	]:
		_clear()
		act.call()
		var first := _bursts()
		act.call()
		var second := _bursts().slice(first.size())
		check("efekt çıkmadı", first.size() > 0 and first.size() == second.size())
		for i in first.size():
			check("mesh yeniden kuruldu", first[i].draw_pass_1 == second[i].draw_pass_1)
			check("hareket yeniden kuruldu", first[i].process_material == second[i].process_material)
			check("boya yeniden kuruldu", first[i].material_override == second[i].material_override)
	for mood: MoodSign.Mood in [MoodSign.Mood.CURIOUS, MoodSign.Mood.ANGRY]:
		var paints: Array[Material] = []
		for i in 2:
			var mark := MoodSign.new()
			mark.mood = mood
			effects.add_child(mark)
			paints.append(mark._symbol.material_override)
			mark.free()
		check("işaretin boyası yeniden kuruldu", paints[0] == paints[1])

## Silinmeyen parçacıklar uzun bir gecede yüzlerce düğüm ederdi.
func test_repeated_effects_leave_nothing_behind() -> void:
	_clear()
	Particles.burst(effects, Vector3.ZERO, 3, 0.3, Particles.star_mesh(0.1), Color.WHITE, 1.0)
	Particles.puff(effects, Vector3.ZERO, 3, 0.2, Color.WHITE, 1.0)
	Particles.flash(effects, Vector3.ZERO, 0.2, Color.WHITE)
	Particles.streaks(effects, Vector3.ZERO, 3, 0.2, 0.1, Vector3.FORWARD, Color.WHITE)
	equal("çıkan parçacıklar", _bursts().size(), 5)
	await get_tree().create_timer(1.4).timeout
	await process_frames()
	equal("ömrü bitince kalan parçacıklar", _bursts().size(), 0)

func test_rehearsal_leaves_the_stage() -> void:
	var rehearsal := effects.find_children("*", "EffectRehearsal", true, false)[0] as EffectRehearsal
	await process_frames()
	check("prova oynamadı", rehearsal.get_child_count() > 10)
	await get_tree().create_timer(EffectRehearsal.TIME + 0.2).timeout
	await process_frames()
	check("prova sahnede kaldı", not is_instance_valid(rehearsal))

func _emoting(peer_id: int, emote: StringName, seconds: float) -> int:
	var show := EmoteEffects.new()
	add_child(show)
	show.set_process(false)
	EventBus.player_emoted.emit(peer_id, emote)
	for i in roundi(seconds * 20.0):
		show._process(0.05)
	var shown := show.find_children("*", "GPUParticles3D", true, false).size()
	show.free()
	EventBus.player_emoted.emit(peer_id, &"")
	return shown

func test_moves_come_with_their_effects() -> void:
	var friend: Node3D = (load("res://animation/thief_player.tscn") as PackedScene).instantiate()
	friend.set(&"peer_id", 7)
	add_child(friend)
	await frames(2)
	check("tavuktan tüy uçmuyor", _emoting(7, &"chicken", 1.0) > 0)
	check("tavuk bırakılmadan susuyor", _emoting(7, &"chicken", 5.0) > _emoting(7, &"chicken", 2.0))
	check("parmağın ucu parlamıyor", _emoting(7, &"middle_finger", 1.0) > 0)
	equal("biten hareket sürüyor", _emoting(7, &"middle_finger", 6.0), _emoting(7, &"middle_finger", 1.5))
	equal("bilinmeyen hareket", _emoting(7, &"", 1.0), 0)
	friend.set(&"peer_id", Net.my_id())
	equal("kendi elinin parıltısı gözünün önünde", _emoting(Net.my_id(), &"middle_finger", 1.0), 0)
	check("kendi tavuğunun tüyü yok", _emoting(Net.my_id(), &"chicken", 1.0) > 0)

## Efektler anlarını seslerin tablosundan okur; adı değişen ses efektini de susturur.
func test_effects_know_the_sound_cues() -> void:
	var known: Dictionary[StringName, bool] = {}
	for emote in EmoteSounds.hits:
		for hit: Array in EmoteSounds.hits[emote]:
			known[hit[1]] = true
	for cue: StringName in [&"emote/flap", &"emote/bagawk", &"emote/bass", &"emote/kick", &"emote/clap", &"emote/ting", &"emote/smack"]:
		check("%s sesi artık yok" % cue, known.has(cue))

func test_a_new_hat_arrives_in_a_puff() -> void:
	var before := Net.players
	Net.players = {7: NetPlayer.new(7, "Ada", 0)}
	var friend: Node3D = (load("res://animation/thief_player.tscn") as PackedScene).instantiate()
	friend.set(&"peer_id", 7)
	add_child(friend)
	await frames(2)
	var swaps := HatSwaps.new()
	add_child(swaps)
	EventBus.lobby_changed.emit()
	equal("şapkası değişmeyende efekt", swaps.get_child_count(), 0)
	Net.players[7].hat = 2
	EventBus.lobby_changed.emit()
	var shown := swaps.get_child_count()
	check("yeni şapkada efekt yok", shown > 0)
	for effect: Node3D in swaps.get_children():
		check("efekt başında değil: %s" % effect.global_position, absf(effect.global_position.y - Tuning.HEIGHT_BASE) < 0.4)
	EventBus.lobby_changed.emit()
	equal("aynı şapka yeniden efekt çıkarıyor", swaps.get_child_count(), shown)
	Net.players[8] = NetPlayer.new(8, "Can", 1)
	EventBus.lobby_changed.emit()
	equal("yeni gelende efekt", swaps.get_child_count(), shown)
	Net.players = before
