class_name CardSeats
extends Node
## Üsteki kâğıt masasının sandalyeleri. Kimin oturduğunu CardTable bilir (view.seats); her makine gövdeyi oradan
## oturtur ve kaldırır, ayrıca haberleşmez. Oturan yalnızca kalkabilir ve etrafına bakar.

const TURN := deg_to_rad(110.0) # başın iki yana dönüşü
const LEAN_SPEED := 9.0         # /sn, gözün yerine oturması
const GLANCE_DOWN := 0.65       # otururken bakışın yüzlerden (0) masanın ortasına (1) eğikliği
const TRICK_REACH := 0.17       # m, batakta herkesin kâğıdı ortanın kendine bakan yanına konur

var hub: Interaction
var _table: CardTable
var _middle := Vector3.ZERO                    # masanın üstü
var _places: Array[Transform3D] = []           # sandalye -> yerdeki yeri, +Z masaya bakar
var _seated: Dictionary[int, PlayerBody] = {}  # oturtulmuş gövdeler
var _came_from: Dictionary[int, Vector3] = {}  # yalnızca host
var _cards: Dictionary[int, int] = {}          # oyuncu -> elinde görünen kâğıt
var _guests: Dictionary[int, CardGuest] = {}   # sandalye -> oturan misafir hayvan

func _ready() -> void:
	EventBus.player_left.connect(func(id: int) -> void:
		_seated.erase(id)
		_came_from.erase(id))

## Yola çıkıldı ya da üs yeniden kurulacak: herkes ayakta.
func clear() -> void:
	_places.clear()
	_seat_guests()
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
	_seat_guests()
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
	var view := hub.items.view_of(peer_id)
	if view:
		view.sit_on(place.translated_local(Vector3.UP * SeatPose.SEAT))
	if hub.input.local_body() == body:
		hub.input.rig().tuck_in(facing, TURN, _down_to_table(view) if view else 0.0, true)

## Bakış, karşıdakinin yüzüyle masanın ortası arasında başlar; ikisi de ekranda kalır.
func _down_to_table(view: ThiefView) -> float:
	var to := _middle - view.seated_eye()
	return atan2(to.y, Vector2(to.x, to.z).length()) * GLANCE_DOWN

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

## Boş sandalyelerin misafirleri: oyun sürerken gelir, dağılınca giderler.
func _seat_guests() -> void:
	for chair: int in _guests.keys():
		if chair >= _places.size() or sitter(chair) != CardTable.GUEST:
			_guests[chair].queue_free()
			_guests.erase(chair)
	for chair in _places.size():
		if sitter(chair) != CardTable.GUEST:
			continue
		if not _guests.has(chair):
			_guests[chair] = CardGuest.new(chair)
			add_child(_guests[chair])
			_guests[chair].global_transform = _places[chair]
		var guest := _guests[chair]
		var count := _count_of(chair)
		if count < guest.held():
			guest.reach_to(_drop_point(chair))
		guest.hold_cards(count)

## Sandalyedekinin elindeki kâğıt sayısı; oyun yoksa 0.
func _count_of(chair: int) -> int:
	var player: int = _table.view.get("chairs", []).find(chair)
	return _table.view.counts[player] if player >= 0 else 0

## Attığı kâğıdın konduğu yer: piştide ortadaki deste.
func _drop_point(chair: int) -> Vector3:
	var out := TRICK_REACH if _table.view.get("game") == &"batak" else 0.0
	return _middle + Vector3.UP * 0.05 - _places[chair].basis.z * out

## Elindeki yelpaze; kâğıt atınca kolu masanın ortasına uzanır.
func _show_cards(peer_id: int) -> void:
	var view := hub.items.view_of(peer_id)
	if view == null:
		return
	var chair := chair_of(peer_id)
	var count := _count_of(chair)
	var before: int = _cards.get(peer_id, 0)
	if count == before:
		return
	_cards[peer_id] = count
	view.hold_cards(count)
	if count < before:
		view.reach_to(_drop_point(chair))

## Göz oturan modelin gözündedir; boyu değişirse onunla gider.
func _look_over_the_table(body: PlayerBody, delta: float) -> void:
	var view := hub.items.view_of(body.peer_id)
	if view == null:
		return
	var rig := hub.input.rig()
	var eye := view.seated_eye() - body.global_position - Vector3.UP * body.eye_height()
	rig.lean = rig.lean.lerp(eye, 1.0 - exp(-LEAN_SPEED * delta))
