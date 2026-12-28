class_name Hiding
extends Node
## Kimin nerede saklandığı. Host hide_entered ve hide_exited yayar, istemcilere EventRelay götürür;
## her makine gövdeyi bu sinyallerle içeri alır ve çıkarır.

var hub: Interaction
var _spots: Dictionary[int, HideSpot] = {}
var _inside: Dictionary[int, int] = {}        # oyuncu -> yer
var _came_from: Dictionary[int, Vector3] = {} # yalnızca host
var _stowed: Dictionary[int, PlayerBody] = {} # gövdesi kapatılmış oyuncular

func _ready() -> void:
	EventBus.hide_entered.connect(_on_entered)
	EventBus.hide_exited.connect(_on_exited)
	EventBus.player_left.connect(func(id: int) -> void:
		_free_spot(id)
		_stowed.erase(id))

## Yeni gün: herkes dışarıda.
func clear() -> void:
	for id: int in _inside.keys():
		_free_spot(id)
	for id: int in _stowed.keys():
		_unstow(id)
	_spots.clear()
	_came_from.clear()

## _inside silinmez: soygunun ortasında katılan, kimin saklandığını şatosu kurulmadan önce öğrenir.
func build() -> void:
	_spots.clear()
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_hide"):
		var spot := HideSpot.new()
		spot.setup(marker)
		_spots[marker.id] = spot
		hub.add_thing(StringName("hide:%d" % marker.id), spot)
		spot.global_transform = marker.global_transform

func spot(id: int) -> HideSpot:
	return _spots.get(id)

func is_hidden(peer_id: int) -> bool:
	return _inside.has(peer_id)

# --- Host ---

func enter(peer_id: int, into: HideSpot) -> void:
	var body := hub.body_of(peer_id)
	if body == null or is_hidden(peer_id):
		return
	# Büyük eşya içeri sığmaz; kapının önünde kalır ve saklananı ele verebilir.
	var big := hub.items.held(peer_id, InteractTuning.HANDS)
	if big:
		hub.items.put_down(peer_id, big)
	_came_from[peer_id] = body.global_position
	hub.move_player(peer_id, into.inside_position())
	EventBus.hide_entered.emit(into.spot_id, peer_id)

## Girdiği yere geri çıkar. to verilirse oraya (zindan).
func leave(peer_id: int, to := Vector3.INF) -> void:
	if not is_hidden(peer_id):
		return
	hub.move_player(peer_id, _came_from.get(peer_id, Vector3.ZERO) if to == Vector3.INF else to)
	_came_from.erase(peer_id)
	EventBus.hide_exited.emit(_inside[peer_id], peer_id)

func everyone_out() -> void:
	for id: int in _inside.keys():
		leave(id)

# --- Her makinede ---

func _on_entered(spot_id: int, peer_id: int) -> void:
	_free_spot(peer_id)
	_inside[peer_id] = spot_id
	if _spots.has(spot_id):
		_spots[spot_id].set_occupant(peer_id)
	_stow(peer_id)

func _on_exited(_spot_id: int, peer_id: int) -> void:
	_free_spot(peer_id)
	_unstow(peer_id)

func _free_spot(peer_id: int) -> void:
	if not _inside.has(peer_id):
		return
	var s := spot(_inside[peer_id])
	_inside.erase(peer_id)
	if s and s.occupant == peer_id:
		s.set_occupant(0)

## Sonradan katılanın şatosu veya gövdesi, saklanma haberinden sonra kurulabilir.
func _physics_process(_delta: float) -> void:
	for id: int in _inside:
		var s := spot(_inside[id])
		if s and s.occupant != id:
			s.set_occupant(id, true)
		if not _stowed.has(id) or not is_instance_valid(_stowed[id]):
			_stow(id)

func _stow(peer_id: int) -> void:
	var body := hub.body_of(peer_id)
	var s := spot(_inside[peer_id])
	if body == null or s == null:
		return
	_stowed[peer_id] = body
	body.movement_enabled = false
	body.velocity = Vector3.ZERO
	body.collision_layer = 0
	body.set_physics_process(false)
	body.hide()
	body.body_height = minf(body.body_height, (s.style().eye as float) + BodyTuning.EYE_BELOW_TOP)
	if body.is_multiplayer_authority():
		body.rotation.y = s.facing()

func _unstow(peer_id: int) -> void:
	var body: PlayerBody = _stowed.get(peer_id)
	_stowed.erase(peer_id)
	if not is_instance_valid(body):
		return
	body.movement_enabled = true
	body.collision_layer = BodyTuning.LAYER_PLAYER
	body.set_physics_process(true)
	body.show()
