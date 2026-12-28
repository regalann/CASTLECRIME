extends "res://animation/demo/animation_demo.gd"
## Öteki şatoların canlıları. Tuşlar animation_demo.tscn ile aynıdır.

const GOOSE := preload("res://animation/goose_view.tscn")
const PENGUIN := preload("res://animation/penguin_view.tscn")
const PARROT := preload("res://animation/parrot_view.tscn")
const CUCKOO := preload("res://animation/cuckoo_view.tscn")
const GHOST := preload("res://animation/ghost_view.tscn")
const SOLDIER := preload("res://animation/soldier_view.tscn")
const MIMIC := preload("res://animation/mimic_view.tscn")
const DRAGON := preload("res://animation/dragon_view.tscn")
const PORTRAIT := preload("res://animation/portrait_view.tscn")
const OUTFITS: Array[StringName] = [&"goose_manor", &"clock_tower", &"portrait_house", &"opera_castle", &"pirate_fort"]
const MORE_OUTFITS: Array[StringName] = [&"ice_castle", &"toy_castle", &"alchemist_castle", &"dragon_castle"]

func _ready() -> void:
	_sections = [
		["Kazlar: otlama ve fark etme", 5.0, _show_geese_calm],
		["Kazlar: kovalama ve gagalama", 5.0, _show_geese_chase],
		["Kazlar: kısa boyludan kaçış", 3.0, _show_geese_flee],
		["Guguklu saat", 7.0, _show_cuckoo],
		["Gözlü tablo", 6.0, _show_portrait],
		["Utangaç hayalet", 9.0, _show_ghost],
		["Papağan: dinle, tekrarla, ye, uyu", 8.0, _show_parrot],
		["Penguenler: anne peşinde, şaşkın, balık", 7.0, _show_penguins],
		["Kurmalı askerler: müzik çalıyor, sustu, alarm!", 8.0, _show_soldiers],
		["Taklit sandık", 8.0, _show_mimic],
		["Ejderha: uyku, horultu, tek göz, uyanış", 13.0, _show_dragon],
		["Şato sahibinin kıyafetleri", 3.5, _show_outfits.bind(OUTFITS)],
		["Şato sahibinin kıyafetleri", 3.5, _show_outfits.bind(MORE_OUTFITS)],
	]
	super()

func _creature(scene: PackedScene, state: int, at := Vector3.ZERO, yaw := PI * 0.8) -> Node3D:
	var view := _dweller(scene, at, yaw)
	view.call(&"set_state", state)
	return view

func _run(view: Node3D, speed: float) -> void:
	_circling[(view.get_parent() as Node3D)] = speed

## Durumları sırayla gösterir: [[durum, süre], ...]
func _play(view: Node3D, steps: Array[Array]) -> void:
	for step in steps:
		view.call(&"set_state", step[0])
		if not await _wait(step[1]):
			return

func _show_geese_calm() -> void:
	_look(Vector3(0, 0.5, 0), 4.2)
	var flock: Array[Node3D] = []
	for i in 4:
		flock.append(_creature(GOOSE, GooseView.State.CALM, Vector3(i * 0.9 - 1.35, 0, -0.5 * (i % 2)), PI * (0.7 + 0.18 * i)))
	if not await _wait(3.0):
		return
	for view in flock:
		view.call(&"set_state", GooseView.State.ALERT)

func _show_geese_chase() -> void:
	_look(Vector3(0, 0.6, 0), 5.5)
	for i in 3:
		var view := GOOSE.instantiate() as GooseView
		view.captain = i == 0
		var body := Node3D.new()
		body.position = Vector3(-4.0 - 0.9 * i, 0, 0.7 * (i - 1))
		body.rotation.y = -PI * 0.5
		body.add_child(view)
		_stage.add_child(body)
		view.set_state(GooseView.State.CHASING)
		_run(view, 3.6)
	var flock := _stage.get_children()
	if not await _wait(1.25):
		return
	_circling.clear()
	for i in 6:
		(flock[i % 3].get_child(0) as GooseView).call(&"peck" if i % 2 == 0 else &"honk")
		if not await _wait(0.5):
			return

func _show_geese_flee() -> void:
	_look(Vector3(0, 0.6, 0), 5.5)
	for i in 3:
		_run(_creature(GOOSE, GooseView.State.FLEEING, Vector3(-3.5 - 0.9 * i, 0, 0.8 * (i - 1)), -PI * 0.5), 3.4)

func _show_cuckoo() -> void:
	_look(Vector3(0, 2.1, 0), 4.2)
	var clock := (load("res://assets/obstacles/cuckoo_clock.glb") as PackedScene).instantiate() as Node3D
	var view := CUCKOO.instantiate() as CuckooView
	clock.rotation.y = -0.45
	clock.add_child(view)
	_stage.add_child(clock)
	_play(view, [[CuckooView.State.HIDDEN, 1.2], [CuckooView.State.WARNING, 1.5], [CuckooView.State.CALLING, 2.4], [CuckooView.State.HELD, 1.8]])

func _show_portrait() -> void:
	_look(Vector3(0, 1.7, 0), 3.6)
	var frame := (load("res://assets/obstacles/portrait_watcher.glb") as PackedScene).instantiate() as Node3D
	var view := PORTRAIT.instantiate() as PortraitView
	frame.add_child(view)
	_stage.add_child(frame)
	if not await _wait(2.0):
		return
	view.set_state(PortraitView.State.SUSPICIOUS)
	for i in 10:
		view.look_at_point(Vector3(-3.0 + 0.6 * i, 1.4, 2.0))
		if not await _wait(0.2):
			return
	view.set_state(PortraitView.State.SHOUTING)

func _show_ghost() -> void:
	_look(Vector3(0, 1.0, 0), 5.5)
	var view := _creature(GHOST, GhostView.State.ROAMING, Vector3(-1.6, 0, 0), -PI * 0.62)
	if not await _wait(1.6):
		return
	view.call(&"set_state", GhostView.State.APPROACHING)
	_run(view, 0.9)
	if not await _wait(1.8):
		return
	_circling.clear()
	_play(view, [[GhostView.State.FROZEN, 2.6]])
	if not await _wait(2.6):
		return
	view.call(&"snatch")
	if await _wait(0.4):
		_play(view, [[GhostView.State.CARRYING, 1.4], [GhostView.State.FLEEING, 1.5]])

func _show_parrot() -> void:
	_look(Vector3(0, 0.3, 0), 2.2)
	_play(_creature(PARROT, ParrotView.State.IDLE), [[ParrotView.State.IDLE, 1.6], [ParrotView.State.LISTENING, 1.8],
			[ParrotView.State.REPEATING, 1.8], [ParrotView.State.EATING, 1.4], [ParrotView.State.COVERED, 1.4]])

func _show_penguins() -> void:
	_look(Vector3(0, 0.5, 0), 4.4)
	var walker := _creature(PENGUIN, PenguinView.State.FOLLOWING, Vector3(-2.6, 0, 0.6), -PI * 0.5)
	_run(walker, 1.0)
	_creature(PENGUIN, PenguinView.State.FOLLOWING, Vector3(-1.1, 0, -0.5), PI * 0.8)
	_creature(PENGUIN, PenguinView.State.CONFUSED, Vector3(0.1, 0, -0.5), PI * 0.95)
	_creature(PENGUIN, PenguinView.State.EATING, Vector3(1.3, 0, -0.5), PI * 1.2)

func _show_soldiers() -> void:
	_look(Vector3(0, 1.1, 0), 6.5)
	var squad: Array[Node3D] = []
	for i in 3:
		squad.append(_creature(SOLDIER, SoldierView.State.MARCHING, Vector3((i - 1) * 1.4, 0, 0), PI * 0.82))
	for state: int in [SoldierView.State.WATCHING, SoldierView.State.ALARM, SoldierView.State.UNWOUND]:
		if not await _wait(2.0):
			return
		for view in squad:
			view.call(&"set_state", state)

func _show_mimic() -> void:
	_look(Vector3(0, 0.6, 0), 4.0)
	_play(_creature(MIMIC, MimicView.State.HIDDEN), [[MimicView.State.HIDDEN, 1.2], [MimicView.State.GIGGLING, 2.2],
			[MimicView.State.BITING, 2.4], [MimicView.State.OPENED, 2.2]])

func _show_dragon() -> void:
	_look(Vector3(0.3, 1.2, 0), 9.5)
	_play(_creature(DRAGON, DragonView.State.BREATHING, Vector3.ZERO, PI * 0.82), [[DragonView.State.BREATHING, 2.0],
			[DragonView.State.SNORING, 4.0], [DragonView.State.STIRRING, 2.4], [DragonView.State.AWAKE, 4.6]])

func _show_outfits(castles: Array[StringName]) -> void:
	_look(Vector3(0, 1.1, 0), 7.0)
	for i in castles.size():
		var view := OWNER.instantiate() as OwnerView
		view.castle = castles[i]
		var body := Node3D.new()
		body.position.x = (i - (castles.size() - 1) * 0.5) * 1.35
		body.rotation.y = PI
		body.add_child(view)
		_stage.add_child(body)
		view.set_state(EventBus.OwnerState.CHASING)
		view.set_state(EventBus.OwnerState.SEARCHING)
