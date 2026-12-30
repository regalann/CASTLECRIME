class_name VoiceDoor
extends LockedDoor
## Kalın veya ince sesle 2 saniye konuşulunca açılan yüzlü kapı. Açılınca açık kalır.

const REFUSE_TIME := 2.0
const HINGE := 0.82   # m, modelde menteşenin kapının ortasına uzaklığı
const FACE := 0.30    # m, çarpışması kapıdan bu kadar öne çıkar: dibine gelenin gözü burnuna girmesin
const FACES := { &"deep": "voice_door_low", &"thin": "voice_door_high" }

var _voice: VoiceLock
var _refuse_left := 0.0
var _mouth: Node3D
var _greeted := false

func setup(size: Vector2) -> void:
	super(size)
	_shape.shape.size.z = THICKNESS * 0.5 + FACE
	_shape.position.z = (FACE - THICKNESS * 0.5) * 0.5

func setup_lock(hazard: LevelMarker) -> void:
	super(hazard)
	_voice = VoiceLock.new(hazard.settings.get("voice", &"deep"))

func _ready() -> void:
	EventBus.noise_made.connect(_on_noise)

func _make_leaf(_width: float, _height: float, _side: float) -> Node3D:
	var model: String = FACES[_voice.wants]
	if Castles.for_day(hub.day).id == &"pirate_fort":
		model = "voice_door_pirate"
	var scene := (load("res://assets/obstacles/%s.glb" % model) as PackedScene).instantiate()
	var leaf: Node3D = scene.find_child("voice_door_leaf", true, false)
	leaf.get_parent().remove_child(leaf)
	scene.free()
	for solid in leaf.find_children("*", "CollisionObject3D", true, false):
		solid.free()
	leaf.owner = null
	leaf.position = Vector3(opening.x * 0.5 - HINGE, 0.0, 0.0)
	_mouth = leaf.find_child("mouth", true, false)
	return leaf

func _front_offer(_body: PlayerBody, o: InteractOffer) -> InteractOffer:
	return o.block(InteractOffer.NEEDS_DEEP_VOICE if _voice.wants == &"deep" else InteractOffer.NEEDS_THIN_VOICE,
			_voice.needed_height())

func _on_noise(at: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if kind != EventBus.NoiseKind.VOICE or not hub.is_host() or is_passable():
		return
	var body := hub.body_of(peer_id)
	if body and absf(at.y - global_position.y) < 3.0:
		_voice.hear(InteractRules.flat_distance(at, global_position), loudness, body.height)

func tick(delta: float) -> void:
	if _voice.tick(delta):
		hub.set_state(key, UNLOCKED)
		EventBus.obstacle_state_changed.emit(lock.id, lock.tag, 1)
		return
	_refuse_left -= delta
	match _voice.heard():
		VoiceLock.Heard.RIGHT:
			hub.set_state(key, LISTENING)
		VoiceLock.Heard.WRONG:
			if _refuse_left <= 0.0:
				_refuse_left = REFUSE_TIME * 2.0
				hub.set_state(key, REFUSING)
		_:
			if state == LISTENING or _refuse_left < REFUSE_TIME:
				hub.set_state(key, CLOSED)

func on_state_changed(sudden: bool) -> void:
	_shape.set_deferred(&"disabled", is_passable())
	if sudden:
		return
	match state:
		UNLOCKED, OPEN: _say(&"voice_door/open")
		REFUSING: _say(&"voice_door/refuse")

func _process(delta: float) -> void:
	super(delta)
	if _mouth:
		var open := 0.0
		if state == LISTENING:
			open = -0.15 * absf(sin(Time.get_ticks_msec() * 0.008))
		_mouth.position.y = move_toward(_mouth.position.y, 1.08 + open, delta)
	# Yaklaşan yerel oyuncuya parolayı sorar.
	var me := hub.input.local_body()
	var near := me != null and not is_passable() and to_local(me.global_position).z > 0.0 \
			and me.global_position.distance_to(global_position) < CastleTuning.VOICE_LOCK_RANGE
	if near and not _greeted:
		_say(&"voice_door/ask")
	_greeted = near
