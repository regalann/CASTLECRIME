extends Node3D
## Dinleme odası (F6): oyunun ses tepkilerini oyunsuz denemek için. Çevrende dönen oyuncunun
## boyunu kaydır, kedi ve sahip düğmelerine bas, istediğin sesi listeden çal.
## Komut satırından `-- --tour` ile hazır bir turu, `-- --sizes` ile cüceden deve bütün boyları çalar ve kapanır;
## `--mute=Music` bir yolu susturur.

const WALK_RADIUS := 2.5

## Sesin gövdede baktığı alanlar.
class Walker extends Node3D:
	var peer_id := 1
	var height := Tuning.HEIGHT_BASE
	var gait := MovementRules.Gait.WALK

class Cat extends Node3D:
	var cat_id := 0

class Loot extends Node3D:
	var item_id := 0
	var tag := &"vase_porcelain"

var _walker := Walker.new()
var _friend := Walker.new()
var _cat := Cat.new()
var _owner_body := Node3D.new()
var _loot := Loot.new()
var _walking := false
var _angle := 0.0
var _stride := 0.0

@onready var _sfx: Sfx = $GameAudio/Sfx
@onready var _box: VBoxContainer = $Panel/Scroll/Box

func _ready() -> void:
	_friend.peer_id = 2
	_put(_walker, &"players", Vector3(WALK_RADIUS, 0, 0))
	_put(_friend, &"players", Vector3(-1.5, 0, -2))
	_put(_cat, CreatureSounds.CATS, Vector3(3, 0, -4))
	_put(_owner_body, CreatureSounds.OWNER, Vector3(-6, 0, -6))
	_put(_loot, &"loot_items", Vector3(1, 0, -2))
	_build_panel()
	EventBus.castle_ready.emit(1)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mute="):
			AudioServer.set_bus_mute(AudioServer.get_bus_index(arg.trim_prefix("--mute=")), true)
	if "--tour" in OS.get_cmdline_user_args():
		_tour()
	elif "--sizes" in OS.get_cmdline_user_args():
		_sizes()

func _put(node: Node3D, group: StringName, at: Vector3) -> void:
	node.add_to_group(group)
	add_child(node)
	node.position = at

func _physics_process(delta: float) -> void:
	if not _walking:
		return
	var speed := MovementRules.top_speed(_walker.gait, _walker.height)
	_angle += speed / WALK_RADIUS * delta
	_walker.position = Vector3(cos(_angle), 0, sin(_angle)) * WALK_RADIUS
	_stride += speed * delta
	if _stride >= MovementRules.stride(_walker.gait) * _walker.height / Tuning.HEIGHT_BASE:
		_stride = 0.0
		var loudness := MovementRules.step_loudness(_walker.gait, _walker.height)
		EventBus.noise_made.emit(_walker.position, loudness, EventBus.NoiseKind.STEP, 1)

# --- Panel ---

func _build_panel() -> void:
	_title("Yürüyen oyuncunun boyu")
	var slider := HSlider.new()
	slider.min_value = Tuning.HEIGHT_MIN
	slider.max_value = Tuning.HEIGHT_MAX
	slider.step = 0.05
	slider.value = _walker.height
	slider.value_changed.connect(func(value: float) -> void: _walker.height = value)
	_box.add_child(slider)
	_button("Yürü / dur", func() -> void: _walking = not _walking)
	for gait: String in MovementRules.Gait:
		_button("Yürüyüş: " + gait, func() -> void: _walker.gait = MovementRules.Gait[gait])
	_button("Mırıldan", func() -> void: EventBus.humming_changed.emit(1, true))
	_button("Sus", func() -> void: EventBus.humming_changed.emit(1, false))
	_title("Oyun")
	for phase: String in EventBus.Phase:
		_button(phase, EventBus.phase_changed.emit.bind(EventBus.Phase[phase], 1))
	_title("Kedi")
	for state: String in EventBus.CatState:
		_button(state, EventBus.cat_state_changed.emit.bind(0, EventBus.CatState[state]))
	_title("Şato sahibi")
	for state: String in EventBus.OwnerState:
		_button(state, EventBus.owner_state_changed.emit.bind(EventBus.OwnerState[state]))
	_title("Bütün sesler")
	for cue in SoundBank.CUES:
		_button(cue, _sfx.play.bind(cue, Vector3(0, 1, -3)))

func _title(text: String) -> void:
	var label := Label.new()
	label.text = text
	_box.add_child(label)

func _button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.set_meta(&"sound", &"")
	button.pressed.connect(action)
	_box.add_child(button)

# --- Tur ---

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _tour() -> void:
	await _wait(3.0)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	_walking = true
	await _wait(8.0)
	EventBus.height_flow_started.emit(2, 1)
	await _change_height(Tuning.HEIGHT_MAX, 3.4)
	EventBus.height_flow_stopped.emit(2, 1, EventBus.HeightStop.RECEIVER_AT_MAX)
	await _wait(5.0)
	EventBus.height_flow_started.emit(1, 2)
	await _change_height(Tuning.HEIGHT_MIN, 5.0)
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.GIVER_AT_MIN)
	await _wait(4.0)
	EventBus.noise_made.emit(_loot.position, 8.0, EventBus.NoiseKind.ITEM, 0)
	EventBus.cat_state_changed.emit(0, EventBus.CatState.STIRRING)
	await _wait(2.5)
	EventBus.cat_state_changed.emit(0, EventBus.CatState.CHASING)
	await _wait(7.0)
	EventBus.cat_state_changed.emit(0, EventBus.CatState.SLEEPING)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	_walking = false
	await _wait(1.5)
	EventBus.sound_requested.emit(&"hide/wardrobe", Vector3(0, 1, -1))
	EventBus.hide_entered.emit(0, 1)
	var walk := create_tween()
	walk.tween_property(_owner_body, ^"position", Vector3(0, 0, -1.5), 9.0)
	walk.tween_property(_owner_body, ^"position", Vector3(6, 0, -8), 6.0)
	await walk.finished
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	EventBus.hide_exited.emit(0, 1)
	await _wait(3.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	await _wait(7.0)
	EventBus.item_secured.emit(0, 90)
	await _wait(1.0)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	await _wait(6.0)
	get_tree().quit()

## Her boyda biraz yürür, sonra normal boydan deve büyür.
func _sizes() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	_walking = true
	for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, 4.5, Tuning.HEIGHT_MAX]:
		_walker.height = height
		await _wait(6.0)
	_walker.height = Tuning.HEIGHT_BASE
	EventBus.height_flow_started.emit(2, 1)
	await _change_height(Tuning.HEIGHT_MAX, 12.0)
	EventBus.height_flow_stopped.emit(2, 1, EventBus.HeightStop.RELEASED)
	await _wait(5.0)
	get_tree().quit()

func _change_height(to: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_walker, ^"height", to, seconds)
	await tween.finished
