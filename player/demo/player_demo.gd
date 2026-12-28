extends Node3D
## Fizik deneme odası. Yalnızca geliştirme içindir; asıl tuşlar ve kamera `gameplay/` içindedir.
## WASD yürü, Shift koş, Ctrl çömel, Boşluk zıpla, Q kısal, E uza, fare bak, Esc fareyi bırak.

const WALL := Color(0.45, 0.47, 0.55)

@onready var player: PlayerBody = $Player
@onready var pivot: Node3D = $Pivot
@onready var label: Label = $Label

var height := Tuning.HEIGHT_BASE

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_box(Vector3(0, -0.5, 0), Vector3(30, 1, 30), Color(0.3, 0.31, 0.36))
	for i in 8: # merdiven ve sahanlık
		_box(Vector3(-6, 0.1 * (i + 1), -3.0 - 0.3 * i - 2.0), Vector3(2.5, 0.2 * (i + 1), 4), WALL)
	# Alçak tünel: 1,30 m
	_box(Vector3(-2, 1.8, -5), Vector3(2.4, 1.0, 4), WALL)
	_box(Vector3(-3.0, 0.65, -5), Vector3(0.4, 1.3, 4), WALL)
	_box(Vector3(-1.0, 0.65, -5), Vector3(0.4, 1.3, 4), WALL)
	# Dar geçit: 50 cm
	_box(Vector3(1.0, 1.5, -5), Vector3(1.5, 3, 3), WALL)
	_box(Vector3(3.0, 1.5, -5), Vector3(1.5, 3, 3), WALL)
	# Yüksek raf: 2,60 m
	_box(Vector3(6, 1.3, -5), Vector3(2, 2.6, 1), WALL)
	_loot(Vector3(6, 2.8, -4.8), 0.35, 1.0, Color(0.95, 0.75, 0.2))
	_loot(Vector3(2, 0.25, 0), 0.4, 3.0, Color(0.7, 0.45, 0.25))
	_loot(Vector3(4, 0.5, 0), 0.9, 60.0, Color(0.4, 0.25, 0.15))
	EventBus.noise_made.connect(func(_at: Vector3, loudness: float, kind: EventBus.NoiseKind, _id: int) -> void:
		label.set_meta("noise", "%s %.2f" % [EventBus.NoiseKind.keys()[kind], loudness]))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotation.y -= event.relative.x * 0.003
		pivot.rotation.x = clampf(pivot.rotation.x - event.relative.y * 0.003, -1.2, 0.6)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	var held := func(key: Key) -> float: return float(Input.is_physical_key_pressed(key))
	player.move_input = Vector2(held.call(KEY_D) - held.call(KEY_A), held.call(KEY_S) - held.call(KEY_W))
	player.wants_run = Input.is_physical_key_pressed(KEY_SHIFT)
	player.wants_crouch = Input.is_physical_key_pressed(KEY_CTRL)
	player.wants_jump = Input.is_physical_key_pressed(KEY_SPACE)
	var change: float = held.call(KEY_E) - held.call(KEY_Q)
	if change != 0.0:
		height = clampf(height + change * Tuning.TRANSFER_RATE * delta, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
		EventBus.height_changed.emit(player.peer_id, height)

func _process(_delta: float) -> void:
	pivot.global_position = player.global_position + Vector3.UP * player.eye_height()
	pivot.rotation.y = player.rotation.y
	label.text = "boy %.2f m   gövde %.2f m   hız %.1f m/sn   uzanma %.2f m   son ses: %s" % [
		player.height, player.body_height, player.velocity.length(), player.reach(), label.get_meta("noise", "-")]

func _mesh(size: Vector3, color: Color) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = BoxMesh.new()
	view.mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	view.material_override = material
	return view

func _collision(size: Vector3) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	node.shape = BoxShape3D.new()
	node.shape.size = size
	return node

func _box(at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(_collision(size))
	body.add_child(_mesh(size, color))
	add_child(body)

func _loot(at: Vector3, size: float, mass: float, color: Color) -> void:
	var item := LootBody.new()
	item.mass = mass
	item.position = at
	item.add_child(_collision(Vector3.ONE * size))
	item.add_child(_mesh(Vector3.ONE * size, color))
	add_child(item)
