class_name Cuckoo
extends HeldSwitch
## Guguklu saat. Önüne biri girince kapağı titrer, sonra kuş fırlayıp öter. Uzun biri kapağı tuttuğu
## sürece ötmez. Durumu obstacle_state_changed ile de yayılır: 0 sakin, 1 uyarı, 2 ötüyor, 3 tutuluyor.

enum { IDLE, WARNING, SINGING }

const MODEL := "res://assets/obstacles/cuckoo_clock.glb"
const BIRD := "res://assets/characters/cuckoo.glb"
## animation/ masasının sahnesi. Varsa kapağı, yayı, sarkacı ve kuşu o oynatır.
const VIEW := "res://animation/cuckoo_view.tscn"
const SHUTTER_OPEN := -1.7
const SPRING_OUT := 3.0

var zone := AABB()

var _clock_marker: LevelMarker
var _castle: Node3D
var _inside: Array[int] = []   # yalnızca host
var _left := 0.0
var _shutter: Node3D
var _spring: Node3D
var _pendulum: Node3D
var _bird: Node3D
var _view: Node
var _out := 0.0                # 0 içeride, 1 dışarıda
var _clock := 0.0

func setup_clock(clock_marker: LevelMarker, castle: Node3D) -> void:
	_clock_marker = clock_marker
	_castle = castle
	hazard_id = clock_marker.id
	zone = clock_marker.zone

func _ready() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.position.y = -CastleTuning.HIGH_REACH
	add_child(model)
	if ResourceLoader.exists(VIEW):
		_view = (load(VIEW) as PackedScene).instantiate()
		model.add_child(_view)
		set_process(false)
		return
	_shutter = model.find_child("shutter", true, false)
	_spring = model.find_child("bird_spring", true, false)
	_pendulum = model.find_child("pendulum", true, false)
	if ResourceLoader.exists(BIRD):
		_bird = (load(BIRD) as PackedScene).instantiate()
		_spring.get_parent().add_child(_bird)
	_pose()

## Kapağın ucundaki topuz.
func grip() -> Vector3:
	return global_transform * Vector3(0.0, 0.0, 0.75)

func on_state_changed(sudden: bool) -> void:
	if not sudden and state == WARNING:
		hub.play(&"cuckoo/whirr", global_position)
	elif not sudden and holder():
		hub.play(&"cuckoo/shut", global_position)
	if _view:
		_view.call(&"set_state", mini(state, HELD))

func become(next: int) -> void:
	super(next)
	EventBus.obstacle_state_changed.emit(hazard_id, marker.tag, mini(next, HELD))

func tick(delta: float) -> void:
	var entered := _look_inside()
	_left -= delta
	match state:
		IDLE:
			if entered:
				_left = InteractTuning.CUCKOO_WARNING
				become(WARNING)
		WARNING:
			if _left <= 0.0:
				_left = InteractTuning.CUCKOO_SONG
				become(SINGING)
				EventBus.noise_made.emit(global_position, CastleTuning.CUCKOO_NOISE, EventBus.NoiseKind.OBSTACLE, 0)
		SINGING:
			if _left <= 0.0:
				become(IDLE)

## Önüne yeni biri girdi mi? İçeride bekleyen onu bir daha ürkütmez.
func _look_inside() -> bool:
	var now: Array[int] = []
	for body in hub.bodies():
		if zone.has_point(_castle.to_local(body.global_position + Vector3.UP * 0.5)) and not hub.hiding.is_hidden(body.peer_id):
			now.append(body.peer_id)
	var entered := now.any(func(id: int) -> bool: return not _inside.has(id))
	_inside = now
	return entered

func _process(delta: float) -> void:
	_clock += delta
	_out = move_toward(_out, 1.0 if state == SINGING else 0.0, delta * 6.0)
	_pose()

func _pose() -> void:
	_pendulum.rotation.z = sin(_clock * TAU * 0.5) * 0.18
	_shutter.rotation.x = SHUTTER_OPEN * _out
	if state == WARNING:
		_shutter.rotation.x = -0.12 - 0.12 * sin(_clock * 45.0)
	_spring.scale.z = lerpf(1.0, SPRING_OUT, _out)
	if _bird:
		_bird.visible = _out > 0.0
		_bird.position = Vector3(0.0, 2.385, 0.06 + 0.30 * _spring.scale.z)
