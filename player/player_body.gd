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

@export var peer_id := 1

## `Input.get_vector` düzeni, gövdenin yönüne göre. x: sağ, y: geri; en çok 1 uzunlukta.
var move_input := Vector2.ZERO
var wants_run := false
var wants_crouch := false
var wants_jump := false
## Saklanırken veya zindana taşınırken kapatılır.
var movement_enabled := true
## Elde taşınan büyük eşyanın ağırlığı (kg).
var carried_mass := 0.0

## Host'un bildirdiği boy. Hız ve ses bundan hesaplanır.
var height := Tuning.HEIGHT_BASE
var gait := MovementRules.Gait.WALK
## Gövdenin şu anki yüksekliği; çömelince ve alçak tavan altında boydan kısadır.
var body_height := Tuning.HEIGHT_BASE

var _shown_height := Tuning.HEIGHT_BASE
var _shape := CylinderShape3D.new()
var _last_position := Vector3.ZERO
var _airborne := false
var _peak_y := 0.0
## Son adımdan beri alınan yolun adım boyuna oranı; 1 olunca adım atılır.
var _stride_phase := 0.5
var _still_time := 0.0
var _eye_lag := 0.0

@onready var _collision: CollisionShape3D = $Collision
@onready var _placeholder: MeshInstance3D = $Placeholder

func _ready() -> void:
	add_to_group(&"players")
	collision_layer = BodyTuning.LAYER_PLAYER
	collision_mask = BodyTuning.LAYER_WORLD | BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_ITEM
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

func _physics_process(delta: float) -> void:
	_resize(delta)
	if is_multiplayer_authority():
		gait = _choose_gait()
		_move(delta)
	_observe_motion(delta)
	_eye_lag = move_toward(_eye_lag, 0.0, BodyTuning.STEP_SMOOTH * delta)

## Oyuncuyu bir yere koyar: doğma, zindan, saklanma yeri. Adım sesi çıkarmaz.
func teleport(to: Vector3) -> void:
	global_position = to
	velocity = Vector3.ZERO
	_last_position = to
	_airborne = false

## Yetkili makinede de uzaktaki kopyada da doğrudur; `is_on_floor()` kopyada hep false döner.
func is_grounded() -> bool:
	if is_multiplayer_authority():
		return is_on_floor()
	return test_move(global_transform, Vector3.DOWN * BodyTuning.REPLICA_GROUND_GAP)

## Boyu geçiş olmadan ayarlar (gün başı).
func reset_height(value: float) -> void:
	height = value
	_shown_height = value

func is_bent() -> bool:
	return body_height < _shown_height * BodyTuning.BENT_RATIO

## Kameranın ayaktan yüksekliği. Basamaklarda zıplamaz.
func eye_height() -> float:
	return body_height - BodyTuning.EYE_BELOW_TOP - _eye_lag

## Elin yetiştiği yükseklik (ayaktan). Çömelen daha aşağıya uzanır.
func reach() -> float:
	return HeightRules.reach(body_height)

func _on_height_changed(id: int, value: float) -> void:
	if id == peer_id:
		height = value

func _choose_gait() -> MovementRules.Gait:
	if wants_crouch or is_bent():
		return MovementRules.Gait.CROUCH
	return MovementRules.Gait.RUN if wants_run else MovementRules.Gait.WALK

# --- Ölçü ---

func _target_radius() -> float:
	return MovementRules.by_height(_shown_height, BodyTuning.RADIUS)

func _resize(delta: float) -> void:
	_shown_height = move_toward(_shown_height, height, BodyTuning.HEIGHT_SMOOTH * delta)
	var crouching := wants_crouch if is_multiplayer_authority() else gait == MovementRules.Gait.CROUCH
	var target := _shown_height * (BodyTuning.CROUCH_RATIO if crouching else 1.0)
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
	query.collision_mask = BodyTuning.LAYER_WORLD
	return query

## Başın üstünde, istenen kadarın ne kadarı boş. Arkadaşlar ve eşyalar tavan sayılmaz.
func _free_height_above(wanted: float) -> float:
	const GAP := 0.02
	var query := _world_query(_shape.radius - 0.02, 0.1, body_height - 0.05)
	query.motion = Vector3.UP * (wanted + GAP)
	var safe := get_world_3d().direct_space_state.cast_motion(query)[0]
	return clampf(safe * (wanted + GAP) - GAP, 0.0, wanted)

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
	if movement_enabled:
		var local := move_input.limit_length(1.0)
		wish = Basis(Vector3.UP, rotation.y) * Vector3(local.x, 0.0, local.y)
		wish *= MovementRules.top_speed(gait, height, carried_mass)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speeding_up := wish.length() > flat.length()
	var rate := MovementRules.by_height(height, BodyTuning.ACCEL if speeding_up else BodyTuning.BRAKE)
	if not is_on_floor():
		rate *= BodyTuning.AIR_CONTROL
		velocity += get_gravity() * delta
	elif wants_jump and movement_enabled and gait != MovementRules.Gait.CROUCH:
		velocity.y = sqrt(2.0 * get_gravity().length() * MovementRules.jump_height(height))
	flat = flat.move_toward(wish, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if velocity.y <= 0.0 and _climb_step(flat * delta):
		return
	var before := velocity
	move_and_slide()
	_push_items(before, delta)

## Önü alçak bir basamakla kesildiyse gövdeyi basamağın üstüne koyar ve true döndürür.
func _climb_step(motion: Vector3) -> bool:
	if not is_on_floor() or motion.is_zero_approx() or not test_move(global_transform, motion):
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
	if not is_grounded():
		_peak_y = maxf(_peak_y, global_position.y) if _airborne else global_position.y
		_airborne = true
		return
	if _airborne:
		_airborne = false
		if _peak_y - global_position.y > BodyTuning.LAND_NOISE_DROP:
			_emit_step(MovementRules.Gait.RUN)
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

func _emit_step(kind: MovementRules.Gait) -> void:
	var loudness := MovementRules.step_loudness(kind, height)
	stepped.emit(kind, loudness)
	EventBus.noise_made.emit(global_position, loudness, EventBus.NoiseKind.STEP, peer_id)
