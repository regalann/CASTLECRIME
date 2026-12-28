class_name CellDoor
extends Door
## Zindanın kapısı. İçeride tutulan açamaz; dışarıdan bir arkadaşı basılı tutarak açar.

func _make_leaf(width: float, height: float, side: float) -> Node3D:
	return leaf_from("res://assets/structure/dungeon_cell_door.glb", "cell_door", width, height, side)

func _cue() -> StringName:
	return &"jail/open" if state == OPEN else &"jail/close"

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var o := super(body, slack)
	if o == null:
		return null
	o.subject = &"CELL_DOOR"
	if state == CLOSED and not hub.jail.is_empty():
		o.action = InteractOffer.FREE
		o.hold_time = InteractTuning.FREE_TIME
		if hub.jail.has(body.peer_id):
			o.block(InteractOffer.LOCKED_IN)
	return o

func perform(peer_id: int) -> void:
	super(peer_id)
	if state == OPEN:
		hub.jail.free_everyone()
