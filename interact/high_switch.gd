class_name HighSwitch
extends Interactable
## Yüksekteki kol, sürgü veya kapak. Tutacağı 2,55 m'dedir; yetişmek için boy istemek gerekir.
## Durumu değişince host switch_changed yayar, engelin kendisi ona göre davranır.

enum { OFF, ON }

const DEPTH := 0.15   # m, tutacak duvarın bu kadar önünde

var marker: LevelMarker
var hazard_id := -1

func setup(from: LevelMarker) -> void:
	marker = from
	hazard_id = from.settings.get("hazard", -1)

func grip() -> Vector3:
	return global_transform * Vector3(0.0, 0.0, DEPTH)

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var at := grip()
	if InteractRules.flat_distance(body.global_position, at) > InteractTuning.ARM + slack \
			or absf(body.global_position.y - marker.floor_y) > InteractTuning.REACH_DOWN \
			or InteractRules.out_of_sight(body, at):
		return null
	var o := InteractOffer.new(_action(), StringName("SWITCH_" + String(marker.tag).to_upper()))
	o.aimed(at, InteractTuning.AIM_SWITCH)
	InteractRules.check_reach(o, body, at, InteractTuning.SWITCH_SLACK)
	return o

func _action() -> StringName:
	return InteractOffer.RELEASE if state == ON else InteractOffer.PULL

func perform(_peer_id: int) -> void:
	hub.set_state(key, OFF if state == ON else ON)
	announce(state == ON)

func announce(on: bool) -> void:
	EventBus.switch_changed.emit(hazard_id, marker.tag, on, marker.id)
