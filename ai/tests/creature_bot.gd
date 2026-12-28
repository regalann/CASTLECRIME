extends MainBot
## Asıl oyunu ayrı süreçte açan arkadaş; canlıları nasıl gördüğünü bildirir. test_two_machines.gd açar.

var _errors := ErrorCatcher.new()

func _ready() -> void:
	OS.add_logger(_errors)
	super()

func _exit_tree() -> void:
	OS.remove_logger(_errors)

func creatures() -> Dictionary:
	var part: Creatures = main.world.get_node("Creatures")
	if part.castle_owner == null or main.world.is_waiting():
		return {}
	return {
		"owner_state": part.castle_owner.state,
		"owner_at": part.castle_owner.global_position,
		"cat_state": part.cats[0].state if part.cats else -1,
		"cat_at": part.cats[0].global_position if part.cats else Vector3.ZERO,
		"geese_state": part.flocks[0].state if part.flocks else -1,
		"geese_at": part.flocks[0].geese.map(func(g: Goose) -> Vector3: return g.global_position) if part.flocks else [],
		"errors": _errors.take(),
	}
