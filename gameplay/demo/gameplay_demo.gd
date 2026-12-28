extends Node3D
## Tek kişilik deneme odası: godot --path . res://gameplay/demo/gameplay_demo.tscn
## Tab ile gövdeler arasında geçilir; böylece bir arkadaşa boy verip sonra onunla oynayabilirsin.
## Buradaki yazılar geliştirici içindir, oyuna girmez.

const Player := preload("res://player/player.tscn")
const Rig := preload("res://gameplay/player_rig.tscn")
const SHELF_ITEM_HEIGHT := 2.6
const COLORS: Array[Color] = [Color("d9803f"), Color("4f8fc0"), Color("7aa35a")]

var bodies: Array[PlayerBody] = []
var rig: PlayerRig
var active := 0
var _target := 0
var _last := ""
var _label := Label.new()
var _item: MeshInstance3D

func _ready() -> void:
	_build_room()
	add_child(HeightTransfer.new())
	for i in 3:
		var body: PlayerBody = Player.instantiate()
		body.peer_id = i + 1
		body.position = Vector3(i * 1.0 - 1.0, 0.05, 1.3 if i == 1 else 0.0)
		add_child(body)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = COLORS[i]
		_mesh(body).material_override = paint
		bodies.append(body)
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.position = Vector2(20, 16)
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)
	var dot := ColorRect.new()
	dot.size = Vector2(4, 4)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	layer.add_child(dot)
	EventBus.height_target_changed.connect(func(id: int) -> void: _target = id)
	EventBus.height_flow_started.connect(func(_g: int, r: int) -> void: _last = "%d. arkadaşa boy veriliyor" % r)
	EventBus.height_flow_stopped.connect(func(_g: int, _r: int, why: EventBus.HeightStop) -> void:
		_last = {
			EventBus.HeightStop.RELEASED: "Bırakıldı",
			EventBus.HeightStop.OUT_OF_RANGE: "Uzaklaştınız ya da araya duvar girdi",
			EventBus.HeightStop.GIVER_AT_MIN: "Daha fazla kısalamazsın",
			EventBus.HeightStop.RECEIVER_AT_MAX: "Arkadaşın en uzun hâlinde",
			EventBus.HeightStop.UNAVAILABLE: "Şu an verilemiyor",
		}[why])
	_control(1)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _control(index: int) -> void:
	if rig:
		rig.controls_enabled = false
		_mesh(bodies[active]).show()
		rig.free()
	active = index
	rig = Rig.instantiate()
	bodies[index].add_child(rig)
	_mesh(bodies[index]).hide()

func _mesh(body: Node) -> MeshInstance3D:
	return body.get_node(^"Placeholder")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB:
		_control((active + 1) % bodies.size())
	elif event.is_action_pressed(Controls.PAUSE):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	var me := bodies[active]
	var can_reach := HeightRules.reach(me.height) >= SHELF_ITEM_HEIGHT
	_item.material_override.emission_enabled = can_reach
	_label.text = "\n".join([
		"Sen: %d. oyuncu, %.2f m   hız x%.2f   adım sesi x%.2f   ses perdesi x%.2f" % [me.peer_id, me.height,
				HeightRules.speed_mult(me.height), HeightRules.step_noise_mult(me.height), HeightRules.voice_pitch(me.height)],
		"Boylar: " + "  ".join(bodies.map(func(b: PlayerBody) -> String: return "%d: %.2f m" % [b.peer_id, b.height])),
		"Raftaki altın (%.2f m): %s" % [SHELF_ITEM_HEIGHT, "uzanabilirsin" if can_reach else "boyun yetmiyor"],
		("Sağ tıkı basılı tut: %d. arkadaşa boy ver" % _target) if _target else "Boy vermek için yakındaki arkadaşına bak",
		_last,
		"WASD yürü, Shift koş, Ctrl çömel, Boşluk zıpla, Tab başka oyuncuya geç, Esc fareyi bırak",
	])

func _build_room() -> void:
	_box(Vector3(12, 0.2, 12), Vector3(0, -0.1, 0), Color("6b5a4a"))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.2, 4, 12), Vector3(6 * side, 2, 0), Color("8a7f72"))
		_box(Vector3(12, 4, 0.2), Vector3(0, 2, 6 * side), Color("8a7f72"))
	_box(Vector3(2, 0.1, 0.6), Vector3(0, SHELF_ITEM_HEIGHT - 0.2, -5.6), Color("4a3626"))
	_item = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.15
	ball.height = 0.3
	_item.mesh = ball
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("d4a62a")
	gold.emission = Color("ffcc33")
	_item.material_override = gold
	_item.position = Vector3(0, SHELF_ITEM_HEIGHT, -5.6)
	add_child(_item)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8b8a8")
	env.environment.ambient_light_energy = 0.5
	add_child(env)

func _box(size: Vector3, at: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = BoxMesh.new()
	visual.mesh.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	visual.material_override = paint
	body.position = at
	body.add_child(shape)
	body.add_child(visual)
	add_child(body)
