class_name WorldEffects
extends Node3D
## Oyundaki olayların görüntüsü. Yalnızca EventBus dinler; hiçbir şeye karar vermez.
## Oyun sahnesine bir tane konur, her makinede çalışır.

const BUMP := 1.2        # bu şiddetten gürültülü düşen eşya yıldız da çıkarır
const HEAD_GAP := 0.25   # işaret başın bu kadar üstünde
const DUST := Color(0.80, 0.74, 0.66, 0.42)
const HEAVY := 2.8       # m, bu boy ve üstünün adımı yerden toz kaldırır
const FALL := 0.9        # m, bundan yüksekten inenin ayağının altından toz kalkar
const GLASS_BROKEN := 2  # interact/glass_case.gd
const FLASH := Color("fff2b0")
const LAUGH_AFTER := 0.45   # sn, şakayı yapan bu kadar sonra güler (animation/thief_view.gd)
const GIANT_STEP := 0.013   # m, devin her metresi için yanındakinin ekranı bu kadar sarsılır
const STEP_REACH := 14.0    # m
## Şato sahibinin adımı da sarsar: yürürken belli belirsiz, koşarken gümbür gümbür. Saklanan önünden geçtiğini,
## kaçan ensesinde olduğunu böyle de anlar.
const OWNER_PACE := Vector2(1.5, 6.0)      # m/sn, en hafif ve en sert adımın hızı
const OWNER_STEP := Vector2(0.009, 0.032)  # m, dibindekinin ekranı bu kadar kayar
const OWNER_REACH := 9.0                   # m

## Boy hortumları: [veren, alan] -> hortum.
var hoses: Dictionary[Vector2i, HeightHose] = {}
var rings := NoiseRings.new()
var mouths := MouthEffects.new()
var peek := PeekView.new()
var shake := CameraShake.new()
var trails := ThrowTrails.new()
var dizzy := DizzyView.new()
var sack := SackView.new()

var _signs: Dictionary[Node3D, MoodSign] = {}
## Kendine özgü görüntüsü takılmış canlılar.
var _dressed: Dictionary[Node3D, bool] = {}
## Havadaki oyuncunun (peer_id) çıktığı en yüksek nokta.
var _falls: Dictionary[int, float] = {}

func _ready() -> void:
	add_child(rings)
	add_child(mouths)
	add_child(LootGlints.new())
	add_child(LidEffects.new())
	add_child(HiddenFriends.new())
	add_child(BodyFade.new())
	add_child(Bounties.new())
	add_child(EmoteEffects.new())
	add_child(HatSwaps.new())
	add_child(peek)
	add_child(shake)
	add_child(trails)
	add_child(dizzy)
	add_child(sack)
	add_child(EffectRehearsal.new())
	EventBus.noise_made.connect(_on_noise)
	EventBus.height_flow_started.connect(_on_flow_started)
	EventBus.height_flow_stopped.connect(_on_flow_stopped)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.item_dropped.connect(_on_item_dropped)
	EventBus.item_broken.connect(_on_item_broken)
	EventBus.cat_state_changed.connect(_on_cat_state)
	EventBus.owner_state_changed.connect(_on_owner_state)
	EventBus.obstacle_state_changed.connect(_on_obstacle_state)
	EventBus.owner_dazed.connect(_on_owner_dazed)
	EventBus.humming_changed.connect(_on_humming)
	EventBus.talking_changed.connect(_on_talking)
	EventBus.player_caught.connect(_on_player_caught)
	EventBus.player_freed.connect(_on_player_freed)
	EventBus.player_stunned.connect(_on_player_stunned)
	EventBus.player_shoved.connect(_on_player_shoved)
	EventBus.player_left.connect(_on_player_left)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _drop_hoses())
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _drop_hoses())

## İnişi her makine kendisi görür: ağdan yalnızca adım sesi gelir, düşüşün boyu gelmez.
func _physics_process(_delta: float) -> void:
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		if not who.has_method(&"is_grounded"):
			continue
		var id: int = who.get(&"peer_id")
		var at := who.global_position
		if not who.call(&"is_grounded"):
			_falls[id] = maxf(_falls.get(id, at.y), at.y)
		elif _falls.has(id):
			var drop := _falls[id] - at.y
			_falls.erase(id)
			if drop > FALL and _surface_over(at) == -INF:
				Particles.puff(self, at + Vector3.UP * 0.06, 12, snappedf(clampf(0.3 + drop * 0.12, 0.4, 1.0), 0.2), DUST, 2.0)

func body(peer_id: int) -> Node3D:
	for node in get_tree().get_nodes_in_group(&"players"):
		if node.get(&"peer_id") == peer_id:
			return node
	return null

func _on_noise(at: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if kind == EventBus.NoiseKind.VOICE:
		return
	var surface := _surface_over(at)
	var wet := surface > -INF
	if wet:
		at.y = surface
	rings.show_noise(at, loudness)
	match kind:
		EventBus.NoiseKind.STEP:
			var who := body(peer_id)
			if wet:
				WaterSplash.burst(self, at, loudness)
			elif who and _height(who) >= HEAVY:
				var tall := roundf(_height(who))
				Particles.puff(self, at + Vector3.UP * 0.05, 10, tall * 0.28, DUST, tall * 0.45)
				# Dev kendi adımıyla sallanıp durmaz, yanındakiler sallanır.
				if peer_id != Net.my_id():
					shake.at(at, GIANT_STEP * tall, STEP_REACH)
		EventBus.NoiseKind.ITEM:
			if wet:
				WaterSplash.burst(self, at, loudness)
				return
			if loudness >= BUMP:
				Particles.burst(self, at, 7, 0.6, Particles.star_mesh(0.11), Color("ffe27a"), 2.6, 3.0)
			Particles.puff(self, at, 7, 0.45, DUST, 1.0)
		EventBus.NoiseKind.OBSTACLE:
			# Oyuncunun kimliğiyle gelen engel gürültüsü siste öksürmektir.
			var who := body(peer_id) if peer_id else null
			if who:
				mouths.cough(who)

## Noktanın üstündeki suyun yüzeyi; orada su yoksa -INF.
func _surface_over(at: Vector3) -> float:
	var air := get_tree().get_first_node_in_group(CastleAtmosphere.GROUP) as CastleAtmosphere
	return air.zones.surface_over(at) if air and air.zones else -INF

func _on_flow_started(giver_id: int, receiver_id: int) -> void:
	_on_flow_stopped(giver_id, receiver_id, EventBus.HeightStop.RELEASED)
	var giver := body(giver_id)
	var receiver := body(receiver_id)
	if giver == null or receiver == null:
		return
	var hose := HeightHose.between(giver, receiver)
	hoses[Vector2i(giver_id, receiver_id)] = hose
	add_child(hose)

func _on_flow_stopped(giver_id: int, receiver_id: int, _reason: EventBus.HeightStop) -> void:
	var key := Vector2i(giver_id, receiver_id)
	if hoses.has(key):
		hoses[key].stop()
		hoses.erase(key)

func _on_item_picked_up(item_id: int, peer_id: int) -> void:
	var who := body(peer_id)
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.LOOT]):
		if who and marker.id + ItemWorld.SOURCES[&"level_loot"] == item_id:
			var thief := view_of(who) as ThiefView
			StolenSpot.leave(marker, thief.color if thief else ThiefView.COLORS[0])
	if who:
		Particles.burst(self, who.global_position + Vector3.UP * _height(who) * 0.6, 6, 0.5, Particles.star_mesh(0.07), Color("ffe27a"), 1.6, 1.0)

func _on_item_dropped(_item_id: int, at: Vector3) -> void:
	if _surface_over(at) == -INF:
		Particles.puff(self, at, 5, 0.35, DUST, 0.8)

func _on_item_broken(item_id: int, _value: int) -> void:
	for item: Node3D in get_tree().get_nodes_in_group(LootGlints.GROUP):
		if item.get(&"item_id") == item_id:
			Breakage.item(self, item)

## Kendi ağzından çıkan önünü kapatırdı; yalnızca arkadaşlarınki görünür.
func _on_talking(peer_id: int, on: bool) -> void:
	var who := body(peer_id)
	if who and view_of(who) and peer_id != Net.my_id():
		VoiceLines.of(_head(who), who).talking = on

func _on_humming(peer_id: int, on: bool) -> void:
	var who := body(peer_id)
	if who:
		mouths.hum(who, on)

func _on_cat_state(cat_id: int, state: EventBus.CatState) -> void:
	for cat in get_tree().get_nodes_in_group(&"cats"):
		if cat.get(&"cat_id") == cat_id:
			if state == EventBus.CatState.SLEEPING:
				for view in cat.find_children("*", "CatView", true, false):
					SleepBubble.on_cat(view)
			set_mood(cat, {
				EventBus.CatState.SLEEPING: MoodSign.Mood.SLEEP,
				EventBus.CatState.STIRRING: MoodSign.Mood.CURIOUS,
				EventBus.CatState.CHASING: MoodSign.Mood.ANGRY,
				EventBus.CatState.SCARED: MoodSign.Mood.SCARED,
				EventBus.CatState.DRINKING: MoodSign.Mood.HAPPY,
			}[state])

func _on_owner_state(state: EventBus.OwnerState) -> void:
	var castle_owner := get_tree().get_first_node_in_group(&"castle_owner") as Node3D
	if castle_owner:
		if state == EventBus.OwnerState.SLEEPING and view_of(castle_owner):
			SleepBubble.on_owner(view_of(castle_owner))
		elif view_of(castle_owner):
			OwnerLantern.tend(view_of(castle_owner))
		if state == EventBus.OwnerState.CHASING:
			ChaseDust.behind(castle_owner)
		_feel_steps(castle_owner)
		set_mood(castle_owner, {
			EventBus.OwnerState.SLEEPING: MoodSign.Mood.SLEEP,
			EventBus.OwnerState.SEARCHING: MoodSign.Mood.CURIOUS,
			EventBus.OwnerState.CHASING: MoodSign.Mood.ANGRY,
			EventBus.OwnerState.RETURNING: MoodSign.Mood.NONE,
		}[state], 0.5)

func _feel_steps(castle_owner: Node3D) -> void:
	var view := view_of(castle_owner)
	if view and not view.foot_down.is_connected(_on_owner_step):
		view.foot_down.connect(_on_owner_step.bind(view))

func _on_owner_step(_side: int, at: Vector3, view: HumanView) -> void:
	var haste := clampf(inverse_lerp(OWNER_PACE.x, OWNER_PACE.y, view.motion.velocity.length()), 0.0, 1.0)
	shake.at(at, lerpf(OWNER_STEP.x, OWNER_STEP.y, haste), OWNER_REACH)

## Her makinede gelir; sahibi sersemletmeyen eşyada gelmez. Kalkınca bir öncekinden hızlı ve öfkelidir.
func _on_owner_dazed(seconds: float) -> void:
	var castle_owner := get_tree().get_first_node_in_group(&"castle_owner") as Node3D
	if castle_owner == null:
		return
	var stars := daze(castle_owner, seconds)
	stars.add_chicks()
	OwnerRage.of(_head(castle_owner)).grow(seconds)
	if _signs.has(castle_owner):
		_signs[castle_owner].yield_to(stars)

## Sersemleyen kendi ekranında başka bir görüntü görür, başındaki yıldızları ötekiler görür.
func _on_player_stunned(peer_id: int, by_peer_id: int, seconds: float) -> void:
	_laugh_soon(by_peer_id)
	var who := body(peer_id)
	if peer_id == Net.my_id():
		dizzy.daze(seconds)
		shake.kick(CameraShake.MOST)
	elif who:
		daze(who, seconds)

## Tozu ve halkayı itişin gürültüsü çıkarır; burada hız çizgileri ve savrulanın izi kalır.
func _on_player_shoved(peer_id: int, by_peer_id: int, velocity: Vector3) -> void:
	var who := body(peer_id)
	if who == null or velocity.is_zero_approx():
		return
	_laugh_soon(by_peer_id)
	var force := clampf(velocity.length() / InteractTuning.SHOVE_SPEED, 0.4, 2.0)
	if peer_id == Net.my_id():
		shake.kick(CameraShake.MOST * 0.5 * force)
	var tall := _height(who)
	var way := velocity.normalized()
	Particles.streaks(self, who.global_position + Vector3.UP * tall * 0.55 - way * 0.4, 10, snappedf(0.7 * force, 0.1), snappedf(maxf(tall * 0.25, 0.3), 0.1), way, Color(1, 1, 1, 0.8))
	trails.follow(who, tall * 0.35, tall * 0.5, ThrowTrails.FLING)

## Şakayı yapanın başından "HA HA" yükselir; gövdesini `animation/` güldürür. Eşya kendi başına düştüyse 0 gelir.
func _laugh_soon(peer_id: int) -> void:
	if peer_id != Net.my_id():
		get_tree().create_timer(LAUGH_AFTER).timeout.connect(_laugh.bind(peer_id))

## O arada kendisi de sersemleyen gülmez.
func _laugh(peer_id: int) -> void:
	var who := body(peer_id)
	if who == null or who.has_node(^"Laugh") or who.find_children("*", "DizzyStars", true, false):
		return
	MoodSign.laugh(who, Vector3.UP * (_height(who) + HEAD_GAP), _height(who))

## Çarpma anının parlaması ve `time` saniye başında dönen yıldızlar.
func daze(who: Node3D, time: float) -> DizzyStars:
	var head := _head(who)
	var above := _sign_height(who) if head == who else DizzyStars.ABOVE
	Particles.flash(self, head.global_position + Vector3.UP * above * 0.6 * head.global_basis.get_scale().y, 0.5, FLASH)
	return DizzyStars.spin(head, time, above)

## Kafasının bağlantı noktası; insan görüntüsü olmayanda gövdenin kendisi.
func _head(who: Node3D) -> Node3D:
	var view := view_of(who)
	return view.bone_socket(&"Head") if view else who

static func view_of(who: Node3D) -> HumanView:
	for view in who.get_children():
		if view is HumanView:
			return view
	return null

func _on_obstacle_state(obstacle_id: int, tag: StringName, state: int) -> void:
	if tag == &"glass" and state == GLASS_BROKEN:
		for marker: Node3D in get_tree().get_nodes_in_group(HazardZones.GROUP):
			if marker.get(&"id") == obstacle_id:
				Breakage.glass(self, marker)
	if not ObstacleMoods.MOODS.has(tag):
		return
	for creature: Node3D in get_tree().get_nodes_in_group(&"obstacles"):
		_dress(creature)
		# Anahtarı çekilen asker kendi üye kimliğiyle bildirilir ve sürüsünden ayrılır.
		var alone: bool = creature.get(&"member_id") == obstacle_id
		if creature.get(&"tag") == tag and (alone or creature.get(&"obstacle_id") == obstacle_id and not creature.get(&"unwound")):
			set_mood(creature, ObstacleMoods.mood_of(tag, state), ObstacleMoods.size_of(tag))

func _dress(creature: Node3D) -> void:
	if _dressed.has(creature):
		return
	_dressed[creature] = true
	creature.tree_exiting.connect(func() -> void: _dressed.erase(creature))
	match creature.get(&"tag"):
		&"dragon": DragonBreath.attach(creature)
		&"ghost": GhostGlow.attach(creature)

## Canlının başının üstüne işaret koyar. Yüksekliği `sign_height` alanından, yoksa görünen boyundan alır.
func set_mood(who: Node3D, mood: MoodSign.Mood, size := 0.38) -> void:
	if not _signs.has(who):
		var mark := MoodSign.new()
		mark.size = size
		mark.position.y = _sign_height(who) + HEAD_GAP
		who.add_child(mark)
		_signs[who] = mark
		who.tree_exiting.connect(func() -> void: _signs.erase(who))
	_signs[who].mood = mood

## Yakalanan o anda zindana taşınır; kendisi çuvalın içini, ötekiler sahibin ellerinde tepinen çuvalı görür.
## Oyuna dönen tutsak yeniden yakalanmış sayılır; o sırada sahip uyuyorsa ortada görülecek bir şey yoktur.
func _on_player_caught(peer_id: int) -> void:
	if peer_id == Net.my_id():
		sack.pull_over()
		return
	var castle_owner := get_tree().get_first_node_in_group(&"castle_owner") as Node3D
	if castle_owner == null or castle_owner.get(&"state") == EventBus.OwnerState.SLEEPING:
		return
	Particles.burst(self, castle_owner.global_transform * Vector3(0, 1.1, -0.8), 10, 0.9, Particles.star_mesh(0.14), Color("ff5a4a"), 3.0, 3.0)
	var who := body(peer_id)
	var thief := view_of(who) as ThiefView if who else null
	var holder := view_of(castle_owner)
	if thief and holder:
		var bag := BaggedThief.lift(self, holder, thief, _height(who))
		if _signs.has(castle_owner):
			_signs[castle_owner].yield_to(bag)

func _on_player_freed(peer_id: int) -> void:
	var who := body(peer_id)
	if who:
		Particles.burst(self, who.global_position + Vector3.UP * _height(who), 12, 0.9, Particles.star_mesh(0.11), Color("8affa0"), 3.0, 3.0)

func _on_player_left(peer_id: int) -> void:
	for key: Vector2i in hoses.keys():
		if peer_id in [key.x, key.y]:
			_on_flow_stopped(key.x, key.y, EventBus.HeightStop.UNAVAILABLE)

func _drop_hoses() -> void:
	for key: Vector2i in hoses.keys():
		_on_flow_stopped(key.x, key.y, EventBus.HeightStop.UNAVAILABLE)

func _height(who: Node3D) -> float:
	return who.get(&"body_height") if &"body_height" in who else Tuning.HEIGHT_BASE

func _sign_height(who: Node3D) -> float:
	return who.get(&"sign_height") if &"sign_height" in who else _visible_top(who)

func _visible_top(who: Node3D) -> float:
	var top := 0.4
	for mesh: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		var box := who.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		top = maxf(top, box.end.y)
	return top
