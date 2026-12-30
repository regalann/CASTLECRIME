class_name WallSafe
extends Interactable
## Sahibin duvardaki kasası. Kapağını yalnızca onun belindeki anahtar açar; anahtar içinde kalır. En yüksekteki eşyalarla
## aynı boyu ister ve onlar gibi ekiple yükselir. İçindeki külçe, kapak açılana kadar ne görünür ne alınır.

enum { SHUT, OPEN }

const FRONT := Vector3(0.84, 0.62, 0.06)   # kapak; modeldeki kasanın ağzında
const FRONT_AT := Vector3(0.0, 0.31, 0.47)
const GRIP_OUT := 0.55                     # m, dümenin duvardan uzaklığı
const BELOW := Vector3(0.0, -0.05, GRIP_OUT)   # duvara yapışık duranın önünü kasanın tabanı keser; altı görünüyorsa yeter
const DIAL_TURN := -PI * 1.5               # radyan
const DIAL_TIME := 0.5                     # sn, önce dümen döner
const DOOR_OPEN := -1.9
const DOOR_TIME := 0.8

var marker: LevelMarker

var _door: Node3D
var _dial: Node3D
var _shape := CollisionShape3D.new()
var _since := 0.0   # sn, açılalı

func setup(from: LevelMarker) -> void:
	marker = from
	_door = from.model.find_child("safe_door", true, false)
	_dial = from.model.find_child("safe_dial", true, false)

func _ready() -> void:
	var body := StaticBody3D.new()
	_shape.shape = BoxShape3D.new()
	_shape.shape.size = FRONT
	_shape.position = FRONT_AT
	body.collision_layer = BodyTuning.LAYER_DOOR
	body.collision_mask = 0
	body.add_child(_shape)
	add_child(body)
	EventBus.castle_heights_changed.connect(_follow_model)
	_follow_model()
	_show_gold()

func _follow_model() -> void:
	global_transform = marker.model.global_transform.orthonormalized()

func gold() -> GameItem:
	return hub.items.item(ItemWorld.SOURCES[&"level_loot"] + (marker.settings.loot as int))

func _show_gold() -> void:
	if gold() and gold().state == GameItem.State.RESTING:
		gold().visible = state == OPEN

func grip() -> Vector3:
	var at := global_transform * Vector3(0.0, 0.0, GRIP_OUT)
	at.y = marker.global_position.y
	return at

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var at := grip()
	if state == OPEN or InteractRules.flat_distance(body.global_position, at) > InteractTuning.ARM + slack \
			or absf(body.global_position.y - marker.floor_y) > InteractTuning.REACH_DOWN \
			or (InteractRules.out_of_sight(body, at) and InteractRules.out_of_sight(body, global_transform * BELOW)):
		return null
	var o := InteractOffer.new(InteractOffer.UNLOCK, &"SAFE").aimed(at, InteractTuning.AIM_SPOT)
	if hub.items.carried(body.peer_id, OwnerKey.TAG) == null:
		return o.block(InteractOffer.NEEDS_SAFE_KEY)
	InteractRules.check_reach(o, body, at)
	return o

func perform(peer_id: int) -> void:
	hub.items.use_up(hub.items.carried(peer_id, OwnerKey.TAG))
	hub.set_state(key, OPEN)
	EventBus.noise_made.emit(grip(), InteractTuning.SAFE_NOISE, EventBus.NoiseKind.OBSTACLE, peer_id)

func on_state_changed(sudden: bool) -> void:
	_shape.set_deferred(&"disabled", state == OPEN)
	_show_gold()
	if sudden:
		_since = DIAL_TIME + DOOR_TIME
	else:
		hub.play(&"obstacle/unlock", grip())

func _process(delta: float) -> void:
	if state != OPEN:
		return
	_since += delta
	_dial.rotation.z = DIAL_TURN * smoothstep(0.0, DIAL_TIME, _since)
	_door.rotation.y = DOOR_OPEN * smoothstep(DIAL_TIME, DIAL_TIME + DOOR_TIME, _since)
	set_process(_since < DIAL_TIME + DOOR_TIME)
