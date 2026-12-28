extends Node3D
## Kediyi ve şato sahibini tek başına denemek için: godot --path . res://ai/demo/ai_demo.tscn
## Üç hırsız var, Tab ile aralarında geçilir. Süt, saklanma ve zindan burada düğmeyle taklit edilir;
## gerçekleri interact/ klasöründedir. Yazılar geliştirici içindir, oyuna girmez.

const Player := preload("res://player/player.tscn")
const Rig := preload("res://gameplay/player_rig.tscn")
const COLORS: Array[Color] = [Color("d9803f"), Color("4f8fc0"), Color("7aa35a")]
const MILK_MODEL := "res://assets/props/cat_bowl_milk.glb"
const HIDE_REACH := 2.2
const SPAWN := Vector3(27.5, 0.05, 22.5)

var bodies: Array[PlayerBody] = []
var rig: PlayerRig
var active := 0

var _meter := 0.0
var _events: Array[String] = []
var _hidden: Dictionary[int, int] = {}
var _bowls: Dictionary[int, Node3D] = {}
var _label := Label.new()

@onready var _castles: CastleLoader = $Castles
@onready var _creatures: Creatures = $Creatures

func _ready() -> void:
	_build_light()
	var director := GameDirector.new()
	director.save_path = "user://ai_demo_save.json"
	director.castles = _castles
	EventBus.castle_ready.connect(_on_castle_ready)
	EventBus.noise_meter_changed.connect(func(value: float) -> void: _meter = value)
	EventBus.cat_state_changed.connect(func(_id: int, s: EventBus.CatState) -> void: _note("Kedi: " + EventBus.CatState.find_key(s)))
	EventBus.owner_state_changed.connect(func(s: EventBus.OwnerState) -> void: _note("Sahip: " + EventBus.OwnerState.find_key(s)))
	EventBus.drop_forced.connect(func(id: int) -> void: _note("Kedi %d. oyuncuya elindekini düşürttü" % id))
	EventBus.bait_finished.connect(func(id: int) -> void: _bowls[id].queue_free())
	EventBus.player_caught.connect(_on_player_caught)
	add_child(director)
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.position = Vector2(20, 16)
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)

func _on_castle_ready(_day: int) -> void:
	for i in 3:
		var body: PlayerBody = Player.instantiate()
		body.peer_id = i + 1
		body.position = SPAWN + Vector3(-1.2 * i, 0, 0)
		body.rotation.y = -PI / 2.0
		add_child(body)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = COLORS[i]
		(body.get_node(^"Placeholder") as MeshInstance3D).material_override = paint
		bodies.append(body)
	_control(0)
	EventBus.phase_advance_requested.emit()

func _control(index: int) -> void:
	if rig:
		rig.controls_enabled = false
		bodies[active].get_node(^"Placeholder").show()
		rig.free()
	active = index
	rig = Rig.instantiate()
	bodies[index].add_child(rig)
	bodies[index].get_node(^"Placeholder").hide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if bodies.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_TAB: _control((active + 1) % bodies.size())
		KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		KEY_M: _put_milk()
		KEY_H: _toggle_hiding()
		KEY_T: _shout()
		KEY_K: EventBus.noise_made.emit(_me().global_position, Tuning.METER_MAX, EventBus.NoiseKind.ITEM, 0)
		KEY_F: EventBus.player_freed.emit(_me().peer_id)

func _me() -> PlayerBody:
	return bodies[active]

func _put_milk() -> void:
	var id := 1000 + _bowls.size()
	var at := _me().global_position - _me().global_basis.z
	_bowls[id] = (load(MILK_MODEL) as PackedScene).instantiate()
	add_child(_bowls[id])
	_bowls[id].global_position = at
	EventBus.bait_placed.emit(id, &"milk", at)

func _shout() -> void:
	EventBus.noise_made.emit(_me().global_position, Tuning.VOICE_SHOUT, EventBus.NoiseKind.VOICE, _me().peer_id)

func _toggle_hiding() -> void:
	var me := _me()
	if _hidden.has(me.peer_id):
		_leave_spot(me)
		return
	for marker in _castles.castle.markers(LevelMarker.Kind.HIDE):
		if marker.global_position.distance_to(me.global_position) <= HIDE_REACH and me.height <= marker.max_height:
			_hidden[me.peer_id] = marker.id
			me.movement_enabled = false
			EventBus.hide_entered.emit(marker.id, me.peer_id)
			return
	_note("Yakında sığacağın bir yer yok")

func _leave_spot(body: PlayerBody) -> void:
	var spot := _hidden[body.peer_id]
	_hidden.erase(body.peer_id)
	body.movement_enabled = true
	EventBus.hide_exited.emit(spot, body.peer_id)

func _on_player_caught(id: int) -> void:
	_note("%d. oyuncu zindana atıldı" % id)
	var body := bodies[id - 1]
	if _hidden.has(id):
		_leave_spot(body)
	body.teleport(_castles.castle.markers(LevelMarker.Kind.CELL)[0].global_position)

func _note(text: String) -> void:
	_events.append(text)
	_events = _events.slice(-6)

func _process(_delta: float) -> void:
	if bodies.is_empty():
		_label.text = "Şato kuruluyor..."
		return
	var me := _me()
	_label.text = "\n".join([
		"%d. oyuncu, %.2f m%s" % [me.peer_id, me.height, "  (saklanıyor)" if _hidden.has(me.peer_id) else ""],
		"Gürültü %d / 100" % roundi(_meter),
		"Kedi: %s   kulağı %.1f / %.1f" % [EventBus.CatState.find_key(_creatures.cats[0].state), _creatures.cats[0].ear.alert, Tuning.CAT_WAKE_AT],
		"Sahip: %s" % EventBus.OwnerState.find_key(_creatures.castle_owner.state),
		"\n".join(_events),
		"WASD, Shift koş, Ctrl çömel, sağ tık boy ver, Tab oyuncu değiştir",
		"M süt koy, H saklan veya çık, T bağır, K sahibi uyandır, F zindandan çık",
	])

func _build_light() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.10, 0.12, 0.22)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.85, 0.8)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 35, 0)
	moon.light_energy = 0.6
	add_child(moon)
