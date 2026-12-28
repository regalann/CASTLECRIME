class_name HeldSwitch
extends HighSwitch
## E basılı tutulduğu sürece çalışan yüksek parça. Tutan uzaklaşırsa, kısalırsa veya saklanırsa bırakmış sayılır.

const HELD := 3   # tutulurken state = HELD + tutanın kimliği; altı türün kendi durumlarıdır

func holder() -> int:
	return maxi(state - HELD, 0)

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var o := super(body, slack)
	if o == null:
		return null
	o.sustained = true
	if not o.blocker and holder() and holder() != body.peer_id:
		o.block(InteractOffer.OCCUPIED)
	return o

func _action() -> StringName:
	return InteractOffer.HOLD

func perform(peer_id: int) -> void:
	if not holder():
		become(HELD + peer_id)
		announce(true)

func release(peer_id: int) -> void:
	if holder() == peer_id:
		become(OFF)
		announce(false)

func become(next: int) -> void:
	hub.set_state(key, next)

func _physics_process(delta: float) -> void:
	if not hub.is_host():
		return
	if holder() and not (hub.is_open and hub.can_keep(holder(), self)):
		release(holder())
	elif hub.is_open:
		tick(delta)

## Yalnızca host, soygun sürerken.
func tick(_delta: float) -> void:
	pass
