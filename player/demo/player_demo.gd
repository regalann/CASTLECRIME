extends Node3D
## Fizik deneme odası. Yalnızca geliştirme içindir; asıl tuşlar ve kamera `gameplay/` içindedir.
## WASD yürü, Shift koş, Ctrl çömel, Boşluk zıpla, fare bak, Esc fareyi bırak.
## Boy yalnızca iki oyuncu arasında geçer: arkadaşın 2 m yakınındayken Q ona verir, E ondan alır.
## Engeller: 1 suyu yükseltir ve çeker, 2 rüzgârı açıp kapatır, 3 seni yaratık tutmuş gibi durdurup bırakır.

const WALL := Color(0.45, 0.47, 0.55)

@onready var player: PlayerBody = $Player
@onready var friend: PlayerBody = $Friend
@onready var pivot: Node3D = $Pivot
@onready var label: Label = $Label

var _water: WaterZone
var _water_view: MeshInstance3D
var _wind: WindZone
var _grabbed := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_box(Vector3(0, -0.5, -3.5), Vector3(30, 1, 23), Color(0.3, 0.31, 0.36))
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
	_build_zones()
	EventBus.noise_made.connect(func(_at: Vector3, loudness: float, kind: EventBus.NoiseKind, _id: int) -> void:
		label.set_meta("noise", "%s %.2f" % [EventBus.NoiseKind.keys()[kind], loudness]))

func _build_zones() -> void:
	_floor_zone(&"creaky_floor", Vector3(-6, 0, 3), Color(0.5, 0.33, 0.2))
	_floor_zone(&"gold_floor", Vector3(-10, 0, 3), Color(0.95, 0.78, 0.2))
	# Güneyde 2 m çukur mahzen; içine basamakla inilir.
	_box(Vector3(0, -2.5, 14), Vector3(30, 1, 12), Color(0.25, 0.27, 0.32))
	for i in 9:
		_box(Vector3(0, -2.0 + 0.1 * (i + 1), 8.0 + 0.15 * (9 - i)), Vector3(3, 0.2 * (i + 1), 0.3 * (9 - i)), WALL)
	_water = WaterZone.new()
	_water.size = Vector3(30, 2, 12)
	_water.position = Vector3(0, -2, 14)
	add_child(_water)
	_water_view = _mesh(Vector3(30, 0.02, 12), Color(0.2, 0.5, 0.9, 0.45))
	(_water_view.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	add_child(_water_view)
	# Doğuya esen rüzgâr ve arkasına saklanılacak bir sütun.
	_wind = WindZone.new()
	_wind.size = Vector3(9, 4, 8)
	_wind.position = Vector3(9.5, 0, 3)
	_wind.rotation.y = -PI / 2.0
	add_child(_wind)
	_box(Vector3(8, 1.5, 3), Vector3(0.6, 3, 0.6), WALL)

func _floor_zone(tag: StringName, at: Vector3, color: Color) -> void:
	var ground := FloorZone.new()
	ground.tag = tag
	ground.size = Vector3(3, 0.3, 6)
	ground.position = at
	add_child(ground)
	var view := _mesh(Vector3(3, 0.02, 6), color)
	view.position = at
	add_child(view)

func _toggle(key: Key) -> void:
	match key:
		KEY_1:
			_water.target_depth = 0.0 if _water.target_depth > 0.0 else CastleTuning.TIDE_DEPTH
		KEY_2:
			_wind.active = not _wind.active
		KEY_3:
			_grabbed = not _grabbed
			if _grabbed:
				EventBus.player_grabbed.emit(player.peer_id, 0)
			else:
				EventBus.player_released.emit(player.peer_id)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotation.y -= event.relative.x * 0.003
		pivot.rotation.x = clampf(pivot.rotation.x - event.relative.y * 0.003, -1.2, 0.6)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and not event.echo:
		_toggle(event.physical_keycode)

func _physics_process(delta: float) -> void:
	var held := func(key: Key) -> float: return float(Input.is_physical_key_pressed(key))
	player.move_input = Vector2(held.call(KEY_D) - held.call(KEY_A), held.call(KEY_S) - held.call(KEY_W))
	player.wants_run = Input.is_physical_key_pressed(KEY_SHIFT)
	player.wants_crouch = Input.is_physical_key_pressed(KEY_CTRL)
	player.wants_jump = Input.is_physical_key_pressed(KEY_SPACE)
	player.holds_jump = player.wants_jump
	if Input.is_physical_key_pressed(KEY_Q):
		_give(player, friend, delta)
	elif Input.is_physical_key_pressed(KEY_E):
		_give(friend, player, delta)

func _give(giver: PlayerBody, receiver: PlayerBody, delta: float) -> void:
	if giver.global_position.distance_to(receiver.global_position) > Tuning.TRANSFER_RANGE:
		return
	var heights := HeightRules.transfer(giver.height, receiver.height, Tuning.TRANSFER_RATE * delta)
	EventBus.height_changed.emit(giver.peer_id, heights[0])
	EventBus.height_changed.emit(receiver.peer_id, heights[1])

func _process(_delta: float) -> void:
	pivot.global_position = player.global_position + Vector3.UP * player.eye_height()
	pivot.rotation.y = player.rotation.y
	_water_view.position = Vector3(_water.position.x, _water.surface_y(), _water.position.z)
	_water_view.visible = _water.depth > 0.0
	label.text = "boy %.2f m   arkadaş %.2f m   gövde %.2f m   hız %.1f m/sn   uzanma %.2f m   son ses: %s\n%s   su %.2f m   rüzgâr %s   itiş %.1f m/sn   zemin %s%s" % [
		player.height, friend.height, player.body_height, player.velocity.length(), player.reach(), label.get_meta("noise", "-"),
		MovementRules.Gait.keys()[player.gait], player.water_depth(), "açık" if _wind.active else "kapalı",
		player.outside_push.length(), player.floor_tag(), "   TUTULDUN" if _grabbed else ""]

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
