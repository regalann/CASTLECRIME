class_name PlayerRig
extends Node3D
## Yerel oyuncunun gözü ve elleri: girdiyi okur, birinci şahıs kamerayı taşır, boy verme isteğini gönderir.
## Yalnızca bu makinedeki oyuncunun gövdesine çocuk olarak eklenir (player_rig.tscn).
## Gövdeye yazdıkları: move_input, wants_run, wants_crouch, wants_jump, rotation.y.
## Gövdeden okudukları: peer_id, height, body_height, velocity, is_on_floor(), eye_height().

@onready var camera: Camera3D = $Camera

## Menü, zindan ya da saklanma sırasında kapatılır; kapalıyken gövde durur, aktarım biter.
var controls_enabled := true:
	set(value):
		controls_enabled = value
		if not value and is_node_ready():
			_release_all()

var _body: CharacterBody3D
var _turn_left := 0.0   # farenin istediği, gövdenin henüz yapmadığı dönüş (radyan)
var _pitch := 0.0
var _bob_phase := 0.0
var _bob_weight := 0.0
var _crouch_on := false
var _run_on := false
var _target := 0        # bakılan, boy verilebilecek arkadaş
var _giving_to := 0

func _ready() -> void:
	Controls.ensure_actions()
	camera.fov = Tuning.CAMERA_FOV
	_body = get_parent() as CharacterBody3D
	if _body == null:  # sahne tek başına açıldı
		process_mode = PROCESS_MODE_DISABLED
		return
	EventBus.height_flow_stopped.connect(_on_flow_stopped)

func _exit_tree() -> void:
	_stop_giving()

func _notification(what: int) -> void:
	# Pencere arka plana geçince bırakma olayı gelmez; tuş basılı kalmasın.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _body:
		_release_all()

func look_direction() -> Vector3:
	return -camera.global_basis.z

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn: Vector2 = event.screen_relative * deg_to_rad(Controls.mouse_sensitivity)
		_add_look(turn)
	elif event.is_action_pressed(Controls.JUMP):
		_body.wants_jump = true
	elif event.is_action_pressed(Controls.CROUCH) and Controls.crouch_toggles:
		_crouch_on = not _crouch_on
	elif event.is_action_pressed(Controls.RUN) and Controls.run_toggles:
		_run_on = not _run_on
	elif event.is_action_pressed(Controls.GIVE_HEIGHT) and _target != 0:
		_giving_to = _target
		EventBus.height_give_requested.emit(_body.peer_id, _giving_to)

func _add_look(turn: Vector2) -> void:
	var backlog := deg_to_rad(Tuning.TURN_BACKLOG_MAX)
	_turn_left = clampf(_turn_left - turn.x, -backlog, backlog)
	var limit := deg_to_rad(Tuning.PITCH_LIMIT)
	_pitch = clampf(_pitch + (turn.y if Controls.invert_y else -turn.y), -limit, limit)

func _process(delta: float) -> void:
	if controls_enabled:
		var stick := Input.get_vector(Controls.LOOK_LEFT, Controls.LOOK_RIGHT, Controls.LOOK_UP, Controls.LOOK_DOWN)
		if stick != Vector2.ZERO:
			_add_look(stick * stick.length() * deg_to_rad(Tuning.GAMEPAD_LOOK_SPEED) * delta)
	var step := LookRules.turn_step(_turn_left, _body.height, delta)
	_turn_left -= step
	_body.rotation.y = wrapf(_body.rotation.y + step, -PI, PI)
	camera.rotation.x = _pitch
	_move_eye(delta)

func _move_eye(delta: float) -> void:
	var speed := Vector2(_body.velocity.x, _body.velocity.z).length() if _body.is_on_floor() else 0.0
	_bob_phase = fmod(_bob_phase + speed * delta / LookRules.stride(_body.height), 1.0)
	_bob_weight = move_toward(_bob_weight, clampf(speed / Tuning.SPEED_WALK, 0.0, 1.0), delta * 5.0)
	var bob := sin(_bob_phase * TAU) * LookRules.head_bob(_body.height) * _bob_weight * Controls.head_bob_scale
	camera.position.y = _body.eye_height() + bob

func _physics_process(_delta: float) -> void:
	if not controls_enabled:
		return
	_body.move_input = Input.get_vector(Controls.MOVE_LEFT, Controls.MOVE_RIGHT, Controls.MOVE_FORWARD, Controls.MOVE_BACK)
	if _body.move_input == Vector2.ZERO:
		_run_on = false
	_body.wants_run = _run_on if Controls.run_toggles else Input.is_action_pressed(Controls.RUN)
	_body.wants_crouch = _crouch_on if Controls.crouch_toggles else Input.is_action_pressed(Controls.CROUCH)
	_update_target()
	if _giving_to != 0 and (not Input.is_action_pressed(Controls.GIVE_HEIGHT) or not _still_aiming()):
		_stop_giving()

func _update_target() -> void:
	var best := 0
	var best_miss := Tuning.TRANSFER_AIM_RADIUS
	for other in get_tree().get_nodes_in_group(HeightTransfer.PLAYERS):
		if other == _body:
			continue
		var miss := _miss(other)
		if miss > best_miss or _distance(other) > Tuning.TRANSFER_RANGE:
			continue
		if TransferRules.wall_between(get_world_3d().direct_space_state, camera.global_position,
				other.global_position + Vector3.UP * other.body_height * 0.7):
			continue
		best = other.peer_id
		best_miss = miss
	if best != _target:
		_target = best
		EventBus.height_target_changed.emit(_target)

func _still_aiming() -> bool:
	for other in get_tree().get_nodes_in_group(HeightTransfer.PLAYERS):
		if other.peer_id == _giving_to:
			return _miss(other) <= Tuning.TRANSFER_KEEP_AIM_RADIUS
	return false

func _miss(other: Node3D) -> float:
	return TransferRules.aim_miss(camera.global_position, look_direction(), other.global_position, other.body_height)

func _distance(other: Node3D) -> float:
	return TransferRules.body_distance(_body.global_position, _body.body_height, other.global_position, other.body_height)

func _stop_giving() -> void:
	if _giving_to == 0:
		return
	_giving_to = 0
	EventBus.height_give_requested.emit(_body.peer_id, 0)

func _on_flow_stopped(giver: int, receiver: int, _reason: EventBus.HeightStop) -> void:
	if giver == _body.peer_id and receiver == _giving_to:
		_giving_to = 0  # yeniden vermek için tuşa yeniden basılır

func _release_all() -> void:
	_stop_giving()
	_turn_left = 0.0
	_run_on = false
	_body.move_input = Vector2.ZERO
	_body.wants_run = false
	_body.wants_jump = false
	if _target != 0:
		_target = 0
		EventBus.height_target_changed.emit(0)
