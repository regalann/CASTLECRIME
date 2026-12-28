class_name PortraitView
extends Node3D
## Gözleri oynayan tablo. Gövdenin (önü -Z, yerde, duvar dibinde) veya portrait_watcher modelinin altına konur;
## üstünde model yoksa kendisi getirir. Durumu üstündeki gövdenin `state` alanından okur.

enum State { WATCHING, SUSPICIOUS, SHOUTING, COVERED }

const MODEL := preload("res://assets/obstacles/portrait_watcher.glb")
const EYE_HEIGHT := 1.75
const LOOK_TIME := 2.0
const EYE_MOVE := Vector2(0.05, 0.02)
const MOUTH_OPEN := 0.06
const SHOUT_TIME := 1.2

var state := 0
var obstacle_id := 0

var _eyes: Array[Node3D] = []
var _eye_rest := PackedVector3Array()
var _mouth: Node3D
var _mouth_rest := Vector3.ZERO
var _frame: Node3D
var _body: Node3D
var _shout_left := 0.0
var _at := Vector2.ZERO       # gözlerin yeri, -1..1
var _glance := Vector2.ZERO
var _glance_in := 0.0
var _look_point := Vector3.ZERO
var _look_left := 0.0
var _clock := 0.0

func _ready() -> void:
	_frame = get_parent() as Node3D
	if _frame == null or _frame.find_child("eye_left", true, false) == null:
		_body = _frame
		_frame = MODEL.instantiate() as Node3D
		_frame.rotation.y = PI  # modelin önü +Z
		add_child(_frame)
	else:
		_body = _frame
	for eye_name: String in ["eye_left", "eye_right"]:
		var eye := _frame.find_child(eye_name, true, false) as Node3D
		if eye:
			_eyes.append(eye)
			_eye_rest.append(eye.position)
	_mouth = _frame.find_child("mouth", true, false) as Node3D
	if _mouth:
		_mouth_rest = _mouth.position

func set_state(value: int) -> void:
	state = value

## Durumdan bağımsız, bir kez bağırır.
func shout() -> void:
	_shout_left = SHOUT_TIME

func look_at_point(point: Vector3) -> void:
	_look_point = point
	_look_left = LOOK_TIME

func _process(delta: float) -> void:
	if _eyes.is_empty():
		return
	_clock += delta
	_shout_left -= delta
	var now: Variant = _body.get(&"state") if _body else null
	if now is int:
		state = now
	_look_left -= delta
	_glance_in -= delta
	if _glance_in <= 0.0:
		_glance_in = randf_range(0.8, 3.0)
		_glance = Vector2(randf_range(-1.0, 1.0), randf_range(-0.4, 0.3))
	var shouting := state == State.SHOUTING or _shout_left > 0.0
	var want := _glance if state == State.WATCHING else Vector2.ZERO
	if _look_left > 0.0 and state != State.COVERED:
		# Model önü +Z'dir; göz düğümünün üstündeki eksende hesaplanır.
		var holder := _eyes[0].get_parent() as Node3D
		var way := holder.global_transform.affine_inverse() * _look_point - Vector3(0.0, EYE_HEIGHT, 0.0)
		want = Vector2(way.x / (absf(way.z) + 0.5), way.y / (absf(way.z) + 0.5) * 1.5).clampf(-1.0, 1.0)
	# Kuşkulanınca gözleri kısık titrer, bağırınca yerinden fırlar.
	var shake := 0.16 if shouting else (0.05 if state == State.SUSPICIOUS else 0.0)
	_at = _at.lerp(want, 1.0 - exp(-(16.0 if state == State.WATCHING else 9.0) * delta))
	var jitter := Vector2(sin(_clock * 47.0), sin(_clock * 61.0)) * shake
	for i in _eyes.size():
		_eyes[i].position = _eye_rest[i] + Vector3((_at.x + jitter.x) * EYE_MOVE.x, (_at.y + jitter.y) * EYE_MOVE.y, 0.0)
		var wide := 1.25 if shouting else 1.0
		_eyes[i].scale = Vector3(wide, lerpf(wide, 0.55, float(state == State.SUSPICIOUS and not shouting)), 1.0)
	if _mouth:
		var open := 0.0
		if shouting:
			open = 0.35 + 0.65 * absf(sin(_clock * 11.0))
		_mouth.position = _mouth.position.lerp(_mouth_rest + Vector3.DOWN * MOUTH_OPEN * open, 1.0 - exp(-24.0 * delta))
