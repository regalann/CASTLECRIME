extends CharacterBody3D
## player/ klasörü main'e girene kadar deneme odası ve testler için yedek gövde.
## make() gerçek gövde varsa onu verir; o girince bu dosya silinebilir.

const REAL := "res://player/player.tscn"

static func make(id: int, at: Vector3) -> CharacterBody3D:
	var body: CharacterBody3D
	if ResourceLoader.exists(REAL):
		body = load(REAL).instantiate()
	else:
		body = load("res://gameplay/demo/fake_body.gd").new()
	body.peer_id = id
	body.position = at
	return body

@export var peer_id := 1
var height := Tuning.HEIGHT_BASE
var body_height := Tuning.HEIGHT_BASE
var move_input := Vector2.ZERO
var wants_run := false
var wants_crouch := false
var wants_jump := false

var _shape := CapsuleShape3D.new()
var _mesh := CapsuleMesh.new()
var _collision := CollisionShape3D.new()
var _visual := MeshInstance3D.new()

func _ready() -> void:
	add_to_group(HeightTransfer.PLAYERS)
	_shape.radius = 0.3
	_mesh.radius = 0.3
	_collision.shape = _shape
	_visual.mesh = _mesh
	_visual.name = "Placeholder"
	add_child(_collision)
	add_child(_visual)
	EventBus.height_changed.connect(func(id: int, h: float) -> void:
		if id == peer_id:
			height = h)

func eye_height() -> float:
	return body_height - 0.12

func _physics_process(delta: float) -> void:
	var goal := height * (0.6 if wants_crouch else 1.0)
	body_height = lerpf(body_height, goal, 1.0 - exp(-delta * 12.0))
	_shape.height = body_height
	_mesh.height = body_height
	_collision.position.y = body_height * 0.5
	_visual.position.y = body_height * 0.5
	var speed := Tuning.SPEED_CROUCH if wants_crouch else (Tuning.SPEED_RUN if wants_run else Tuning.SPEED_WALK)
	var want := global_basis * Vector3(move_input.x, 0.0, move_input.y) * speed * HeightRules.speed_mult(height)
	velocity.x = move_toward(velocity.x, want.x, 20.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 20.0 * delta)
	velocity.y -= 9.8 * delta
	if wants_jump and is_on_floor():
		velocity.y = 4.0
	move_and_slide()
