class_name DevWalker
extends CharacterBody3D
## Bölümü gezmek için geçici oyuncu. Gerçek oyuncu fizik masasının `player/` klasöründedir.
## WASD yürü, Shift koş, C çömel, fare bak, Esc fareyi bırak.
## Kimse kendi başına uzayıp kısalamaz: Q arkadaşına boy verir, E arkadaşı sana verir, F onu yanına çağırır.

## En kısa ve en uzun oyuncunun gövde yarıçapı ile çömelme oranı; fizik masasının ölçüleri.
const RADIUS := [0.22, 0.38]
const CROUCH := 0.6
const MOUSE_SPEED := 0.0025

var height := Tuning.HEIGHT_BASE:
	set(v):
		height = clampf(v, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
		_apply_height()

var crouching := false:
	set(v):
		crouching = v
		_apply_height()

## Boy alışverişi yapılan arkadaş. Arkadaşın kendisinde boştur ve tuşlara uymaz.
var friend: DevWalker

## Boş değilse klavye yerine bu yöne yürür; testler kullanır.
var auto_direction := Vector3.ZERO
var _capsule := CapsuleShape3D.new()
var _shape := CollisionShape3D.new()
var _camera := Camera3D.new()

func _init() -> void:
	collision_layer = 2
	_shape.shape = _capsule
	add_child(_shape)
	add_child(_camera)
	_apply_height()

func _ready() -> void:
	if friend and DisplayServer.get_name() != "headless":
		_camera.make_current()

func _apply_height() -> void:
	var body := height * (CROUCH if crouching else 1.0)
	_capsule.radius = remap(clampf(height, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_TALL), Tuning.HEIGHT_SMALL, Tuning.HEIGHT_TALL, RADIUS[0], RADIUS[1])
	_capsule.height = body
	_shape.position.y = body / 2.0
	_camera.position.y = body - 0.12

## Bu oyuncu yakındaki `other` oyuncusuna boy verir. Toplam boy değişmez; alanın başı tavana değerse geçmez.
func give_to(other: DevWalker, amount: float) -> void:
	if position.distance_to(other.position) > Tuning.TRANSFER_RANGE:
		return
	if other.test_move(other.global_transform, Vector3.UP * 0.05):
		return
	var result := HeightRules.transfer(height, other.height, amount)
	height = result[0]
	other.height = result[1]

func _unhandled_input(event: InputEvent) -> void:
	if friend == null:
		return
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SPEED)
		_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * MOUSE_SPEED, -1.5, 1.5)

func _physics_process(delta: float) -> void:
	var direction := auto_direction
	if direction == Vector3.ZERO and friend:
		var x := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		var z := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		direction = (basis * Vector3(x, 0, z)).normalized()
	if friend:
		if Input.is_physical_key_pressed(KEY_Q):
			give_to(friend, Tuning.TRANSFER_RATE * delta)
		if Input.is_physical_key_pressed(KEY_E):
			friend.give_to(self, Tuning.TRANSFER_RATE * delta)
		if Input.is_physical_key_pressed(KEY_F):
			friend.position = position
	if friend and auto_direction == Vector3.ZERO:
		var wants := Input.is_physical_key_pressed(KEY_C)
		if wants or not crouching or not test_move(global_transform, Vector3.UP * height * (1.0 - CROUCH)):
			crouching = wants
	var speed := Tuning.SPEED_RUN if friend and Input.is_physical_key_pressed(KEY_SHIFT) else Tuning.SPEED_WALK
	if crouching:
		speed = Tuning.SPEED_CROUCH
	speed *= HeightRules.speed_mult(height)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	move_and_slide()
