class_name HeistStage
extends Node3D
## Testler için küçük bir soygun: şato, boy defteri, etkileşim ve oyuncular. Eşyalar adlarıyla değil
## özellikleriyle aranır ki seviye planı değişince testler kırılmasın.

const CASTLE := "res://levels/castles/castle_01.tscn"
const HIDEOUT := "res://levels/castles/hideout.tscn"
const PLAIN := preload("res://player/player.tscn")
const THIEF := preload("res://animation/thief_player.tscn")   ## oyundaki gibi, hareketli modeliyle

var interaction := Interaction.new()
var transfer := HeightTransfer.new()
var level: Level
var log: Array = []
var castles: CastleLoader
var spawner: NetPlayerSpawner
var path := CASTLE
var save_path := ""      ## verilirse oyun üsten, gerçek kasa ve kurallarla yürür
var rules: GameDirector
var cards := CardTable.new()
var treasures: Dictionary[StringName, Vector3] = {}   ## her şatoya konacak özel eşyalar, plandakilerden ayrı

func _init() -> void:
	interaction.name = "Interaction"
	transfer.name = "HeightTransfer"
	cards.name = "CardTable"

## Kendi şatosunu kurmaz, açık olan asıl oyunu kullanır. Sahneye eklenmeden önce çağrılır.
func adopt(world: GameWorld) -> void:
	transfer.free()
	interaction.free()
	cards.free()
	interaction = world.get_node(^"Interaction")
	level = world.castles.castle

func _ready() -> void:
	EventBus.castle_ready.connect(_put_treasures)   # Interaction'dan önce duyar
	if level == null:
		add_child(transfer)
		add_child(cards)
		add_child(interaction)
	for name: StringName in [&"item_picked_up", &"item_dropped", &"item_secured", &"item_broken", &"bait_placed",
			&"hide_entered", &"hide_exited", &"player_freed", &"inventory_changed", &"noise_made",
			&"interact_target_changed", &"interact_progress_changed"]:
		EventBus.connect(name, _record.bind(name))

func _record(...args: Array) -> void:
	log.append([args.pop_back(), args])

## Ağ denemesinde gövdeleri NetPlayerSpawner açar, şatoyu CastleLoader kurar; ikisi de burada durur.
func go_online(is_host: bool) -> void:
	if not is_host:  # oyunda sahne odaya girince kurulur, masa kendini o zaman ister
		EventBus.session_started.connect(func() -> void: cards.ask(&"look"))
	castles = CastleLoader.new()
	castles.name = "Castles"
	castles.scene_for_day = func(_day: int) -> String: return path
	castles.hideout_scene = HIDEOUT if save_path else ""
	castles.loaded.connect(func(_day: int) -> void: level = castles.castle)
	add_child(castles)
	spawner = NetPlayerSpawner.new()
	spawner.name = "Players"
	spawner.player_scene = THIEF
	for i in Tuning.MAX_PLAYERS:
		var point := Marker3D.new()
		point.position = Vector3(12.0 + (i % 2) * 8.0, 0.0, 31.5 + i)
		spawner.add_child(point)
	add_child(spawner)
	if save_path:
		treasures = { &"invitation": Vector3(12.0, 0.6, 31.0), &"pirate_map": Vector3(20.0, 0.6, 31.0) }
		rules = GameDirector.new()
		rules.name = "Rules"
		rules.save_path = save_path
		rules.castles = castles
		add_child(rules)
	elif is_host:
		EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	while is_host and level == null:
		await get_tree().process_frame

func open(scene := CASTLE, day := 1) -> void:
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, day)
	await _build(scene, day)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, day)
	await steps(2)

## Soygundan dönen ekip gibi: kasanın haberi üs kurulmadan önce gelir.
func open_hideout(state: Dictionary) -> void:
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, state.castle)
	EventBus.hideout_changed.emit(state)
	await _build(HIDEOUT, Castles.HIDEOUT)
	await steps(2)

## Üsten şatoya, getirilen aletlerle.
func travel(state: Dictionary, scene := CASTLE, day := 1) -> void:
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, day)
	EventBus.hideout_changed.emit(state)
	await _build(scene, day)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, day)
	await steps(2)

func _build(scene: String, day: int) -> void:
	if level:
		level.free()
	level = (load(scene) as PackedScene).instantiate()
	level.day = day
	add_child(level)
	await level.wait_navigation()
	EventBus.castle_ready.emit(day)

func _put_treasures(day: int) -> void:
	var castle := castles.castle if castles else level
	for tag in treasures if day != Castles.HIDEOUT else {}:
		var marker := LevelMarker.new()
		marker.kind = LevelMarker.Kind.TREASURE
		marker.tag = tag
		marker.id = 50 + treasures.keys().find(tag)
		castle.add_child(marker)
		marker.global_position = treasures[tag]
		marker.add_to_group(LevelMarker.GROUPS[marker.kind])

func treasure(tag: StringName) -> GameItem:
	for i in interaction.items.all():
		if i.item_id == ItemWorld.SOURCES[&"level_treasure"] + 50 + treasures.keys().find(tag):
			return i
	return null

## hideout_changed'in taşıdığı; verilmeyenler yeni başlamış ekibinki.
static func hideout_state(over := {}) -> Dictionary:
	var state := { "money": 0, "upgrades": {}, "tools": [], "treasures": [], "castle": 1, "open": 1, "needs": [] }
	state.merge(over, true)
	return state

func steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

## Bir sinyalin kayda geçen alanları, sırayla.
func seen(signal_name: StringName) -> Array:
	return log.filter(func(e: Array) -> bool: return e[0] == signal_name).map(func(e: Array) -> Array: return e[1])

func player(id: int, at := Vector3(0, 0, 0), scene := PLAIN) -> PlayerBody:
	var body: PlayerBody = scene.instantiate()
	body.peer_id = id
	body.position = at
	add_child(body)
	return body

func set_height(body: PlayerBody, value: float) -> void:
	body.reset_height(value)

func find(wanted: Callable) -> GameItem:
	for i in interaction.items.all():
		if i.state == GameItem.State.RESTING and wanted.call(i):
			return i
	return null

func low_item() -> GameItem:
	return find(func(i: GameItem) -> bool: return i.value > 0 and not i.large and not i.fragile and not is_high(i))

func high_item() -> GameItem:
	return find(func(i: GameItem) -> bool: return is_high(i) and not i.large)

func large_item() -> GameItem:
	return find(func(i: GameItem) -> bool: return i.large and not is_high(i))

func fragile_item() -> GameItem:
	return find(func(i: GameItem) -> bool: return i.fragile and not i.large and not is_high(i))

func tool(tag: StringName) -> GameItem:
	return find(func(i: GameItem) -> bool: return i.tag == tag)

func bait() -> GameItem:
	return find(func(i: GameItem) -> bool: return i.is_bait())

static func is_high(i: GameItem) -> bool:
	return i.grab_point().y - Tuning.REACH_ABOVE_HEAD > Tuning.HEIGHT_BASE + 0.01

func marker_of(i: GameItem) -> LevelMarker:
	if i.item_id == ItemWorld.OWNER_KEY:
		return i.marker
	var tools: int = ItemWorld.SOURCES[&"level_tool"]
	if i.item_id >= tools:
		return level.markers(LevelMarker.Kind.TOOL)[i.item_id - tools]
	if i.is_treasure():
		return level.markers(LevelMarker.Kind.TREASURE)[i.item_id - ItemWorld.SOURCES[&"level_treasure"]]
	return level.markers(LevelMarker.Kind.LOOT)[i.item_id - ItemWorld.SOURCES[&"level_loot"]]

func key_of(i: GameItem) -> StringName:
	return StringName("item:%d" % i.item_id)

func spot(tag: StringName) -> HideSpot:
	for m in level.markers(LevelMarker.Kind.HIDE):
		if m.tag == tag:
			return interaction.hiding.spot(m.id)
	return null

## Gövdeyi, noktaya elin yetişeceği boş bir yere koyar ve ona döndürür. Yer yoksa false.
## floor_y: noktanın bulunduğu katın zemini; verilmezse noktanın yüksekliğinden bulunur.
func stand_by(body: PlayerBody, point: Vector3, near := 0.6, far := 1.3, floor_y := NAN) -> bool:
	var probe := CylinderShape3D.new()
	probe.radius = InteractRules.radius_of(body) + 0.03
	probe.height = minf(body.height, 3.7) - 0.2   # alçak odada gövde tavana kadar uzar
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = BodyTuning.LAYER_WORLD | BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_ITEM | BodyTuning.LAYER_DOOR
	query.exclude = [body.get_rid()]
	var space := get_world_3d().direct_space_state
	if is_nan(floor_y):
		floor_y = floorf(point.y / LevelLayout.STOREY) * LevelLayout.STOREY
	var ground := floor_y + LevelLayout.FLOOR_TOP
	for i in 8:
		var distance := lerpf(near, far, i / 7.0)
		for a in 24:
			var at := Vector3(point.x, ground, point.z) + Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 24.0) * distance
			query.transform.origin = at + Vector3.UP * (probe.height * 0.5 + 0.1)
			if not space.intersect_shape(query, 1).is_empty():
				continue
			interaction.move_player(body.peer_id, at)
			body.global_position = at
			body.rotation.y = atan2(at.x - point.x, at.z - point.z)
			if not InteractRules.out_of_sight(body, point) and level.room_at(at) == level.room_at(point):
				await steps(4 if body.is_multiplayer_authority() else 30)
				return true
	return false

## Vitrinleri kırılmış sayar; engelleri denemeyen testler içindekileri alabilsin.
func open_glass_cases() -> void:
	for marker in level.tagged(LevelMarker.Kind.HAZARD, &"glass"):
		interaction.set_state(StringName("glass:%d" % marker.id), GlassCase.BROKEN)

## Kasaları açılmış sayar; anahtarı denemeyen testler içindeki külçeyi alabilsin.
func open_safes() -> void:
	for marker in level.markers(LevelMarker.Kind.SAFE):
		interaction.set_state(StringName("safe:%d" % marker.id), WallSafe.OPEN)

func offer_for(body: PlayerBody, key: StringName) -> InteractOffer:
	return interaction.thing(key).offer(body)

## Yanına gidip alır; engel varsa engelin adını, yoksa &"" döndürür.
func grab(body: PlayerBody, i: GameItem) -> StringName:
	if not await stand_by(body, i.grab_point(), 0.6, 1.3, marker_of(i).floor_y):
		return &"NO_PLACE"
	var o := offer_for(body, key_of(i))
	if o == null:
		return &"NO_OFFER"
	interaction.request_interact(body.peer_id, key_of(i))
	await steps(2)
	return o.blocker

## Sağ bileği ile elindeki küçük eşyanın ona bakan yüzü arası, tutulan yükseklikte. Eşya görünmüyorsa ya da kolu
## onu tutmuyorsa sonsuz.
func hand_gap(peer_id: int) -> float:
	var i := interaction.items.active_item(peer_id)
	var view := interaction.items.view_of(peer_id)
	if i == null or view == null or not i.visible or not view.clips.is_playing(&"hold"):
		return INF
	var hand := view.global_transform * view.rig.at[HumanRig.R_HAND]
	var held := i.global_transform * Vector3(0.0, minf(i.size.y * 0.5, ThiefView.GRIP), 0.0)
	return hand.distance_to(held) - i.size.z * 0.5

func hold_check(body: PlayerBody) -> Array:
	return interaction.items.all_held(body.peer_id)
