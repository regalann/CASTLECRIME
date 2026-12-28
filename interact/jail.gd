class_name Jail
extends Node
## Zindan. Yakalanma kararı ai/ masasınındır (player_caught); buradaki iş oyuncuyu hücreye taşımak
## ve kapı açılınca player_freed yaymaktır.

var hub: Interaction
var door: CellDoor
var _cell: LevelMarker
var _places: Dictionary[int, Vector3] = {}    # host: hücrede kimin nerede durduğu
var _jailed: Dictionary[int, bool] = {}
var _escaping: Dictionary[int, bool] = {}   # hücredeyken oyundan çıkanlar
var _returning: Dictionary[int, bool] = {}  # geri dönüp gövdesi beklenenler

func _ready() -> void:
	EventBus.player_caught.connect(_on_caught)
	EventBus.player_freed.connect(func(id: int) -> void:
		_jailed.erase(id)
		_places.erase(id))
	EventBus.player_left.connect(func(id: int) -> void:
		_places.erase(id)
		if _jailed.erase(id):
			_escaping[id] = true
		_returning.erase(id))
	EventBus.player_rejoined.connect(func(old_id: int, new_id: int) -> void:
		if _escaping.erase(old_id):
			_returning[new_id] = true)

## Yeni gün: herkes serbest.
func clear() -> void:
	_jailed.clear()
	_places.clear()
	_escaping.clear()
	_returning.clear()

## Hücredekiler silinmez: sonradan katılan onları şatosu kurulmadan önce öğrenir.
func build() -> void:
	_cell = null
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_cell"):
		_cell = marker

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
	hub.items.drop_all(peer_id)
	var to := _free_place(peer_id) if _cell else Vector3.INF
	if hub.hiding.is_hidden(peer_id):
		hub.hiding.leave(peer_id, to)
	elif _cell:
		hub.move_player(peer_id, to)
	if door and door.state == Door.OPEN:
		hub.set_state(door.key, Door.CLOSED)

## Hücrenin içinde, duvara ve öteki tutsaklara değmeyen bir yer. Hücreler aynı genişlikte değildir:
## yer, hücre noktasından dışa doğru aranır ve hücrenin odasında kalır. Hiç yer yoksa noktanın kendisi.
func _free_place(peer_id: int) -> Vector3:
	var level := _cell.get_parent()
	while level and not level is Level:
		level = level.get_parent()
	var body := hub.body_of(peer_id)
	var probe := CylinderShape3D.new()
	probe.radius = (InteractRules.radius_of(body) if body else 0.3) + 0.05
	probe.height = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = BodyTuning.SOLID
	var space := _cell.get_world_3d().direct_space_state
	var at := _cell.global_transform
	var best := at * Vector3(0.0, 0.05, 0.0)
	for offset in _offsets():
		var place := at * Vector3(offset.x, 0.05, offset.y)
		if level and (level as Level).room_at(place) != _cell.room:
			continue
		if _places.values().any(func(taken: Vector3) -> bool: return taken.distance_to(place) < InteractTuning.CELL_GAP - 0.01):
			continue
		query.transform.origin = place + Vector3.UP * (probe.height * 0.5 + 0.35)
		if space.intersect_shape(query, 1).is_empty():
			best = place
			break
	_places[peer_id] = best
	return best

## Hücre noktasının çevresindeki yerler, yakından uzağa.
static func _offsets() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for x in range(-3, 4):
		for z in range(-3, 4):
			out.append(Vector2(x, z) * InteractTuning.CELL_GAP)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.length_squared() < b.length_squared() if not is_equal_approx(a.length_squared(), b.length_squared()) \
				else Vector2(absf(a.y), a.x) < Vector2(absf(b.y), b.x))
	return out

## Çıkıp girerek zindandan kurtulunmaz: dönen oyuncu yeniden yakalanmış sayılır.
func _physics_process(_delta: float) -> void:
	if not hub.is_host() or not hub.is_open:
		return
	for id: int in _returning.keys():
		if hub.body_of(id):
			_returning.erase(id)
			EventBus.player_caught.emit(id)
