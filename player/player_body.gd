class_name PlayerBody
extends CharacterBody3D
## Boyu değişen oyuncu gövdesi. Başlangıç noktası ayakların altıdır.
## Tuş okumaz: `move_input`, `wants_run`, `wants_crouch`, `wants_jump` ve `rotation.y`
## dışarıdan (gameplay) yazılır; dönüşün ağırlığı da oradadır.
## Yetkili makine hareketi yürütür. Diğerlerinde ağ katmanı konumu, dönüşü ve `gait`'i yazar;
## gövde ölçüsü ve adım sesi her makinede bu değerlerden hesaplanır.

## Adım atıldı veya yere inildi. Ses ve animasyon için; gürültü ayrıca EventBus'tan yayılır.
signal stepped(gait: MovementRules.Gait, loudness: float)
## Donuk eşya itildi. İstemcide eşyayı host oynatır: ağ katmanı bunu host'a iletir,
## host `item.apply_impulse(impulse, offset)` çağırır. İtiş sürerken her karede gelir.
signal push_requested(item: RigidBody3D, impulse: Vector3, offset: Vector3)
## Ayağı yerden kesildi ve yüzüyor, ya da yeniden yürüyor. Her makinede yayılır.
signal swimming_changed(swimming: bool)

@export var peer_id := 1

## `Input.get_vector` düzeni, gövdenin yönüne göre. x: sağ, y: geri; en çok 1 uzunlukta.
var move_input := Vector2.ZERO
var wants_run := false
var wants_crouch := false
var wants_sneak := false
var wants_jump := false
## Zıplama tuşu hâlâ basılı mı? Erken bırakan alçak sıçrar. Yazılmazsa hep tam zıplanır.
var holds_jump := true
## Saklanırken veya zindana taşınırken kapatılır.
var movement_enabled := true
## Şato ya da üs kurulurken açıktır: gövde olduğu yerde asılı durur, sersemliği geçer, boyu bir anda yeni değerini
## alır. Yoksa dev, sıradaki yere vardıktan sonra oyuncunun gözü önünde saniyelerce kısalırdı.
var waiting := false
## Elde taşınan büyük eşyanın ağırlığı (kg).
var carried_mass := 0.0
## Ceplerindeki ganimet sayısı. Yürürken ve koşarken şıngırdar.
var pocket_load := 0

## Host'un bildirdiği boy. Hız ve ses bundan hesaplanır.
var height := Tuning.HEIGHT_BASE
var gait := MovementRules.Gait.WALK
## Gövdenin şu anki yüksekliği; çömelince ve alçak tavan altında boydan kısadır.
var body_height := Tuning.HEIGHT_BASE
## Şu an içinde olunan alanlar; listeyi alanların kendisi tutar.
var zones: Array[BodyZone] = []
## Rüzgârın ve içinden ayrıldığı arkadaşının eklediği hız. Her makinede hesaplanır; host hız denetiminde bunu paya ekler.
var outside_push := Vector3.ZERO

var _shown_height := Tuning.HEIGHT_BASE
var _shape := CylinderShape3D.new()
var _last_position := Vector3.ZERO
var _airborne := false
var _peak_y := 0.0
## Son adımdan beri alınan yolun adım boyuna oranı; 1 olunca adım atılır.
var _stride_phase := 0.5
var _still_time := 0.0
var _eye_lag := 0.0
var _dip_depth := 0.0  # m, son inişin gözü çökerttiği miktar
var _dip_time := 1.0   # sn, son inişten beri
var _coyote := 0.0     # sn, bu süre içinde zıplama yerdeymiş gibi sayılır
var _jump_time := -1.0 # sn, zıplayalı; yükselme bitince ya da kısa kesilince -1
var _held := false     # bir engel tutuyor
var _stun_left := 0.0  # sn, sersemliğin geçmesine kalan
var _flung := false    # arkadaşı itti, henüz yere basmadı
## İç içe olduğu arkadaşlar: ayrılmaya başlamalarına kalan süre (sn). Ayrılana kadar çarpışmazlar; kayıt iki gövdede de durur.
var _passing: Dictionary[PlayerBody, float] = {}
var _felt_soles := 0    # üste alınan keçe tabanın basamağı; herkeste aynıdır
var _crouched := false
var _was_swimming := false

@onready var _collision: CollisionShape3D = $Collision
@onready var _placeholder: MeshInstance3D = $Placeholder

func _ready() -> void:
	# Sonradan katılanın gövdesi son duyuruyu kaçırmıştır.
	var friend := get_tree().get_first_node_in_group(&"players") as PlayerBody
	_felt_soles = friend._felt_soles if friend else 0
	add_to_group(&"players")
	collision_layer = BodyTuning.LAYER_PLAYER
	collision_mask = BodyTuning.SOLID | BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_ITEM
	# Arkadaşının tepesinde duran, onun hareketiyle sürüklenmesin.
	platform_floor_layers = BodyTuning.LAYER_WORLD
	floor_snap_length = BodyTuning.STEP_UP
	_last_position = global_position
	_shape.radius = _target_radius()
	_shape.height = body_height
	_shape.margin = 0.01
	_collision.shape = _shape
	_placeholder.mesh = _placeholder.mesh.duplicate()
	_sync_nodes()
	EventBus.height_changed.connect(_on_height_changed)
	EventBus.player_grabbed.connect(func(id: int, _obstacle: int) -> void: _set_held(id, true))
	EventBus.player_released.connect(func(id: int) -> void: _set_held(id, false))
	EventBus.player_stunned.connect(func(id: int, _by: int, seconds: float) -> void:
		if id == peer_id:
			_stun_left = maxf(_stun_left, seconds))
	EventBus.player_shoved.connect(_on_shoved)
	EventBus.hideout_changed.connect(func(state: Dictionary) -> void:
		_felt_soles = state.upgrades.get(&"felt_soles", 0))
	_pass_friends()

func _exit_tree() -> void:
	for friend: PlayerBody in _passing.keys():
		_end_pass(friend)

func _physics_process(delta: float) -> void:
	_stun_left = 0.0 if waiting else maxf(_stun_left - delta, 0.0)
	_watch_passing(delta)
	outside_push = _zone_push() + _parting_push()
	_crouched = _should_crouch()
	_resize(BodyTuning.AT_ONCE if waiting else delta)
	if is_multiplayer_authority() and not waiting:
		gait = _choose_gait()
		_move(delta)
	if is_swimming() != _was_swimming:
		_was_swimming = is_swimming()
		swimming_changed.emit(_was_swimming)
	_observe_motion(delta)
	_eye_lag = move_toward(_eye_lag, 0.0, BodyTuning.STEP_SMOOTH * delta)
	_dip_time += delta

## Oyuncuyu bir yere koyar: doğma, zindan, saklanma yeri. Adım sesi çıkarmaz.
## Oranın tavanına sığmayan gövde sığdığı kadar kısalır; yer açılınca kendiliğinden doğrulur.
## Orada arkadaşı duruyorsa çarpışmazlar, yavaşça ayrılırlar.
func teleport(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO
	_last_position = to
	_airborne = false
	_coyote = 0.0
	_fit_under_ceiling()
	_pass_friends()

## Yetkili makinede de uzaktaki kopyada da doğrudur; `is_on_floor()` kopyada hep false döner.
func is_grounded() -> bool:
	if is_multiplayer_authority():
		return is_on_floor()
	return test_move(global_transform, Vector3.DOWN * BodyTuning.REPLICA_GROUND_GAP)

func is_swimming() -> bool:
	return gait == MovementRules.Gait.SWIM

## Kafasına eşya geldi: yürüyemez, zıplayamaz, eli tutmaz. Her makinede doğrudur.
func is_stunned() -> bool:
	return _stun_left > 0.0

## Ayağın su yüzeyinden derinliği (m); su yoksa 0.
func water_depth() -> float:
	var deepest := 0.0
	for zone in zones:
		if zone is WaterZone and zone.covers(self):
			deepest = maxf(deepest, (zone as WaterZone).surface_y() - global_position.y)
	return deepest

## Basılan özel zemin (`creaky_floor`, `gold_floor`); yoksa boş. Adım sesini seçmek için.
func floor_tag() -> StringName:
	var zone := _loudest_floor()
	return zone.tag if zone else &""

## Bir adımının gürültüsü: boyu, bastığı zemin, ayağındaki keçe ve cebinde şıngırdayan ganimetle. Kulaç keçeyle
## hafiflemez; çömelen ve sessiz yürüyen çantasını tutar, şıngırdatmaz.
func step_loudness(kind: MovementRules.Gait) -> float:
	var loudness := MovementRules.step_loudness(kind, height)
	if kind != MovementRules.Gait.SWIM:
		loudness *= HideoutCatalog.SOLES_STEP_NOISE[_felt_soles]
	if MovementRules.jingles(kind):
		loudness *= NoiseRules.jingle(pocket_load)
	var ground := _loudest_floor()
	return loudness * ground.step_mult(height) if ground else loudness

## Boyu geçiş olmadan ayarlar (gün başı).
func reset_height(value: float) -> void:
	height = value
	_shown_height = value

func is_bent() -> bool:
	return body_height < _shown_height * BodyTuning.BENT_RATIO

## Kameranın ayaktan yüksekliği. Basamaklarda zıplamaz, inişte dizler bükülmüş gibi çöküp doğrulur.
func eye_height() -> float:
	var dip := smoothstep(0.0, BodyTuning.DIP_DOWN, _dip_time) \
			- smoothstep(BodyTuning.DIP_DOWN, BodyTuning.DIP_DOWN + BodyTuning.DIP_UP, _dip_time)
	return body_height - BodyTuning.EYE_BELOW_TOP - _eye_lag - _dip_depth * dip

## Elin yetiştiği yükseklik (ayaktan). Çömelen daha aşağıya uzanır.
func reach() -> float:
	return HeightRules.reach(body_height)

func _on_height_changed(id: int, value: float) -> void:
	if id == peer_id:
		height = value

func _set_held(id: int, held: bool) -> void:
	if id == peer_id:
		_held = held

## Arkadaşı itti. Savrulma kendi hızına eklenir; uzaktaki kopyanın hareketi zaten ağdan gelir.
func _on_shoved(id: int, by: int, push: Vector3) -> void:
	if id != peer_id:
		return
	for friend: PlayerBody in get_tree().get_nodes_in_group(&"players"):
		if friend.peer_id == by:
			_pass_through(friend, BodyTuning.PASS_TIME)
	if not is_multiplayer_authority() or not _is_loose():
		return
	var flat := Vector3(velocity.x + push.x, 0.0, velocity.z + push.z).limit_length(BodyTuning.SHOVE_TOP)
	velocity = Vector3(flat.x, maxf(velocity.y, push.y), flat.z)
	_flung = true
	_jump_time = -1.0

# --- Arkadaşıyla iç içe ---
# Dolaptan çıkan, zindana atılan, oyuna giren oyuncu arkadaşının durduğu yere konabilir. Çarpışsalar motor ikisini
# tek adımda yarım metre ayırır, host da bunu hız hilesi sanıp geri çekerdi. Her makine bunu kendisi hesaplar.

func _pass_friends() -> void:
	for friend: PlayerBody in get_tree().get_nodes_in_group(&"players"):
		if friend.collision_layer != 0:  # saklananla zaten çarpışılmaz
			_pass_through(friend)

## İç içeyseler ayrılana kadar çarpışmazlar. `wait` saniye içinde kendileri ayrılmazsa yavaşça itilirler.
func _pass_through(friend: PlayerBody, wait := 0.0) -> void:
	if friend == self or not _is_inside(friend):
		return
	if not _passing.has(friend):  # motor aynı istisnayı iki kez yazar, bir kez siler
		add_collision_exception_with(friend)
		friend.add_collision_exception_with(self)
	_passing[friend] = maxf(_passing.get(friend, 0.0), wait)
	friend._passing[self] = _passing[friend]

func _end_pass(friend: PlayerBody) -> void:
	_passing.erase(friend)
	friend._passing.erase(self)
	remove_collision_exception_with(friend)
	friend.remove_collision_exception_with(self)

func _watch_passing(delta: float) -> void:
	for friend: PlayerBody in _passing.keys():
		_passing[friend] -= delta
		if not _is_inside(friend):
			_end_pass(friend)

## Motor, yer değiştiren gövdeyi o adımın sonuna kadar eski yerinde görür ve oradan iter; bu yüzden iki yer de sayılır.
func _is_inside(friend: PlayerBody) -> bool:
	return _would_touch(friend, friend.global_position - global_position) \
			or _would_touch(friend, friend._engine_position() - global_position) \
			or _would_touch(friend, friend.global_position - _engine_position())

func _engine_position() -> Vector3:
	return PhysicsServer3D.body_get_state(get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM).origin

## Başının üstünde ya da başka katta duran iç içe sayılmaz.
func _would_touch(friend: PlayerBody, gap: Vector3) -> bool:
	const TOUCH := 0.05
	return Vector2(gap.x, gap.z).length() < _shape.radius + friend._shape.radius \
			and gap.y < body_height - TOUCH and -gap.y < friend.body_height - TOUCH

func _parting_push() -> Vector3:
	var push := Vector3.ZERO
	if _is_loose():
		for friend in _passing:
			var away := global_position - friend.global_position
			if _passing[friend] > 0.0 or not _would_touch(friend, -away):
				continue
			away.y = 0.0
			# Tam aynı yerdeyseler yönü numaraları belirler: iki makine aynı yönü bulur, kalabalık her yana dağılır.
			if away.length() < 0.01:
				away = Vector3.RIGHT.rotated(Vector3.UP, fmod(peer_id + friend.peer_id, TAU))
				away *= 1.0 if peer_id > friend.peer_id else -1.0
			push += away.normalized()
	return push.limit_length() * BodyTuning.PART_SPEED

## Rüzgâr ve arkadaşları onu yerinden oynatabilir mi? Saklananı ve tutulanı oynatamaz.
func _is_loose() -> bool:
	return movement_enabled and not _held

func _can_move() -> bool:
	return _is_loose() and not is_stunned()

func _choose_gait() -> MovementRules.Gait:
	if _must_swim():
		return MovementRules.Gait.SWIM
	if _crouched or is_bent():
		return MovementRules.Gait.CROUCH
	if wants_sneak:
		return MovementRules.Gait.SNEAK
	return MovementRules.Gait.RUN if wants_run else MovementRules.Gait.WALK

## Tutulan oyuncunun duruşu değişmez. Suda, başı su altında kalacaksa çömelinmez.
func _should_crouch() -> bool:
	if not is_multiplayer_authority():
		return gait == MovementRules.Gait.CROUCH
	if _held:
		return _crouched
	return wants_crouch and ObstacleRules.can_wade(_shown_height * BodyTuning.CROUCH_RATIO, water_depth())

# --- Alanlar ---

func _zone_push() -> Vector3:
	var push := Vector3.ZERO
	if _is_loose():
		for zone in zones:
			if zone is WindZone and zone.covers(self):
				push += (zone as WindZone).push_on(self)
	return push

func _loudest_floor() -> FloorZone:
	var loudest: FloorZone = null
	for zone in zones:
		var ground := zone as FloorZone
		if ground and ground.covers(self) and (loudest == null or ground.step_mult(height) > loudest.step_mult(height)):
			loudest = ground
	return loudest

## Su, ayağın altındaki zemine göre boyu aşıyor mu?
func _must_swim() -> bool:
	var depth := water_depth()
	if depth <= 0.0:
		return false
	if not is_on_floor():
		var below := Vector3.DOWN * BodyTuning.SWIM_FLOOR_PROBE
		var hit := KinematicCollision3D.new()
		depth += hit.get_travel().length() if test_move(global_transform, below, hit) else below.length()
	if is_swimming():
		depth += BodyTuning.SWIM_EXIT_MARGIN
	return not ObstacleRules.can_wade(_shown_height, depth)

## Yüzenin başı, yürüyebildiği en derin sudaki kadar dışarıda kalır; böylece geçişte zıplama olmaz.
func _float_speed() -> float:
	var too_deep := water_depth() - (_shown_height - CastleTuning.TIDE_WADE_MARGIN)
	return clampf(too_deep * 5.0, -BodyTuning.SWIM_RISE_MAX, BodyTuning.SWIM_RISE_MAX)

# --- Ölçü ---

func _target_radius() -> float:
	return MovementRules.by_height(_shown_height, BodyTuning.RADIUS)

func _resize(delta: float) -> void:
	_shown_height = move_toward(_shown_height, height, BodyTuning.HEIGHT_SMOOTH * delta)
	var target := _shown_height * (BodyTuning.CROUCH_RATIO if _crouched else 1.0)
	target = move_toward(body_height, target, BodyTuning.POSE_SPEED * delta)
	if target > body_height:
		target = body_height + _free_height_above(target - body_height)
	var radius := minf(_target_radius(), _shape.radius + BodyTuning.WIDEN_SPEED * delta)
	radius = minf(radius, target * 0.5)
	if radius > _shape.radius and not _fits(radius, target):
		radius = _shape.radius
	if is_equal_approx(target, body_height) and is_equal_approx(radius, _shape.radius):
		return
	body_height = target
	_shape.height = target
	_shape.radius = radius
	_sync_nodes()

func _sync_nodes() -> void:
	_collision.position.y = body_height * 0.5
	_placeholder.position.y = body_height * 0.5
	var mesh := _placeholder.mesh as CylinderMesh
	mesh.height = body_height
	mesh.top_radius = _shape.radius
	mesh.bottom_radius = _shape.radius

func _world_query(radius: float, tall: float, center_y: float) -> PhysicsShapeQueryParameters3D:
	var probe := CylinderShape3D.new()
	probe.radius = radius
	probe.height = tall
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * center_y)
	query.collision_mask = BodyTuning.SOLID
	return query

## Başın üstünde, istenen kadarın ne kadarı boş. Arkadaşlar ve eşyalar tavan sayılmaz.
func _free_height_above(wanted: float) -> float:
	const GAP := 0.02
	var query := _world_query(_shape.radius - 0.02, 0.1, body_height - 0.05)
	query.motion = Vector3.UP * (wanted + GAP)
	var safe := get_world_3d().direct_space_state.cast_motion(query)[0]
	return clampf(safe * (wanted + GAP) - GAP, 0.0, wanted)

## Gövdeyi bulunduğu yerin tavanına sığdırır. Büyümeyi `_resize` zaten tavanla sınırlar;
## bu, uzun gövdenin alçak bir yere bir anda konduğu durum içindir.
func _fit_under_ceiling() -> void:
	const GAP := 0.02
	const THICK := 0.1
	var space := get_world_3d().direct_space_state
	# Duvarın dibine konan gövdenin kenarı duvara değer; o zaman yalnızca ortasına bakılır.
	for radius: float in [_shape.radius - 0.02, 0.03]:
		# Yatağın, sandığın içine konan gövde üstüne itilir: ölçüm onun üstünden başlar.
		for start: float in [0.25, 0.75, 1.5, 2.5]:
			var reach := body_height - start + GAP
			if reach < THICK:
				break
			var query := _world_query(radius, THICK, start - THICK * 0.5)
			if not space.intersect_shape(query, 1).is_empty():
				continue
			query.motion = Vector3.UP * reach
			var safe := space.cast_motion(query)[0]
			if safe >= 1.0:
				return
			# Altındaki engelin üstüne çıkınca da sığsın diye engel kadar eksik bırakılır;
			# fazlasını `_resize` birkaç karede geri verir.
			var room := start + safe * reach - GAP - (start - 0.25)
			body_height = clampf(room, minf(body_height, 0.3), body_height)
			_shape.height = body_height
			_shape.radius = minf(_shape.radius, body_height * 0.5)
			_sync_nodes()
			return

## Genişleyen gövde iki duvar arasında kalmıyorsa true. Tek duvar sorun değil: gövde kayar.
func _fits(radius: float, tall: float) -> bool:
	var query := _world_query(radius, tall - 0.1, tall * 0.5 + 0.03)
	var space := get_world_3d().direct_space_state
	# Köşede iki duvardan sırayla itilir; karşılıklı duvarlar arasında hiç boşa çıkamaz.
	for attempt in 4:
		var points := space.collide_shape(query, 16)
		var push := Vector3.ZERO
		for i in range(0, points.size(), 2):
			var out := points[i + 1] - points[i]
			var flat := Vector3(out.x, 0.0, out.z)
			var is_floor := absf(out.y) > flat.length()
			if not is_floor and flat.length() > push.length():
				push = flat
		if push == Vector3.ZERO:
			return true
		query.transform.origin += push * 1.05
	return false

# --- Hareket ---

func _move(delta: float) -> void:
	var wish := Vector3.ZERO
	if _can_move():
		var local := move_input.limit_length(1.0)
		wish = Basis(Vector3.UP, rotation.y) * Vector3(local.x, 0.0, local.y)
		wish *= MovementRules.top_speed(gait, height, carried_mass)
		if not is_swimming():
			wish *= MovementRules.wade_mult(water_depth() / _shown_height)
	wish += outside_push
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speeding_up := wish.length() > flat.length()
	var rate := MovementRules.by_height(height, BodyTuning.ACCEL if speeding_up else BodyTuning.BRAKE)
	floor_snap_length = 0.0 if is_swimming() else BodyTuning.STEP_UP
	if is_swimming():
		rate *= BodyTuning.SWIM_GRIP
		velocity.y = move_toward(velocity.y, _float_speed(), BodyTuning.SWIM_BUOYANCY * delta)
	elif not is_on_floor():
		var steers := _can_move() and move_input != Vector2.ZERO
		rate *= MovementRules.by_height(height, BodyTuning.AIR_CONTROL) if steers else BodyTuning.AIR_DRIFT
		velocity += get_gravity() * _gravity_mult(velocity.y > 0.0) * delta
	_jump(delta)
	if _flung and (is_swimming() or (is_on_floor() and velocity.y <= 0.0)):
		_flung = false
	if _flung:
		rate = 0.0  # havada tutunacak yer yok, yere basana kadar savrulur
	collision_mask = BodyTuning.SOLID | BodyTuning.LAYER_PLAYER | (0 if _passes_items() else BodyTuning.LAYER_ITEM)
	flat = Vector3.ZERO if _held else flat.move_toward(wish, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if (is_swimming() or velocity.y <= 0.0) and _climb_step(flat * delta):
		return
	var before := velocity
	move_and_slide()
	_push_items(before, delta)

## Kenardan az önce çıkan da zıplayabilir. Tuşu erken bırakanın yükselmesi kesilir: alçak sıçrar, sessiz iner.
func _jump(delta: float) -> void:
	_coyote = BodyTuning.COYOTE_TIME if is_on_floor() else _coyote - delta
	if _jump_time >= 0.0:
		_jump_time += delta
		if velocity.y <= 0.0:
			_jump_time = -1.0
		elif not holds_jump and _jump_time >= BodyTuning.HOP_AFTER:
			velocity.y *= MovementRules.by_height(height, BodyTuning.HOP_CUT)
			_jump_time = -1.0
	if wants_jump and _coyote > 0.0 and _can_move() and not _flung and not is_swimming() \
			and gait != MovementRules.Gait.CROUCH:
		velocity.y = MovementRules.jump_speed(height, get_gravity().length() * _gravity_mult(true), delta)
		_coyote = 0.0
		_jump_time = 0.0

## Savrulan taş gibi uçar; itişin yolu boyla değişmesin.
func _gravity_mult(rising: bool) -> float:
	if _flung:
		return 1.0
	return MovementRules.by_height(height, BodyTuning.RISE_GRAVITY if rising else BodyTuning.FALL_GRAVITY)

## Savrulan yerdeki eşyaya takılmaz, üstünden uçar. İçine giren donuk eşya da gövdeyi itmez: istemcide eşyayı
## host, bu gövdenin geriden gelen kopyasıyla iter; ikisi birbirini sonsuza kadar sürüklerdi.
func _passes_items() -> bool:
	if _flung:
		return true
	var query := _world_query(_shape.radius - 0.03, body_height - 0.1, body_height * 0.5)
	query.collision_mask = BodyTuning.LAYER_ITEM
	return get_world_3d().direct_space_state.intersect_shape(query, 4).any(func(hit: Dictionary) -> bool:
		return hit.collider is RigidBody3D and hit.collider.freeze)

## Önü alçak bir basamakla kesildiyse gövdeyi basamağın üstüne koyar ve true döndürür.
## Yüzen de çıkabilir; yoksa sudan merdivene geçemezdi.
func _climb_step(motion: Vector3) -> bool:
	if not (is_on_floor() or is_swimming()) or motion.is_zero_approx() or not test_move(global_transform, motion):
		return false
	# Basamağın kenarında dengede kalmamak için en az bu kadar içeri basar.
	motion = motion.normalized() * maxf(motion.length(), BodyTuning.STEP_IN)
	var hit := KinematicCollision3D.new()
	var at := global_transform
	var up := Vector3.UP * BodyTuning.STEP_UP
	if test_move(at, up, hit):
		up = hit.get_travel()
	at.origin += up
	if test_move(at, motion):
		return false
	at.origin += motion
	if not test_move(at, -up, hit) or hit.get_angle() > floor_max_angle:
		return false
	if hit.get_collider() is RigidBody3D or hit.get_collider() is CharacterBody3D:
		return false
	var rise := up.y + hit.get_travel().y
	if rise < 0.01:
		return false
	global_position = at.origin + hit.get_travel()
	_eye_lag += rise
	return true

func _push_items(before: Vector3, delta: float) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var item := hit.get_collider() as RigidBody3D
		if item == null:
			continue
		var direction := -hit.get_normal()
		direction.y = 0.0
		var closing := (before - item.linear_velocity).dot(direction)
		if closing <= 0.0:
			continue
		var impulse := direction * minf(BodyTuning.PUSH_FORCE * delta, closing * item.mass)
		var offset := hit.get_position() - item.global_position
		if item.freeze:
			push_requested.emit(item, impulse, offset)
			continue
		item.apply_impulse(impulse, offset)
		# Çarpınca sıfırlanan hızı geri ver; yoksa eşya itilirken her karede durulur.
		var follow := maxf(item.linear_velocity.dot(direction), 0.0)
		velocity += direction * maxf(follow - velocity.dot(direction), 0.0)

# --- Adım sesi ---

func _observe_motion(delta: float) -> void:
	var moved := global_position - _last_position
	_last_position = global_position
	var jumped := moved.length() > BodyTuning.TELEPORT_DISTANCE
	if not is_multiplayer_authority():
		# Konum ağdan aralıklı gelir; hız bu yüzden yumuşatılır.
		var seen := Vector3.ZERO if jumped else moved / delta
		velocity = velocity.lerp(seen, 1.0 - exp(-BodyTuning.REPLICA_VELOCITY_RATE * delta))
	if jumped or not movement_enabled:
		_airborne = false
		return
	if not is_grounded() and not is_swimming():
		_peak_y = maxf(_peak_y, global_position.y) if _airborne else global_position.y
		_airborne = true
		return
	if _airborne:
		_airborne = false
		var drop := _peak_y - global_position.y
		if drop > BodyTuning.LAND_NOISE_DROP:
			_land(MovementRules.landing_mult(height, drop))
			return
	var walked := Vector2(moved.x, moved.z).length()
	if walked < 0.0005:
		# Durup yeniden yürüyenin ilk adımı erken gelir. Yol hiç silinmez: dur kalk gitmek sessiz değildir.
		_still_time += delta
		if _still_time > BodyTuning.REST_TIME:
			_stride_phase = maxf(_stride_phase, 0.5)
		return
	_still_time = 0.0
	_stride_phase += walked / MovementRules.stride(gait)
	if _stride_phase >= 1.0:
		_stride_phase = fmod(_stride_phase, 1.0)
		_emit_step(gait)

func _land(mult: float) -> void:
	if not is_swimming():
		_dip_depth = MovementRules.by_height(height, BodyTuning.LAND_DIP) * mult
		_dip_time = 0.0
	_emit_step(MovementRules.Gait.SWIM if is_swimming() else MovementRules.Gait.RUN, mult)

func _emit_step(kind: MovementRules.Gait, mult := 1.0) -> void:
	var loudness := step_loudness(kind) * mult
	stepped.emit(kind, loudness)
	EventBus.noise_made.emit(global_position, loudness, EventBus.NoiseKind.STEP, peer_id)
