class_name Creatures
extends Node3D
## Şatonun canlılarını doğurur, host'ta yürütür, istemcilere gösterir. Oyun sahnesine bir tane konur
## ve yolu her makinede aynıdır, çünkü yerler RPC ile gelir. Kullanımı: ai/README.md

const CHANNEL := 4  # 0-3 net/ ve voice/ içindir
## Duruma girince her makinede çalan sesler. Bağırışlar noise_made ile, audio/ tarafından çalınır.
const STATE_SOUNDS: Dictionary[StringName, Dictionary] = {
	&"geese": { GooseFlock.State.ALERT: &"geese/hiss", GooseFlock.State.HERDED: &"geese/flap" },
	&"portrait": { Portrait.State.SUSPICIOUS: &"portrait/look" },
	&"ghost": { Ghost.State.FLEEING: &"ghost/flee" },
	&"parrot": { Parrot.State.EATING: &"parrot/content" },
	&"penguins": { PenguinFlock.State.CONFUSED: &"penguins/confused" },
	&"soldiers": { SoldierSquad.State.UNWOUND: &"soldiers/unwind" },
	&"mimic": { Mimic.State.GIGGLING: &"mimic/giggle", Mimic.State.OPENED: &"mimic/release" },
	&"dragon": { Dragon.State.STIRRING: &"dragon/stir" },
	&"guest": { Guest.State.FAINTED: &"item/hit_soft" },
}
const GESTURES: Array[StringName] = [&"look_at_point", &"pounce", &"peek", &"catch_player", &"honk", &"peck",
		&"shout", &"snatch", &"trumpet", &"roar", &"soothed", &"struck", &"slammed", &"dazed"]

## Boşsa yanındaki "Castles" düğümü kullanılır. O da yoksa setup() elle çağrılır.
@export var castles: CastleLoader

var level: Level
var thieves: ThiefWatch
var pace := PaceWatch.new()
var cats: Array[CastleCat] = []
var castle_owner: CastleOwner
var flocks: Array[Flock] = []
## Yerde duran yemler: eşya kimliği -> { kind, position }.
var baits: Dictionary[int, Dictionary] = {}
## Yalnızca soygunda düşünürler.
var active := false
## Şatonun ışıkları sönük: sahip, misafir ve tablo daha az görür.
var dark := false

var _day := 0
var _all: Array[Creature] = []
var _targets: Array[Vector4] = []  # istemci: son gelen konum ve yön
var _small_map := RID()
var _nav_ready := false
var _masked := false
var _since_send := 0.0
var _watchers: Dictionary[int, bool] = {}  # host: canlıları kurulmuş istemciler
var _cat_states: Dictionary[int, EventBus.CatState] = {}
var _obstacle_states: Dictionary[int, int] = {}
var _owner_state := EventBus.OwnerState.SLEEPING
var _strolls: Array[float] = []  # sahibin bu gece kendiliğinden kalkacağı anlar

func _ready() -> void:
	thieves = ThiefWatch.new(get_tree())
	if castles == null:
		castles = get_node_or_null(^"../Castles") as CastleLoader
	EventBus.castle_ready.connect(_on_castle_ready)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.noise_meter_changed.connect(_on_noise_meter_changed)
	EventBus.bait_placed.connect(func(id: int, kind: StringName, at: Vector3) -> void: baits[id] = { "kind": kind, "position": at })
	EventBus.item_picked_up.connect(func(id: int, peer: int) -> void:
		baits.erase(id)
		thieves.loot[id] = peer)
	EventBus.item_dropped.connect(func(id: int, _at: Vector3) -> void: thieves.loot.erase(id))
	EventBus.item_secured.connect(func(id: int, _value: int) -> void: thieves.loot.erase(id))
	EventBus.hide_entered.connect(func(spot: int, id: int) -> void: thieves.hidden[id] = spot)
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: thieves.hidden.erase(id))
	EventBus.hide_state_changed.connect(func(spot: int, state: int) -> void: thieves.spot_state[spot] = state)
	EventBus.hide_slammed.connect(_on_hide_slammed)
	EventBus.player_caught.connect(func(id: int) -> void: thieves.jailed[id] = true)
	EventBus.player_freed.connect(func(id: int) -> void: thieves.jailed.erase(id))
	EventBus.player_rejoined.connect(thieves.rename)
	EventBus.player_left.connect(thieves.remove)
	EventBus.cat_state_changed.connect(_on_cat_state_changed)
	EventBus.owner_state_changed.connect(_on_owner_state_changed)
	EventBus.obstacle_state_changed.connect(_on_obstacle_state_changed)
	EventBus.switch_changed.connect(_on_switch_changed)
	EventBus.key_pulled.connect(_on_key_pulled)
	EventBus.castle_cycle_changed.connect(_on_castle_cycle_changed)
	EventBus.noise_mask_changed.connect(func(on: bool) -> void: _masked = on)
	EventBus.owner_struck.connect(_on_owner_struck)
	EventBus.owner_sleepless.connect(func() -> void: if castle_owner: castle_owner.stay_up())
	EventBus.heist_time_changed.connect(_on_heist_time_changed)
	EventBus.guest_struck.connect(_on_guest_struck)
	EventBus.power_changed.connect(func(on: bool) -> void: dark = not on)
	multiplayer.peer_disconnected.connect(func(id: int) -> void: _watchers.erase(id))
	if castles and castles.castle and castles.is_loaded(castles.day):
		_on_castle_ready(castles.day)

func _exit_tree() -> void:
	clear()

# --- Kurulum ---

## Şatonun noktalarından canlıları doğurur. Gezinme haritası hazır olmalıdır.
func setup(castle: Level) -> void:
	clear()
	level = castle
	for marker in marked(level, &"cat"):
		var cat := CastleCat.new()
		_spawn(cat, marker)
		cats.append(cat)
	for marker in level.markers(LevelMarker.Kind.OWNER_BED).slice(0, 1):
		castle_owner = CastleOwner.new()
		_spawn(castle_owner, marker)
	_spawn_obstacles()
	_spawn_surprise(NightRules.surprise(level.night_seed, level.day))
	_strolls = NightRules.strolls(level.night_seed, level.day)
	for creature in _all:
		_targets.append(_place_of(creature))
	if _is_host():
		_prepare_navigation()
		_cat_states.clear()
		_obstacle_states.clear()
		_owner_state = EventBus.OwnerState.SLEEPING
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_watch.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER)
	_announce_states()

func _spawn_obstacles() -> void:
	for marker in level.markers(LevelMarker.Kind.HAZARD):
		var flock: Flock = null
		match marker.tag:
			GooseFlock.TAG: flock = GooseFlock.new(self, marker)
			PenguinFlock.TAG: flock = PenguinFlock.new(self, marker)
			SoldierSquad.TAG: flock = SoldierSquad.new(self, marker)
			Portrait.TAG: _spawn(Portrait.new(), marker)
			Ghost.TAG: _spawn(Ghost.new(), marker)
			Parrot.TAG: _spawn(Parrot.new(), marker)
			Mimic.TAG: _spawn(Mimic.new(), marker)
			Dragon.TAG: _spawn(Dragon.new(), marker)
		if flock:
			_spawn_flock(flock, marker)

func _spawn_flock(flock: Flock, marker: LevelMarker) -> void:
	for member in flock.hatch():
		_spawn(member, marker)
	flock.line_up()
	flocks.append(flock)

## Gecenin sürprizi bir canlıysa onu da doğurur. Her makine aynı geceyi bildiği için aynı canlıyı kurar.
func _spawn_surprise(what: StringName) -> void:
	match what:
		NightRules.GUEST:
			var room := Guest.first_stop(level)
			if room:
				_spawn(Guest.new(), room)
		NightRules.KITTENS:
			for marker in marked(level, &"cat").slice(0, 1):
				_spawn_flock(KittenLitter.new(self, marker), marker)

func clear() -> void:
	for creature in _all:
		creature.queue_free()
	_all.clear()
	_targets.clear()
	cats.clear()
	flocks.clear()
	castle_owner = null
	level = null
	baits.clear()
	_nav_ready = false
	if _small_map.is_valid():
		for region in NavigationServer3D.map_get_regions(_small_map):
			NavigationServer3D.free_rid(region)
		NavigationServer3D.free_rid(_small_map)
		_small_map = RID()

## Şatoda o etiketle konmuş engel noktaları, kimlik sırasıyla.
static func marked(castle: Level, tag: StringName) -> Array[LevelMarker]:
	return castle.tagged(LevelMarker.Kind.HAZARD, tag)

func hide_marker(spot_id: int) -> LevelMarker:
	var spots := level.markers(LevelMarker.Kind.HIDE)
	return spots[spot_id] if spot_id >= 0 and spot_id < spots.size() else null

func finish_bait(item_id: int) -> void:
	baits.erase(item_id)
	EventBus.bait_finished.emit(item_id)

func _spawn(creature: Creature, marker: LevelMarker) -> void:
	creature.name = "%s%d" % [marker.tag.to_pascal_case(), marker.id]
	add_child(creature)
	creature.setup(self, marker)
	_all.append(creature)

func _place_of(creature: Creature) -> Vector4:
	var at := creature.global_position
	return Vector4(at.x, at.y, at.z, creature.rotation.y)

## Küçükler alçak geçitlerden geçer; bu yüzden onların haritası ayrıdır. Yalnızca host yol sorar.
func _prepare_navigation() -> void:
	_nav_ready = true
	var little := _all.filter(func(c: Creature) -> bool: return c.small)
	for creature in _all:
		creature.use_navigation(level.get_world_3d().navigation_map)
	if little.is_empty():
		return
	_small_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(_small_map, false)
	NavigationServer3D.map_set_active(_small_map, true)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_transform(region, level.global_transform)
	NavigationServer3D.region_set_navigation_mesh(region,
			level.bake_navigation(CreatureTuning.SMALL_NAV_RADIUS, CreatureTuning.SMALL_NAV_HEIGHT))
	NavigationServer3D.region_set_map(region, _small_map)
	NavigationServer3D.map_force_update(_small_map)
	for creature: Creature in little:
		creature.use_navigation(_small_map)

## Host günü uyuyarak başlatır. İstemcide son bilinen durum yeniden yayılır: soygun sürerken katılana
## sinyal, gövdeler kurulmadan önce gelmiştir ve görüntüler onu kaçırmıştır.
func _announce_states() -> void:
	for cat in cats:
		cat.state = _cat_states.get(cat.cat_id, EventBus.CatState.SLEEPING)
		EventBus.cat_state_changed.emit(cat.cat_id, cat.state)
	for flock in flocks:
		flock.show_state(_obstacle_states.get(flock.obstacle_id, 0))
		if flock is SoldierSquad:
			for soldier: ToySoldier in flock.members:
				if _obstacle_states.has(soldier.member_id):
					flock.show_unwound(soldier.member_id, true)
		EventBus.obstacle_state_changed.emit(flock.obstacle_id, flock.tag, flock.state)
	for creature in _all:
		if creature is ObstacleCreature and _flock_of(creature.obstacle_id) == null:
			creature.state = _obstacle_states.get(creature.obstacle_id, 0)
			EventBus.obstacle_state_changed.emit(creature.obstacle_id, creature.tag, creature.state)
	if castle_owner:
		castle_owner.state = _owner_state
		EventBus.owner_state_changed.emit(_owner_state)

# --- Olaylar ---

func _on_castle_ready(day: int) -> void:
	if castles:
		_day = day
		setup(castles.castle)

func _on_phase_changed(phase: EventBus.Phase, _new_day: int) -> void:
	if is_deciding() and phase != EventBus.Phase.HEIST:
		for creature in _all:
			creature.let_go()
	active = phase == EventBus.Phase.HEIST
	if phase == EventBus.Phase.LOBBY:
		thieves.reset()
		baits.clear()
		if castles:  # şato baştan kuruluyor, castle_ready yenilerini doğuracak
			clear()
		if not _is_host():
			_cat_states.clear()
			_obstacle_states.clear()
			_owner_state = EventBus.OwnerState.SLEEPING

func _on_noise_made(at: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if not active or _masked or not _is_host():
		return
	for creature in _all:
		var heard := NoiseRules.perceived(loudness, creature.global_position.distance_to(at))
		if heard > 0.0:
			creature.on_noise(at, heard, kind, peer_id)

func _on_noise_meter_changed(value: float) -> void:
	if active and castle_owner and value >= Tuning.METER_MAX and _is_host():
		castle_owner.wake()

## Kalkma vakti geldiğinde zaten ayaktaysa o gezintiyi atlar.
func _on_heist_time_changed(seconds_left: int) -> void:
	if _strolls and castle_owner and is_deciding() and DayRules.heist_time(level.day) - seconds_left >= _strolls[0]:
		_strolls.pop_front()
		castle_owner.stroll()

## Gürültüsü çanla örtülse de kafasına gelen eşyayı hisseder.
func _on_owner_struck(_peer_id: int, from: Vector3) -> void:
	if castle_owner and is_deciding():
		castle_owner.on_struck(from)

func _on_guest_struck(_peer_id: int) -> void:
	if not is_deciding():
		return
	for creature in _all:
		if creature is Guest:
			creature.faint()

func _on_hide_slammed(spot_id: int, peer_id: int) -> void:
	if castle_owner and is_deciding():
		castle_owner.on_slammed(spot_id, peer_id)

func _on_cat_state_changed(cat_id: int, state: EventBus.CatState) -> void:
	_cat_states[cat_id] = state
	if not _is_host():
		for cat in cats:
			if cat.cat_id == cat_id:
				cat.state = state

func _on_owner_state_changed(state: EventBus.OwnerState) -> void:
	_owner_state = state
	if castle_owner and not _is_host():
		castle_owner.state = state

func _on_obstacle_state_changed(id: int, tag: StringName, state: int) -> void:
	if _obstacle_states.get(id, 0) != state:
		_sound_state(id, tag, state)
	_obstacle_states[id] = state
	if _is_host():
		return
	for flock in flocks:
		if flock.obstacle_id == id:
			flock.show_state(state)
			return
		if flock is SoldierSquad:
			flock.show_unwound(id, true)
	for creature in obstacle(id):
		creature.state = state

func _sound_state(id: int, tag: StringName, state: int) -> void:
	var cue: StringName = STATE_SOUNDS.get(tag, {}).get(state, &"")
	if cue.is_empty():
		return
	for creature in _all:
		if (creature is ToySoldier and creature.member_id == id) or (creature is ObstacleCreature and creature.obstacle_id == id):
			EventBus.sound_requested.emit(cue, creature.global_position)
			return

func _on_switch_changed(hazard_id: int, _tag: StringName, on: bool, switch_id: int) -> void:
	if not is_deciding():
		return
	var flock := _flock_of(hazard_id)
	if flock:
		flock.on_switch(on, switch_id)
		return
	for creature in obstacle(hazard_id):
		creature.on_switch(on, switch_id)

func _on_castle_cycle_changed(tag: StringName, on: bool) -> void:
	if not is_deciding():
		return
	for flock in flocks:
		if flock is SoldierSquad and tag == SoldierSquad.TAG:
			flock.on_music(on)
	for creature in _all:
		if creature is Dragon and tag == Dragon.TAG:
			creature.on_snore(on)

func _on_key_pulled(obstacle_id: int, member_id: int) -> void:
	var flock := _flock_of(obstacle_id)
	if is_deciding() and flock is SoldierSquad:
		flock.pull_key(member_id)

func _flock_of(id: int) -> Flock:
	for flock in flocks:
		if flock.obstacle_id == id:
			return flock
	return null

## O engelin gövdeleri: sürüde hepsi, ötekilerde bir tane.
func obstacle(id: int) -> Array[ObstacleCreature]:
	var found: Array[ObstacleCreature] = []
	found.assign(_all.filter(func(c: Creature) -> bool: return c is ObstacleCreature and c.obstacle_id == id))
	return found

# --- Yürütme ve eşitleme ---

func _physics_process(delta: float) -> void:
	if _all.is_empty():
		return
	if not _is_host():
		_follow_host(delta)
		return
	if active:
		tick(delta)
	_since_send += delta
	if _since_send >= 1.0 / CreatureTuning.SEND_RATE - 0.001:
		_since_send = 0.0
		if _watchers:
			var places := _pack_places()
			for id in _watchers:
				_places.rpc_id(id, _day, places)

## Bir adım. Testler zamanı beklemeden bununla ilerletir.
func tick(delta: float) -> void:
	if not _nav_ready:
		_prepare_navigation()
	pace.measure(thieves.loose(), delta)
	for flock in flocks:
		flock.think(delta)
	for creature in _all:
		if active:  # biri günü bitirdiyse ötekiler durur
			creature.think(delta)

## Host: görüntüdeki anlık hareketi her makinede oynatır.
func gesture(creature: Creature, what: StringName, args: Array = []) -> void:
	_play(creature, what, args)
	for id in _watchers:
		_gesture.rpc_id(id, _all.find(creature), what, args)

func _play(creature: Creature, what: StringName, args: Array) -> void:
	match what:
		&"catch_player":
			var body := thieves.body_of(args[0])
			if body == null:
				return
			args = [body]
		&"soothed":
			EventBus.sound_requested.emit(&"dragon/soothed", creature.global_position)
		&"struck":
			EventBus.sound_requested.emit(&"owner/bonk", creature.global_position)
		&"slammed":
			EventBus.sound_requested.emit(&"owner/bonk", creature.global_position)
			EventBus.owner_dazed.emit(CreatureTuning.OWNER_SLAM_DAZE)
		&"dazed":
			EventBus.owner_dazed.emit(args[0])
	creature.play(what, args)

## İstemci canlılarını kurdu; daha önce gönderilen yer, sahnesi olmayan makinede hata verirdi.
@rpc("any_peer", "call_remote", "reliable")
func _watch() -> void:
	if not _is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	_watchers[id] = true
	if castle_owner and castle_owner.daze_left() > 0.0:
		_gesture.rpc_id(id, _all.find(castle_owner), &"dazed", [castle_owner.daze_left()])

@rpc("authority", "call_remote", "reliable")
func _gesture(index: int, what: StringName, args: Array) -> void:
	if what in GESTURES and index >= 0 and index < _all.size():
		_play(_all[index], what, args)

func _pack_places() -> PackedFloat32Array:
	var data := PackedFloat32Array()
	for creature in _all:
		var at := creature.global_position
		data.append_array([at.x, at.y, at.z, creature.rotation.y])
	return data

@rpc("authority", "call_remote", "unreliable_ordered", CHANNEL)
func _places(day: int, data: PackedFloat32Array) -> void:
	if day != _day or data.size() != _all.size() * 4:
		return  # başka günün şatosu
	for i in _all.size():
		_targets[i] = Vector4(data[i * 4], data[i * 4 + 1], data[i * 4 + 2], data[i * 4 + 3])

func _follow_host(delta: float) -> void:
	for i in _all.size():
		var creature := _all[i]
		var to := Vector3(_targets[i].x, _targets[i].y, _targets[i].z)
		var weight := 1.0 - exp(-CreatureTuning.SMOOTHING * delta)
		if creature.global_position.distance_to(to) > CreatureTuning.SNAP_DISTANCE:
			weight = 1.0
		creature.global_position = creature.global_position.lerp(to, weight)
		creature.rotation.y = lerp_angle(creature.rotation.y, _targets[i].w, weight)

## Host ve soygun sürüyor: karar verilebilir.
func is_deciding() -> bool:
	return active and _is_host()

func _is_host() -> bool:
	return not multiplayer.has_multiplayer_peer() or multiplayer.is_server()
