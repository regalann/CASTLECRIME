class_name LockedDoor
extends Door
## Elle açılmayan kapının ortak yanı. İçeriden herkes açar. Sahip geçerken kısa süre açılır, ardından
## kapanır; arkasından süzülen girebilir.

enum { LISTENING = 2, REFUSING = 3, UNLOCKED = 4 }

const FRONT := 1.6   # m, kapının önünde sayılan yer

var lock: LevelMarker

func setup_lock(hazard: LevelMarker) -> void:
	lock = hazard

func is_passable() -> bool:
	return state == OPEN or state == UNLOCKED

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	if is_passable():
		return null
	var o := super(body, slack)
	if o == null:
		return null
	o.subject = StringName(String(lock.tag).to_upper())
	return o if to_local(body.global_position).z < 0.0 else _front_offer(body, o)

## Dışarıdan bakana ne istendiğini söyler.
func _front_offer(_body: PlayerBody, o: InteractOffer) -> InteractOffer:
	return o

func perform(_peer_id: int) -> void:
	hub.set_state(key, UNLOCKED)

func _physics_process(delta: float) -> void:
	if not hub.is_host() or not hub.is_open or state == UNLOCKED:
		return
	if state != OPEN:
		if creature_near():
			hub.set_state(key, OPEN)
			return
		tick(delta)
	elif not _keep_open() and not is_doorway_busy():
		hub.set_state(key, CLOSED)

## Yalnızca host, kapalıyken.
func tick(_delta: float) -> void:
	pass

func _keep_open() -> bool:
	return false

## Kapının önünde duranlar.
func waiting() -> Array[PlayerBody]:
	return hub.bodies().filter(func(body: PlayerBody) -> bool:
		var at := to_local(body.global_position)
		return absf(at.y) < 1.0 and absf(at.x) < opening.x * 0.5 + 0.2 and at.z > 0.0 and at.z < FRONT \
				and not hub.hiding.is_hidden(body.peer_id))

func _say(cue: StringName) -> void:
	hub.play(cue, global_position + Vector3.UP * 1.5)
