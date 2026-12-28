class_name BodyMotion
extends RefCounted
## Taşınan gövdeyi izler: görüntünün dünyadaki yerini yumuşatır, hızı ve dönüşü ölçer.
## Yalnızca gövdenin konumuna bakar; bu yüzden ağdan gelen kopyalarda ve yapay zekâda da aynı çalışır.

const TELEPORT := 1.5        # m, tek fizik karesinde bundan büyük yer değişimi ışınlanmadır
const VELOCITY_RATE := 14.0  # /sn
const LEVEL_SPEED := 2.5     # m/sn, basamakta görüntünün gövdeye yetişmesi

## Modelin dünyadaki yeri: +Z önü, gövdenin -Z'si.
var root := Transform3D.IDENTITY
var velocity := Vector3.ZERO
var acceleration := Vector3.ZERO
var yaw_rate := 0.0
## Işınlandıysa bu karede true.
var jumped := true

var _body: Node3D
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _lag := 0.0
var _shown_yaw := 0.0

## Görüntü tek başına açıldıysa izleyeceği, yerinde duran gövde.
static func stand_in(view: Node3D) -> Node3D:
	var still := Node3D.new()
	still.top_level = true
	still.transform = view.global_transform.rotated_local(Vector3.UP, PI)
	view.add_child(still)
	return still

func _init(body: Node3D) -> void:
	_body = body
	_to = body.global_transform
	_from = _to
	_shown_yaw = _to.basis.get_euler().y

## Her fizik karesinde bir kez.
func sample(delta: float, grounded: bool) -> void:
	_from = _to
	_to = _body.global_transform
	var moved := _to.origin - _from.origin
	if moved.length() > TELEPORT:
		_from = _to
		_lag = 0.0
		velocity = Vector3.ZERO
		acceleration = Vector3.ZERO
		jumped = true
		return
	# Basamakta gövde bir karede yükselir; görüntü arkasından yumuşakça çıkar.
	if grounded and absf(moved.y) > 0.03 and Vector2(moved.x, moved.z).length() < absf(moved.y) * 2.0:
		_lag += moved.y
		moved.y = 0.0
	_lag = move_toward(_lag, 0.0, LEVEL_SPEED * delta)
	var before := velocity
	velocity = velocity.lerp(moved / delta, 1.0 - exp(-VELOCITY_RATE * delta))
	acceleration = acceleration.lerp((velocity - before) / delta, 1.0 - exp(-VELOCITY_RATE * delta))

## Her çizim karesinde bir kez.
func update(delta: float) -> void:
	var between := Engine.get_physics_interpolation_fraction()
	var origin := _from.origin.lerp(_to.origin, between) + Vector3.DOWN * _lag
	# Dönüş çizim karesinde yazılır (fare); araya koymadan güncel hâli alınır.
	var yaw := _body.global_transform.basis.get_euler().y
	var turned := angle_difference(_shown_yaw, yaw)
	_shown_yaw = yaw
	if delta > 0.0:
		yaw_rate = lerpf(yaw_rate, clampf(turned / delta, -20.0, 20.0), 1.0 - exp(-10.0 * delta))
	root = Transform3D(Basis(Vector3.UP, yaw + PI), origin)

func local_velocity() -> Vector3:
	return root.basis.inverse() * velocity
