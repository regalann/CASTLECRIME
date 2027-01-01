class_name ItemWorld
extends Node3D
## Şatodaki eşyalar ve oyuncuların envanteri. Karar host'undur; durumu her makineye kendisi taşır.
## item_picked_up, item_dropped ve item_secured host'ta yayılır, istemcilere EventRelay götürür.

## Seviye noktası grubu -> eşya numarasının başlangıcı. Numara her makinede aynıdır.
const SOURCES: Dictionary[StringName, int] = {
	&"level_loot": 1,
	&"level_treasure": 900,
	&"level_milk": 1000,
	&"level_tool": 1000,
}
const OWNER_KEY := 1900   # sahibin belindeki kasa anahtarı
const PACKED := 2000   # üsten getirilen aletler

var hub: Interaction
var _items: Dictionary[int, GameItem] = {}
var _active: Dictionary[int, int] = {}   # oyuncu -> eldeki sıra
var _zones: Array[VanLoad] = []
var _castle: Level

func _ready() -> void:
	process_priority = 100  # kamera ve gövdeler yerini aldıktan sonra
	EventBus.drop_forced.connect(_on_drop_forced)
	EventBus.bait_finished.connect(_on_bait_finished)
	EventBus.item_snatched.connect(_on_item_snatched)
	EventBus.snatch_ended.connect(_on_snatch_ended)
	EventBus.castle_heights_changed.connect(func() -> void:
		for i: GameItem in _items.values():
			i.follow_marker())
	EventBus.player_left.connect(func(id: int) -> void:
		if hub.is_host():
			drop_all(id)
		_active.erase(id))

func clear() -> void:
	for item: GameItem in _items.values():
		item.queue_free()
	_items.clear()
	_zones.clear()
	var peers := _active.keys()
	_active.clear()
	for id: int in peers:
		_announce(id)

func build() -> void:
	clear()
	for group in SOURCES:
		for marker: LevelMarker in get_tree().get_nodes_in_group(group):
			_add(SOURCES[group] + marker.id, marker)
	_castle = Obstacles.castle_of(_items.values()[0].marker) if _items else null
	_add_owner_key()
	if hub.is_host():
		for i: GameItem in _items.values():
			if i.tag in hub.stations.treasures:  # üste zaten var
				_change(i, GameItem.State.USED, 0, -1, 0, i.global_transform)
	for area: Area3D in get_tree().get_nodes_in_group(&"level_extraction"):
		var van := VanLoad.new(area)
		_zones.append(van)
		hub.add_thing(StringName("van:%d" % (_zones.size() - 1)), van)

## Kasası olan şatoda sahibin anahtarı. Sahip kurulana kadar yatağının başındadır.
func _add_owner_key() -> void:
	var bed: LevelMarker = get_tree().get_first_node_in_group(&"level_owner_bed")
	if bed and get_tree().has_group(&"level_safe"):
		var marker := LevelMarker.new()
		marker.kind = LevelMarker.Kind.TOOL
		marker.tag = OwnerKey.TAG
		marker.floor_y = bed.floor_y
		bed.add_child(marker)
		marker.position.y = InteractTuning.GRAB_HEIGHT
		_add(OWNER_KEY, marker, OwnerKey.new())

## Üsten getirilen aletler, kamyonetin yanındaki yerlerine. Noktaları ardında bırakmaz: `under` ile birlikte gider.
func add_packed(tags: Array[StringName], places: Array[Transform3D], under: Node3D) -> void:
	for i in mini(tags.size(), places.size()):
		var marker := LevelMarker.new()
		marker.kind = LevelMarker.Kind.TOOL
		marker.tag = tags[i]
		under.add_child(marker)
		marker.global_transform = places[i].translated(Vector3.UP * InteractTuning.GRAB_HEIGHT)
		_add(PACKED + i, marker)

func _add(id: int, marker: LevelMarker, handle := ItemHandle.new()) -> void:
	var item := GameItem.new()
	item.name = "Item%d" % id
	item.setup(id, marker)
	add_child(item)
	_items[id] = item
	item.impacted.connect(_on_impact.bind(item))
	item.struck.connect(_on_struck.bind(item))
	handle.item = item
	hub.add_thing(StringName("item:%d" % id), handle)

func item(id: int) -> GameItem:
	return _items.get(id)

func all() -> Array[GameItem]:
	return _items.values()

# --- Envanter ---

func held(peer_id: int, slot: int) -> GameItem:
	for i: GameItem in _items.values():
		if i.state == GameItem.State.HELD and i.holder == peer_id and i.slot == slot:
			return i
	return null

func all_held(peer_id: int) -> Array[GameItem]:
	var out: Array[GameItem] = []
	for slot in InteractTuning.POCKETS + 1:
		var i := held(peer_id, slot)
		if i:
			out.append(i)
	return out

## Üstündeki bu türden ilk eşya; yoksa null.
func carried(peer_id: int, tag: StringName) -> GameItem:
	for i in all_held(peer_id):
		if i.tag == tag:
			return i
	return null

## Eldeki sıra: büyük eşya varken hep eller.
func active_slot(peer_id: int) -> int:
	return InteractTuning.HANDS if held(peer_id, InteractTuning.HANDS) else _active.get(peer_id, 0) as int

func active_item(peer_id: int) -> GameItem:
	return held(peer_id, active_slot(peer_id))

## Yeni eşyanın gireceği yer, yoksa -1. Büyük eşya varken cebe de bir şey konmaz.
func free_slot(peer_id: int, large: bool) -> int:
	if held(peer_id, InteractTuning.HANDS):
		return -1
	if large:
		return InteractTuning.HANDS
	var first: int = _active.get(peer_id, 0)
	for i in InteractTuning.POCKETS:
		var slot := (first + i) % InteractTuning.POCKETS
		if held(peer_id, slot) == null:
			return slot
	return -1

# --- Host'un kararları ---

func take(peer_id: int, i: GameItem) -> void:
	var slot := free_slot(peer_id, i.large)
	if slot < 0:
		return
	if slot != InteractTuning.HANDS:
		_sync_active.rpc(peer_id, slot)
	_change(i, GameItem.State.HELD, peer_id, slot, i.value, i.global_transform)
	EventBus.item_picked_up.emit(i.item_id, peer_id)

func select(peer_id: int, slot: int) -> void:
	if slot >= 0 and slot < InteractTuning.POCKETS and _active.get(peer_id, 0) != slot:
		_sync_active.rpc(peer_id, slot)

## Eşyayı kırmadan, ses çıkarmadan önündeki yüzeye bırakır.
func put_down(peer_id: int, i := active_item(peer_id)) -> void:
	var body := hub.body_of(peer_id)
	if i == null or body == null:
		return
	var hand := body.global_position.y + body.body_height * InteractTuning.HAND_RATIO
	var from := InteractRules.in_front(body, hand, i.half_width())
	var mask := BodyTuning.LAYER_WORLD | BodyTuning.LAYER_ITEM
	var ground := InteractRules.surface_below(get_world_3d(), from, hand - body.global_position.y + InteractTuning.PUT_DOWN_DEPTH, mask)
	if ground != Vector3.INF:
		from.y = ground.y + 0.01
	_let_go(i, body, from, Vector3.ZERO, &"put")

func throw(peer_id: int, look: Vector3) -> void:
	var i := active_item(peer_id)
	var body := hub.body_of(peer_id)
	if i == null or body == null or not look.is_finite() or look.is_zero_approx():
		return
	# Cücenin elindeki büyük eşya yerin altından çıkmasın.
	var hand := body.global_position.y + maxf(body.eye_height() - 0.2 - i.size.y * 0.5, 0.05)
	var from := InteractRules.in_front(body, hand, i.half_width())
	var speed := InteractRules.throw_velocity(look, i.mass) + Vector3(body.velocity.x, 0.0, body.velocity.z)
	_let_go(i, body, from, speed, &"throw")
	i.aim_at_creatures(peer_id, body.global_position)
	var touched := i.touching(body)
	if touched:
		_on_struck(touched, speed.length(), i)

## Kedi çarptı, sahip yakaladı: eşya elden düşer. Kırılgansa kırılır.
func drop_forced(peer_id: int, i := active_item(peer_id)) -> void:
	if i == null:
		return
	var body := hub.body_of(peer_id)
	if body == null:  # oyundan çıktı; eşya son görüldüğü yere düşer
		_let_go(i, null, i.global_position, Vector3.ZERO)
		return
	var hand := body.global_position.y + body.body_height * InteractTuning.HAND_RATIO
	var spread := (i.slot - InteractTuning.HANDS * 0.5) * 0.5
	var push := InteractRules.forward(body).rotated(Vector3.UP, spread) * InteractTuning.FORCED_SPEED
	_let_go(i, body, InteractRules.in_front(body, hand + i.slot * 0.05, i.half_width()), push)

func drop_all(peer_id: int) -> void:
	for i in all_held(peer_id):
		drop_forced(peer_id, i)

## how: put veya throw; boşsa elinden düşmüştür.
func _let_go(i: GameItem, body: PlayerBody, at: Vector3, speed: Vector3, how := &"") -> void:
	var place := Transform3D(Basis(Vector3.UP, body.rotation.y + PI if body else 0.0), at)
	_change(i, GameItem.State.LOOSE, 0, -1, i.value, place, how)
	i.still = 0.0
	i.left_at = InteractRules.surface_below(get_world_3d(), body.global_position + Vector3.UP * 0.3, 12.0, BodyTuning.LAYER_WORLD) \
			if body else Vector3.INF
	i.release(at, speed)
	if body and speed != Vector3.ZERO:
		# Fırlatanın kendi gövdesine takılmasın.
		i.add_collision_exception_with(body)
		get_tree().create_timer(0.4).timeout.connect(_collide_again.bind(i.get_instance_id(), body.get_instance_id()))
	EventBus.item_dropped.emit(i.item_id, at)

## Bu arada şato değişmiş ya da oyuncu çıkmış olabilir.
static func _collide_again(item_ref: int, body_ref: int) -> void:
	var i := instance_from_id(item_ref) as GameItem
	var body := instance_from_id(body_ref) as PlayerBody
	if i and body:
		i.remove_collision_exception_with(body)

## Yemi önüne koyar. Yer yoksa hiçbir şey olmaz.
func place_bait(peer_id: int) -> void:
	var i := active_item(peer_id)
	var body := hub.body_of(peer_id)
	if i == null or body == null or not i.is_bait():
		return
	var knee := body.global_position.y + 0.4
	var from := InteractRules.in_front(body, knee, InteractTuning.BAIT_DISTANCE - InteractRules.radius_of(body) - 0.1)
	var ground := InteractRules.surface_below(get_world_3d(), from, 1.0, BodyTuning.LAYER_WORLD)
	if ground == Vector3.INF:
		return
	_change(i, GameItem.State.PLACED, 0, -1, i.value, Transform3D(Basis(Vector3.UP, body.rotation.y), ground), &"put")
	EventBus.item_dropped.emit(i.item_id, ground)
	EventBus.bait_placed.emit(i.item_id, i.tag, ground)
	spend(i)

## Üstündekilerin arabaya konunca edeceği para.
func loot_value(peer_id: int) -> int:
	return all_held(peer_id).reduce(func(sum: int, i: GameItem) -> int: return sum + i.value, 0)

## Üstünde arabaya konacak bir şey var mı? Aletler konmaz.
func has_haul(peer_id: int) -> bool:
	return all_held(peer_id).any(func(i: GameItem) -> bool: return i.is_haul())

func load_van(peer_id: int) -> void:
	for i in all_held(peer_id):
		if i.is_haul():
			secure(i)

## Özel eşya hedefe sayılmaz; elden çıktığı ayrıca söylenir.
func secure(i: GameItem) -> void:
	_change(i, GameItem.State.SECURED, 0, -1, i.value, i.global_transform)
	if i.is_treasure():
		EventBus.item_dropped.emit(i.item_id, i.global_position)
		EventBus.hideout_treasure_secured.emit(i.tag)
	else:
		EventBus.item_secured.emit(i.item_id, i.value)

## Örtü asıldı: envanterden çıkar, geri alınana kadar görünmez.
func use_up(i: GameItem) -> void:
	_change(i, GameItem.State.USED, 0, -1, i.value, i.global_transform)
	EventBus.item_dropped.emit(i.item_id, i.global_position)
	spend(i)

## Alet işe yaradı. Üsten getirildiyse ertesi geceye kalmaz; bu gece elinde kalabilir (örtü, ıslak bez).
func spend(i: GameItem) -> void:
	if i.item_id >= PACKED and not i.spent:
		i.spent = true
		EventBus.hideout_tool_spent.emit(i.tag)

func set_value(i: GameItem, value: int) -> void:
	_change(i, i.state, i.holder, i.slot, value, i.global_transform)

func _on_item_snatched(peer_id: int, obstacle_id: int) -> void:
	var i := active_item(peer_id)
	if hub.is_host() and hub.is_open and i:
		_change(i, GameItem.State.SNATCHED, 0, obstacle_id, i.value, i.global_transform)

func _on_snatch_ended(obstacle_id: int, at: Vector3) -> void:
	if not hub.is_host():
		return
	for i: GameItem in _items.values():
		if i.state == GameItem.State.SNATCHED and i.slot == obstacle_id:
			_let_go(i, null, at + Vector3.UP * 0.02, Vector3.ZERO)

func _on_drop_forced(peer_id: int) -> void:
	if hub.is_host() and hub.is_open:
		drop_forced(peer_id)

func _on_bait_finished(id: int) -> void:
	var i := item(id)
	if hub.is_host() and i and i.state == GameItem.State.PLACED:
		_change(i, GameItem.State.EMPTY, 0, -1, 0, i.global_transform)

func _on_impact(speed: float, i: GameItem) -> void:
	if not i.fragile or i.state != GameItem.State.LOOSE:
		return
	var left := InteractRules.value_after_impact(i.value, i.first_value, speed)
	if left == i.value:
		return
	EventBus.noise_made.emit(i.global_position, InteractTuning.BREAK_LOUDNESS, EventBus.NoiseKind.ITEM, 0)
	_change(i, i.state, 0, -1, left, i.global_transform)

## Fizik adımının ortasında gelir; sahibi yatağından kaldırmak, elindekini düşürtmek ve maskeyi değiştirmek
## adımın sonuna kalır.
func _on_struck(what: CollisionObject3D, speed: float, i: GameItem) -> void:
	var friend := what as PlayerBody
	if i.thrower == 0 or (friend and speed < InteractRules.stun_speed(i.mass)):
		return
	if friend:
		hub.pranks.stun.call_deferred(friend.peer_id, i.thrower, InteractRules.stun_time(i.mass))
	elif what.get_parent() is Guest:
		EventBus.guest_struck.emit.call_deferred(i.thrower)
	else:
		EventBus.owner_struck.emit.call_deferred(i.thrower, i.thrown_from)
	i.thrower = 0
	i.forget_thrower.call_deferred()

func _physics_process(delta: float) -> void:
	var strap := hub.stations.level(&"carry_strap")
	var loads: Dictionary[int, int] = {}
	for i: GameItem in _items.values():
		if i.state == GameItem.State.HELD and i.slot != InteractTuning.HANDS and i.is_haul():
			loads[i.holder] = loads.get(i.holder, 0) + 1
	for body in hub.bodies():
		var big := held(body.peer_id, InteractTuning.HANDS)
		body.carried_mass = InteractRules.felt_mass(big.mass, strap) if big else 0.0
		body.pocket_load = loads.get(body.peer_id, 0)
		if big and hub.is_host() and body.is_swimming():
			drop_forced(body.peer_id, big)
	if not hub.is_host() or not hub.is_open:
		return
	for i: GameItem in _items.values():
		if i.state != GameItem.State.LOOSE:
			continue
		if i.thrower and i.get_contact_count() > 0 and i.linear_velocity.length() < BodyTuning.IMPACT_MIN_SPEED:
			i.forget_thrower()
		if i.is_haul() and _zones.any(func(z: VanLoad) -> bool: return z.contains(i.global_position + Vector3.UP * 0.1)):
			secure(i)
		elif i.global_position.y < InteractTuning.FALL_LIMIT or _is_lost(i, delta):
			_bring_back(i)

## Ekipten kimsenin uzanamayacağı yerde duruyor mu: çatıda, yüksek çıkıntıda, dolabın arkasında. Arada bir bakılır.
func _is_lost(i: GameItem, delta: float) -> bool:
	i.still = i.still + delta if i.linear_velocity.length() < InteractTuning.STILL_SPEED else 0.0
	if i.still < InteractTuning.LOST_TIME or _castle == null or not _castle.is_navigation_ready():
		return false
	i.still = InteractTuning.LOST_TIME - InteractTuning.LOST_RECHECK
	return not LeftBehind.can_reach(_castle, i.grab_point(), i.half_width(), hub.bodies().size())

## Kaybolan eşya, onu son tutanın durduğu yere gelir: oraya gidilebildiği bellidir. Yine kaybolursa ilk yerine döner.
func _bring_back(i: GameItem) -> void:
	var at := _room_beside(i, _off_the_stairs(i.left_at)) if i.left_at != Vector3.INF else Vector3.INF
	if at == Vector3.INF:
		at = i.home.origin
	i.left_at = Vector3.INF
	i.still = 0.0
	i.global_basis = Basis.IDENTITY
	i.angular_velocity = Vector3.ZERO
	i.release(at)
	EventBus.item_dropped.emit(i.item_id, at)

## Basamağa eşya sığmaz, uzun olanı devrilir: merdivende elden çıkan, merdivenin yakın ucuna gelir.
func _off_the_stairs(at: Vector3) -> Vector3:
	var here := _castle.to_local(at)
	for s in _castle.layout.stairs:
		if LeftBehind.is_on(s, here):
			return _castle.to_global(s.bottom if here.distance_to(s.bottom) < here.distance_to(s.top) else s.top)
	return at

## Noktada ya da hemen yanında eşyanın sığdığı boş zemin; yoksa INF. Atan hâlâ orada duruyor olabilir.
func _room_beside(i: GameItem, at: Vector3) -> Vector3:
	var knee := Vector3.UP * 0.3
	for n in 9:
		var to := at
		if n > 0:
			to += Vector3(0.7 + i.half_width(), 0.0, 0.0).rotated(Vector3.UP, TAU * n / 8.0)
			if TransferRules.wall_between(get_world_3d().direct_space_state, at + knee, to + knee):
				continue
		var ground := InteractRules.surface_below(get_world_3d(), to + knee, 0.6, BodyTuning.LAYER_WORLD)
		if ground != Vector3.INF and i.fits_at(ground + Vector3.UP * 0.02):
			return ground + Vector3.UP * 0.02
	return Vector3.INF

# --- Her makinede ---

func _change(i: GameItem, state: GameItem.State, holder: int, slot: int, value: int, at: Transform3D, how := &"") -> void:
	_sync_item.rpc(hub.day, i.item_id, [state, holder, slot, value, at, how], false)

@rpc("authority", "call_local", "reliable")
func _sync_item(day: int, id: int, data: Array, late: bool) -> void:
	var i := item(id)
	if day != hub.day or i == null:
		return
	var before := i.holder
	var had := i.value
	var from := i.global_transform
	var grab := i.grab_point()
	i.apply(data[0], data[1], data[2], data[3], data[4])
	if not late:  # sonradan katılana eski olayların sesi çalınmaz, hareketi oynamaz
		var taker := view_of(i.holder) if i.holder != before else null
		if taker:
			taker.take_from(from, grab)
		var giver := view_of(before) if i.holder == 0 and data[5] else null
		if giver:
			giver.let_go(data[5])
		if i.state == GameItem.State.LOOSE and i.value < had:
			EventBus.item_broken.emit(id, i.value)
			hub.play(&"item/break", i.global_position)
		elif i.state == GameItem.State.PLACED:
			hub.play(StringName("item/pour_%s" % i.tag), i.global_position)
		elif i.state == GameItem.State.SECURED and i.is_treasure():
			hub.play(&"item/secure", i.global_position)
	for peer_id: int in ([before] if before == i.holder else [before, i.holder]):
		if peer_id != 0:
			_announce(peer_id)

@rpc("authority", "call_local", "reliable")
func _sync_active(peer_id: int, slot: int) -> void:
	_active[peer_id] = slot
	_announce(peer_id)

func _announce(peer_id: int) -> void:
	var tags: Array[StringName] = []
	for slot in InteractTuning.POCKETS + 1:
		var i := held(peer_id, slot)
		tags.append(i.tag if i else &"")
	EventBus.inventory_changed.emit(peer_id, tags, active_slot(peer_id))

## Sonradan gelene: yerinden oynamış eşyalar ve kimin elinde ne olduğu.
func send_all_to(peer_id: int) -> void:
	for id: int in _active:
		_sync_active.rpc_id(peer_id, id, _active[id])
	for i: GameItem in _items.values():
		if i.state != GameItem.State.RESTING:
			_sync_item.rpc_id(peer_id, hub.day, i.item_id, [i.state, i.holder, i.slot, i.value, i.global_transform, &""], true)

# --- Eldeki eşyanın görüntüsü ---

func _process(_delta: float) -> void:
	for i: GameItem in _items.values():
		if i.state == GameItem.State.SNATCHED:
			_follow_snatcher(i)
		if i.state != GameItem.State.HELD:
			continue
		var body := hub.body_of(i.holder)
		if body == null:
			i.visible = false
			continue
		i.visible = i.slot == active_slot(i.holder) and not hub.hiding.is_hidden(i.holder) and not _on_face(body, i)
		i.global_transform = _hand_of(body, i)
		var view := view_of(i.holder) if i.visible else null
		if view:
			i.global_transform = view.hold_item(i.size, i.slot == InteractTuning.HANDS, i.global_transform, i.grip())

## Siste yüze takılan ıslak bez elde de görünmez. Takan kendi yüzünü görmez, kendi elinde görmeyi sürdürür.
func _on_face(body: PlayerBody, i: GameItem) -> bool:
	return i.tag == FogCough.RAG and hub.wears_rag(i.holder) and carried(i.holder, i.tag) == i and hub.input.camera_of(body) == null

func _follow_snatcher(i: GameItem) -> void:
	for node in get_tree().get_nodes_in_group(&"obstacles"):
		if node is Node3D and node.get(&"obstacle_id") == i.slot:
			var hand := node.find_child("hand_socket", true, false) as Node3D
			i.global_position = hand.global_position if hand else (node as Node3D).global_position + Vector3.UP
			return

## Oyuncunun hareketli modeli; deneme gövdesinde yoktur.
func view_of(peer_id: int) -> ThiefView:
	var body := hub.body_of(peer_id) if peer_id != 0 else null
	return body.get_node_or_null(^"ThiefView") as ThiefView if body else null

func _hand_of(body: PlayerBody, i: GameItem) -> Transform3D:
	var camera := hub.input.camera_of(body)
	var big := i.slot == InteractTuning.HANDS
	var view := view_of(body.peer_id)
	var near := view.view_scale() if view else 1.0
	if big:
		i.shrink_to(0.0)
	elif camera:
		i.shrink_to(i.view_length() * near, view.taken(i.size) if view else 1.0)
	else:
		i.shrink_to(i.worn_length(view.girth if view else 1.0), view.taken(i.size) if view else 1.0)
	if camera and not big:
		return camera.global_transform * i.grip().seen(near)
	var turn := Basis(Vector3.UP, body.rotation.y)
	var front := InteractRules.radius_of(body) + 0.12
	if camera:
		return Transform3D(turn.rotated(Vector3.UP, PI), camera.global_position
				+ turn * Vector3(0.0, -0.3 * minf(near, 1.0) - i.size.y, -front - i.size.z * 0.5))
	var offset := Vector3(0.0, body.body_height * 0.35, -front - i.size.z * 0.5) if big \
			else Vector3(0.22, body.body_height * 0.5, -front)
	return Transform3D(turn.rotated(Vector3.UP, PI), body.global_position + turn * offset)
