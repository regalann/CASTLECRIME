class_name CardSeats
extends Node
## Üsteki kâğıt masasının sandalyeleri. Kimin oturduğunu CardTable bilir (view.seats); her makine gövdeyi oradan
## oturtur ve kaldırır, ayrıca haberleşmez. Oturan yalnızca kalkabilir ve etrafına bakar.

const TURN := deg_to_rad(110.0) # başın iki yana dönüşü
const LEAN_SPEED := 9.0         # /sn, gözün yerine oturması

var hub: Interaction
var _table: CardTable
var _middle := Vector3.ZERO                    # masanın üstü
var _places: Array[Transform3D] = []           # sandalye -> yerdeki yeri, +Z masaya bakar
var _seated: Dictionary[int, PlayerBody] = {}  # oturtulmuş gövdeler
var _came_from: Dictionary[int, Vector3] = {}  # yalnızca host
var _cards: Dictionary[int, int] = {}          # oyuncu -> elinde görünen kâğıt

func _ready() -> void:
	EventBus.player_left.connect(func(id: int) -> void:
		_seated.erase(id)
		_came_from.erase(id))

## Yola çıkıldı ya da üs yeniden kurulacak: herkes ayakta.
func clear() -> void:
	_places.clear()
	for id: int in _seated.keys():
		_rise(id)
	_came_from.clear()

func build(marker: LevelMarker) -> void:
	_table = hub.get_node_or_null(^"../CardTable") as CardTable
	if _table == null:
		return
	_middle = marker.global_position
	var level := marker.get_parent_node_3d().global_transform
	for at: Vector3 in marker.settings.get("seats", []):
		var place := level * at
		var to := marker.global_position - place
		_places.append(Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), place))
	for chair in _places.size():
		var piece := SeatPiece.new(chair)
		piece.seats = self
		hub.add_thing(StringName("seat:%d" % chair), piece)
		piece.global_transform = _places[chair]

## Sandalyede oturan: oyuncu, CardTable.EMPTY ya da CardTable.GUEST.
func sitter(chair: int) -> int:
	var seats: Array = _table.view.get("seats", []) if is_instance_valid(_table) else []
	return seats[chair] if chair < seats.size() else CardTable.EMPTY

## Oturduğu sandalye, ayaktaysa -1. Üs kurulu değilken kimse oturmaz.
func chair_of(peer_id: int) -> int:
	for chair in _places.size():
		if sitter(chair) == peer_id:
			return chair
	return -1

func is_seated(peer_id: int) -> bool:
	return chair_of(peer_id) >= 0

# --- Host ---

func sit(peer_id: int, chair: int) -> void:
	var from := hub.body_of(peer_id).global_position
	_table.answer(peer_id, &"sit", chair)
	if chair_of(peer_id) == chair:
		_came_from[peer_id] = from
		hub.move_player(peer_id, _places[chair].origin)

## Oturmadan önce durduğu yere döner.
func stand(peer_id: int) -> void:
	_table.answer(peer_id, &"stand")
	if not is_seated(peer_id) and _came_from.has(peer_id):
		hub.move_player(peer_id, _came_from[peer_id])
		_came_from.erase(peer_id)

# --- Her makinede ---

## Sonradan katılanın üssü ya da gövdesi, masanın haberinden sonra kurulabilir; o yüzden her karede bakılır.
func _physics_process(delta: float) -> void:
	for id: int in _seated.keys():
		if not is_instance_valid(_seated[id]) or not is_seated(id):
			_rise(id)
	for chair in _places.size():
		var id := sitter(chair)
		if id > CardTable.EMPTY and not _seated.has(id):
			_settle(id, _places[chair])
	for id in _seated:
		_show_cards(id)
	var me := hub.input.local_body()
	if me and _seated.has(me.peer_id):
		_look_over_the_table(me, delta)

func _settle(peer_id: int, place: Transform3D) -> void:
	var body := hub.body_of(peer_id)
	if body == null:
		return
	_seated[peer_id] = body
	body.movement_enabled = false
	body.velocity = Vector3.ZERO
	body.collision_layer = 0
	body.set_physics_process(false)
	var facing := place.basis.get_euler().y + PI
	if body.is_multiplayer_authority():
		body.rotation.y = facing
	if hub.input.local_body() == body:
		hub.input.rig().tuck_in(facing, TURN)
	var view := hub.items.view_of(peer_id)
	if view:
		view.sit_on(place.translated_local(Vector3.UP * SeatPose.SEAT))

func _rise(peer_id: int) -> void:
	var body := _seated[peer_id]
	_seated.erase(peer_id)
	_cards.erase(peer_id)
	if not is_instance_valid(body):
		return
	body.movement_enabled = true
	body.collision_layer = BodyTuning.LAYER_PLAYER
	body.set_physics_process(true)
	if hub.input.local_body() == body:
		hub.input.rig().step_out()
	var view := hub.items.view_of(peer_id)
	if view:
		view.stand_up()

## Elindeki yelpaze; kâğıt atınca kolu masanın ortasına uzanır.
func _show_cards(peer_id: int) -> void:
	var view := hub.items.view_of(peer_id)
	if view == null:
		return
	var player: int = _table.view.get("chairs", []).find(chair_of(peer_id))
	var count: int = _table.view.counts[player] if player >= 0 else 0
	var before: int = _cards.get(peer_id, 0)
	if count == before:
		return
	_cards[peer_id] = count
	view.hold_cards(count)
	if count < before:
		view.reach_to(_middle + Vector3.UP * 0.05)

## Göz oturan modelin gözündedir; boyu değişirse onunla gider.
func _look_over_the_table(body: PlayerBody, delta: float) -> void:
	var view := hub.items.view_of(body.peer_id)
	if view == null:
		return
	var rig := hub.input.rig()
	var eye := view.seated_eye() - body.global_position - Vector3.UP * body.eye_height()
	rig.lean = rig.lean.lerp(eye, 1.0 - exp(-LEAN_SPEED * delta))
