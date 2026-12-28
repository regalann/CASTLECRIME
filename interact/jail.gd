class_name Jail
extends Node
## Zindan. Yakalanma kararı ai/ masasınındır (player_caught); buradaki iş oyuncuyu hücreye taşımak
## ve kapı açılınca player_freed yaymaktır.

var hub: Interaction
var door: CellDoor
var _cell := Transform3D.IDENTITY
var _has_cell := false
var _jailed: Dictionary[int, bool] = {}
var _escaping: Dictionary[int, bool] = {}   # hücredeyken oyundan çıkanlar
var _returning: Dictionary[int, bool] = {}  # geri dönüp gövdesi beklenenler

func _ready() -> void:
	EventBus.player_caught.connect(_on_caught)
	EventBus.player_freed.connect(func(id: int) -> void: _jailed.erase(id))
	EventBus.player_left.connect(func(id: int) -> void:
		if _jailed.erase(id):
			_escaping[id] = true
		_returning.erase(id))
	EventBus.player_rejoined.connect(func(old_id: int, new_id: int) -> void:
		if _escaping.erase(old_id):
			_returning[new_id] = true)

## Yeni gün: herkes serbest.
func clear() -> void:
	_jailed.clear()
	_escaping.clear()
	_returning.clear()

## Hücredekiler silinmez: sonradan katılan onları şatosu kurulmadan önce öğrenir.
func build() -> void:
	_has_cell = false
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_cell"):
		_cell = marker.global_transform
		_has_cell = true

func has(peer_id: int) -> bool:
	return _jailed.has(peer_id)

func is_empty() -> bool:
	return _jailed.is_empty()

func free_everyone() -> void:
	_escaping.clear()
	for id: int in _jailed.keys():
		EventBus.player_freed.emit(id)

func _on_caught(peer_id: int) -> void:
	if not hub.is_open:
		return
	var already := _jailed.has(peer_id)
	_jailed[peer_id] = true
	if already or not hub.is_host():
		return
	# Hücrede yan yana dururlar.
	var side := (_jailed.size() - 1) % 5
	var to := _cell * Vector3((side + 1) / 2 * (0.8 if side % 2 else -0.8), 0.05, 0.0)
	hub.items.drop_all(peer_id)
	if hub.hiding.is_hidden(peer_id):
		hub.hiding.leave(peer_id, to if _has_cell else Vector3.INF)
	elif _has_cell:
		hub.move_player(peer_id, to)
	if door and door.state == Door.OPEN:
		hub.set_state(door.key, Door.CLOSED)

## Çıkıp girerek zindandan kurtulunmaz: dönen oyuncu yeniden yakalanmış sayılır.
func _physics_process(_delta: float) -> void:
	if not hub.is_host() or not hub.is_open:
		return
	for id: int in _returning.keys():
		if hub.body_of(id):
			_returning.erase(id)
			EventBus.player_caught.emit(id)
