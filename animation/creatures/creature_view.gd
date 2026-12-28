class_name CreatureView
extends Node3D
## Şatolardaki öteki canlıların ortak görüntüsü. Gövdenin (önü -Z, başlangıcı ayak altı) çocuğu olarak durur.
## Durumu gövdenin `state` alanından her karede okur; gövdede öyle bir alan yoksa set_state() çağrılır.
## Yürüyüş gövdenin yer değişiminden çıkar. Alt sınıf modelini _build içinde kurar, duruşunu _pose_body içinde yazar.

## Ayak yere değdi. leg: 0 sol, 1 sağ.
signal foot_down(leg: int, position: Vector3)

const LOOK_TIME := 2.0
const STAND_SPEED := 0.12      # m/sn, altında duruyor sayılır

## Hangi engelin canlısı olduğu; görüntü kullanmaz, gövde isterse yazar.
var obstacle_id := 0
var state := 0
var motion: BodyMotion
var clips: ClipPlayer
var pose := PackedVector3Array()
var face: FaceParts

## Yerinden ayrılmayan canlı (papağan): gövdesine bağlı kalır, ona verilen yer (tünek) korunur.
var _perched := false
var _given_at := Vector3.ZERO
var _body: Node3D
var _skeleton: Skeleton3D
var _clock := 0.0
var _speed := 0.0
var _still := true
var _moving := 0.0
var _seed := 0.0
var _held: StringName = &""
var _look_point := Vector3.ZERO
var _look_left := 0.0
var _look_now := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_in := 0.0
var _blink_in := 2.0

func _ready() -> void:
	_given_at = position
	top_level = true
	_body = get_parent() as Node3D
	if _body == null:
		_body = BodyMotion.stand_in(self)
	motion = BodyMotion.new(_body)
	# Yan yana duran iki kaz aynı anda aynı hareketi yapmasın.
	_seed = fmod(float(get_instance_id() % 9973) * 0.618, 100.0)
	_build()
	if _perched and _body == get_parent():
		top_level = false
		transform = Transform3D(Basis(Vector3.UP, PI), _given_at)
	state = _state_of_body(0)
	_choose_clip(true)

func _physics_process(delta: float) -> void:
	motion.sample(delta, true)

func _process(delta: float) -> void:
	animate(delta)

func set_state(value: int) -> void:
	if value == state:
		return
	var before := state
	state = value
	_choose_clip(false)
	_on_state_changed(before)

func look_at_point(point: Vector3) -> void:
	_look_point = point
	_look_left = LOOK_TIME

# --- Alt sınıfın yazdıkları ---

func _build() -> void:
	pass

## Bu durumda sürekli oynayan hareket; boşsa yalnızca temel duruş.
func _state_clip() -> StringName:
	return &""

func _on_state_changed(_before: int) -> void:
	pass

## Işınlandı veya yeni doğdu.
func _on_jump() -> void:
	pass

## Temel duruş: yürüyüş, nefes. Hareketler bunun üstüne biner.
func _pose_body(_delta: float) -> void:
	pass

## Hareketlerden sonra: bakış, yüz, kemikler.
func _finish(_delta: float) -> void:
	pass

# --- Bir çizim karesi ---

func animate(delta: float) -> void:
	_clock += delta
	set_state(_state_of_body(state))
	motion.update(delta)
	if top_level:
		global_transform = motion.root
	else:
		motion.root = global_transform
	if motion.jumped:
		motion.jumped = false
		_on_jump()
	_speed = Vector2(motion.velocity.x, motion.velocity.z).length()
	_still = _speed < STAND_SPEED
	_choose_clip(false)
	_pose_body(delta)
	clips.apply(delta, pose)
	_finish(delta)

func _state_of_body(fallback: int) -> int:
	var now: Variant = _body.get(&"state")
	return now if now is int else fallback

func _choose_clip(at_once: bool) -> void:
	var wanted := _state_clip()
	if wanted == _held:
		return
	if _held != &"":
		clips.release(_held)
	_held = wanted
	if wanted != &"":
		clips.hold(wanted, 0.92 + 0.16 * fposmod(_seed, 1.0), at_once)
		clips.seek(wanted, _seed if at_once else 0.0)

## Başın bakacağı yer (derece: aşağı, sola). from: başın model uzayındaki yeri.
## Bakacak bir şey yoksa ara sıra başını çevirir; kuşlar başını hızla çevirip durur.
func _look_angles(delta: float, from: Vector3, limit: Vector2, rate := 9.0, wander := 1.0) -> Vector2:
	_look_left -= delta
	_glance_in -= delta
	if _glance_in <= 0.0:
		_glance_in = randf_range(0.7, 2.6)
		_glance = Vector2(randf_range(-0.25, 0.15), randf_range(-0.55, 0.55)) * limit
	var want := _glance * wander
	if _look_left > 0.0:
		var way := motion.root.affine_inverse() * _look_point - from
		want = Vector2(-rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())), rad_to_deg(atan2(way.x, way.z)))
		want = want.clamp(-limit, limit)
	_look_now = _look_now.lerp(want, 1.0 - exp(-rate * delta))
	return _look_now

## shut: duruşun istediği kapalılık. Üstüne göz kırpma eklenir.
func _show_face(delta: float, shut: float, open := 0.0) -> void:
	_blink_in -= delta
	if _blink_in < -0.12:
		_blink_in = randf_range(1.8, 6.0)
	if _blink_in < 0.0:
		shut = maxf(shut, 1.0 - absf(_blink_in + 0.06) / 0.06 * 0.6)
	face.express(shut, open)
