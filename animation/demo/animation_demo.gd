extends Node3D
## Bütün hareketleri sırayla gösterir. Sağ/sol ok: bölüm. Yukarı/aşağı ok: ortadaki hırsızın boyu.
## Bölümler kendiliğinden ilerler; boşluk durdurur.

const THIEF := preload("res://animation/thief_player.tscn")
const OWNER := preload("res://animation/owner_view.tscn")
const CAT := preload("res://animation/cat_view.tscn")
const HEIGHTS: Array[float] = [1.0, 1.85, 2.7]
## Sınır kalkınca gelen boylar: cüce, kapıdan çömelerek geçen ve beş kişilik ekibin devi. {boy, yeri, döndüğü çember}
const EXTREMES: Array[Vector3] = [Vector3(0.5, -4.5, 0.5), Vector3(4.4, -0.5, 1.6), Vector3(7.25, 5.0, 2.4)]
const GAP := 2.7

## {yazı, süre, işlev}. İşlev bölümün başında bir kez çağrılır, await kullanabilir.
var _sections: Array[Array] = [
	["Yürüyüş", 5.0, _show_walk.bind(false, false)],
	["Koşu", 5.0, _show_walk.bind(true, false)],
	["Sessiz yürüyüş", 5.0, _show_walk.bind(false, true)],
	["Zıplama", 4.0, _show_jump],
	["Boy aktarımı", 6.5, _show_transfer],
	["Cüce, 4,40 m ve dev: yürüyüş", 6.0, _show_extremes.bind(false, false)],
	["Cüce, 4,40 m ve dev: koşu", 5.0, _show_extremes.bind(true, false)],
	["Cüce, 4,40 m ve dev: sessiz yürüyüş", 5.0, _show_extremes.bind(false, true)],
	["Dev, cüceye boy verir", 9.0, _show_giant_transfer],
	["Ev sahibi uyandı!", 2.5, _show_clips.bind([&"startle"])],
	["Taşıma, uzanma, fırlatma", 4.0, _show_items],
	["Orta parmak, nanik, nah", 3.2, _show_emotes.bind([&"middle_finger", &"nose_thumb", &"fig"])],
	["Alay alkışı, ezik, gel gel", 3.8, _show_emotes.bind([&"slow_clap", &"loser", &"come_on"])],
	["Korkak tavuk ve twerk", 5.0, _show_emotes.bind([&"chicken", &"twerk", &"twerk"])],
	["Saklanma: sandık, yatak altı, dolap", 4.0, _show_clips.bind([&"hide_chest", &"hide_bed", &"hide_wardrobe"])],
	["Yakalandı, zindanda, kurtuldu", 4.0, _show_clips.bind([&"caught", &"jailed", &"cheer"])],
	["Yüzme, tutulma, rüzgâr", 4.0, _show_zones],
	["Şato sahibi: uyku ve uyanma", 5.0, _show_owner_wake],
	["Şato sahibi: arama", 6.0, _show_owner_search],
	["Şato sahibi: kovalama ve yakalama", 4.5, _show_owner_chase],
	["Kedi: uyku ve uyanma", 6.0, _show_cat_wake],
	["Kedi: kovalama ve atılma", 5.0, _show_cat_chase],
	["Kedi: tıslama ve süt", 6.0, _show_cat_rest],
]
var _index := 0
var _left := 0.0
var _paused := false
var _middle_height := Tuning.HEIGHT_BASE
var _circling: Dictionary[Node3D, float] = {}  # gövde -> hız (hırsızda yalnızca dönüş yarıçapı)

@onready var _stage: Node3D = $Stage
@onready var _title: Label = $Title
@onready var _camera: Camera3D = $Camera

func _ready() -> void:
	show_section(0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	match (event as InputEventKey).keycode:
		KEY_RIGHT: show_section(_index + 1)
		KEY_LEFT: show_section(_index - 1)
		KEY_UP: _set_middle_height(_middle_height + 0.1)
		KEY_DOWN: _set_middle_height(_middle_height - 0.1)
		KEY_SPACE: _paused = not _paused

func _set_middle_height(value: float) -> void:
	_middle_height = clampf(value, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
	EventBus.height_changed.emit(2, _middle_height)

func show_section(index: int) -> void:
	_index = posmod(index, _sections.size())
	_circling.clear()
	for child in _stage.get_children():
		child.free()
	_title.text = _sections[_index][0]
	_left = _sections[_index][1]
	_look(Vector3(0, 1.3, 0), 8.6)
	(_sections[_index][2] as Callable).call()

func _physics_process(delta: float) -> void:
	for body in _circling:
		if body is PlayerBody:
			var speed := Vector2(body.velocity.x, body.velocity.z).length()
			body.rotation.y += speed / _circling[body] * delta
		else:
			body.position -= body.global_basis.z * _circling[body] * delta
	if not _paused:
		_left -= delta
		if _left <= 0.0:
			show_section(_index + 1)

func _look(at: Vector3, distance: float) -> void:
	_camera.position = at + Vector3(0.0, 0.16, 1.0).normalized() * distance
	_camera.look_at(at)

## Bölüm bu sırada değiştiyse false; bekleyen işlev orada bırakır.
func _wait(seconds: float) -> bool:
	var section := _stage.get_child(0) if _stage.get_child_count() > 0 else null
	await get_tree().create_timer(seconds, true, true).timeout
	return is_instance_valid(section)

# --- Hırsız ---

func _thief(id: int, height: float, at: Vector3, yaw := PI) -> PlayerBody:
	var body: PlayerBody = THIEF.instantiate()
	body.peer_id = id
	body.reset_height(height)
	body.body_height = height
	body.position = at
	body.rotation.y = yaw
	_stage.add_child(body)
	_view(body).dress(id - 1)
	return body

func _view(body: PlayerBody) -> ThiefView:
	return body.get_node(^"ThiefView")

func _three(yaw := PI) -> Array[PlayerBody]:
	var out: Array[PlayerBody] = []
	for i in 3:
		out.append(_thief(i + 1, _middle_height if i == 1 else HEIGHTS[i], Vector3((i - 1) * GAP, 0, 0), yaw))
	return out

func _show_walk(run: bool, crouch: bool) -> void:
	for body in _three(PI * 0.5):
		body.position.z += 0.8
		body.move_input = Vector2(0, -1)
		body.wants_run = run
		body.wants_crouch = crouch
		_circling[body] = 0.9

func _show_jump() -> void:
	var all := _three()
	for i in 3:
		if not await _wait(0.5):
			return
		for body in all:
			body.wants_jump = true
		if not await _wait(0.1):
			return
		for body in all:
			body.wants_jump = false
		if not await _wait(0.6):
			return

func _show_transfer() -> void:
	_thief(1, 1.85, Vector3(-0.9, 0, 0), -PI * 0.5)
	_thief(2, 1.85, Vector3(0.9, 0, 0), PI * 0.5)
	_look(Vector3(0, 1.3, 0), 7.0)
	if not await _wait(0.6):
		return
	EventBus.height_flow_started.emit(1, 2)
	for i in 85:
		var moved := (i + 1) * 0.01
		EventBus.height_changed.emit(1, 1.85 - moved)
		EventBus.height_changed.emit(2, 1.85 + moved)
		if not await _wait(0.04):
			return
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.GIVER_AT_MIN)

func _show_extremes(run: bool, crouch: bool) -> void:
	_look(Vector3(0.5, 3.3, 0), 21.0)
	for i in EXTREMES.size():
		var body := _thief(i + 1, EXTREMES[i].x, Vector3(EXTREMES[i].y, 0, 0.8), PI * 0.5)
		body.move_input = Vector2(0, -1)
		body.wants_run = run
		body.wants_crouch = crouch
		_circling[body] = EXTREMES[i].z

func _show_giant_transfer() -> void:
	_thief(1, Tuning.HEIGHT_MAX, Vector3(-1.0, 0, 0), -PI * 0.5)
	_thief(2, Tuning.HEIGHT_MIN, Vector3(1.0, 0, 0), PI * 0.5)
	_look(Vector3(0, 2.4, 0), 15.0)
	if not await _wait(1.0):
		return
	EventBus.height_flow_started.emit(1, 2)
	for i in 170:
		var moved := (i + 1) * 0.01
		EventBus.height_changed.emit(1, Tuning.HEIGHT_MAX - moved)
		EventBus.height_changed.emit(2, Tuning.HEIGHT_MIN + moved)
		if not await _wait(0.04):
			return
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.RELEASED)

func _show_clips(names: Array) -> void:
	var all := _three(PI * 0.85)
	if not await _wait(0.4):
		return
	for i in 3:
		var clip_name: StringName = names[i % names.size()]
		if clip_name in [&"startle", &"cheer"]:
			_view(all[i]).clips.play(clip_name)
		else:
			_view(all[i]).clips.hold(clip_name)

## Host'un kararı gibi EventBus'tan başlar. Bütün gövdeyle yapılanlara yandan bakılır.
func _show_emotes(names: Array) -> void:
	_three(PI * (0.25 if names[0] in Emotes.WHOLE_BODY else 0.95))
	if not await _wait(0.4):
		return
	for i in 3:
		EventBus.player_emoted.emit(i + 1, names[i])

func _show_items() -> void:
	var all := _three(PI * 0.8)
	var size := Vector3(0.62, 0.50, 0.45)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	(box.mesh as BoxMesh).size = size
	_view(all[0]).carry_anchor.add_child(box)
	_view(all[0]).start_carry(size)
	all[0].move_input = Vector2(0, -1)
	_circling[all[0]] = 1.0
	for i in 3:
		if not await _wait(0.4):
			return
		_view(all[1]).reach_to(all[1].position + Vector3(0.15, 2.1, 0.45))
		_view(all[2]).clips.play(&"throw")
		if not await _wait(0.8):
			return

func _show_zones() -> void:
	var all := _three(PI * 0.75)
	_view(all[0]).clips.hold(&"swim")
	_view(all[1]).clips.hold(&"grabbed")
	_view(all[2]).wind = Vector3(9, 0, 3)

# --- Şato sahibi ve kedi ---

func _dweller(scene: PackedScene, at := Vector3.ZERO, yaw := PI * 0.8) -> Node3D:
	var body := Node3D.new()
	body.position = at
	body.rotation.y = yaw
	var view := scene.instantiate()
	body.add_child(view)
	_stage.add_child(body)
	return view

func _show_owner_wake() -> void:
	_look(Vector3(0, 1.0, 0), 6.5)
	_dweller(OWNER, Vector3.ZERO, PI * 0.7)
	if await _wait(2.4):
		EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)

func _show_owner_search() -> void:
	_look(Vector3(0, 1.1, 0), 6.5)
	var view: OwnerView = _dweller(OWNER, Vector3(-2.6, 0, 0), -PI * 0.5)
	view.set_state(EventBus.OwnerState.CHASING)
	view.set_state(EventBus.OwnerState.SEARCHING)
	_circling[(view.get_parent() as Node3D)] = 1.3
	if not await _wait(2.4):
		return
	_circling.clear()
	view.peek(&"bed")
	if await _wait(1.8):
		view.peek(&"wardrobe")

func _show_owner_chase() -> void:
	_look(Vector3(0, 1.1, 0), 8.0)
	var view: OwnerView = _dweller(OWNER, Vector3(-5.0, 0, 0), -PI * 0.5)
	var thief := _thief(2, 1.85, Vector3(-2.8, 0, 0), -PI * 0.5)
	thief.move_input = Vector2(0, -1)
	view.set_state(EventBus.OwnerState.CHASING)
	_circling[(view.get_parent() as Node3D)] = 4.2
	if not await _wait(1.1):
		return
	thief.move_input = Vector2.ZERO
	if not await _wait(0.1):
		return
	_circling.clear()
	view.catch_player(thief)
	EventBus.player_caught.emit(2)

func _show_cat_wake() -> void:
	_look(Vector3(0, 0.3, 0), 2.6)
	_dweller(CAT, Vector3.ZERO, PI * 0.8)
	if not await _wait(2.2):
		return
	EventBus.cat_state_changed.emit(0, EventBus.CatState.STIRRING)
	if await _wait(2.2):
		EventBus.cat_state_changed.emit(0, EventBus.CatState.CHASING)

func _show_cat_chase() -> void:
	_look(Vector3(0, 0.5, 0), 5.5)
	for run in 2:
		var view: CatView = _dweller(CAT, Vector3(-4.5, 0, run * 0.8), -PI * 0.5)
		view.set_state(EventBus.CatState.CHASING)
		_circling[(view.get_parent() as Node3D)] = 4.0
		if not await _wait(1.0):
			return
		view.pounce()
		if not await _wait(1.3):
			return

func _show_cat_rest() -> void:
	_look(Vector3(0, 0.3, 0), 3.2)
	var scared: CatView = _dweller(CAT, Vector3(-0.6, 0, 0), PI * 0.7)
	scared.set_state(EventBus.CatState.SCARED)
	var thirsty: CatView = _dweller(CAT, Vector3(0.6, 0, 0), PI * 1.3)
	thirsty.set_state(EventBus.CatState.DRINKING)
	var bowl := (load("res://assets/props/cat_bowl_milk.glb") as PackedScene).instantiate() as Node3D
	_stage.add_child(bowl)
	bowl.position = (thirsty.get_parent() as Node3D).position - (thirsty.get_parent() as Node3D).basis.z * 0.42
