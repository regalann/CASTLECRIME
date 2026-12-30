class_name Cover
extends HighSwitch
## Tabloya veya papağan kafesine asılan örtü. Örtü envanterden çıkar, geri alınınca envantere döner.
## Takılıyken state = 1 + örtünün eşya numarası.

const CLOTH := &"cloth"
const MODELS: Dictionary[StringName, String] = {
	&"portrait": "res://assets/obstacles/portrait_drape.glb",
	&"parrot": "res://assets/obstacles/parrot_cover.glb",
}
## Örtülen şeyin ortasının duvara uzaklığı, m.
const AWAY: Dictionary[StringName, float] = { &"portrait": 0.0, &"parrot": CreatureTuning.PARROT_CAGE_GAP }

var _cloth: Node3D

## Örtünün modeli engelin olduğu yerde, yerden başlar.
func dress(hazard: LevelMarker) -> void:
	hazard_id = hazard.id
	_cloth = (load(MODELS[hazard.tag]) as PackedScene).instantiate()
	add_child(_cloth)
	_cloth.global_transform = Transform3D(hazard.global_basis,
			Vector3(hazard.global_position.x, hazard.global_position.y - hazard.position.y + hazard.floor_y, hazard.global_position.z)
			+ hazard.global_basis.z * AWAY[hazard.tag])
	_cloth.hide()

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var o := super(body, slack)
	if o == null or o.blocker:
		return o
	if state == OFF and hub.items.carried(body.peer_id, CLOTH) == null:
		o.block(InteractOffer.NEEDS_CLOTH)
	elif state != OFF and hub.items.free_slot(body.peer_id, false) < 0:
		o.block(InteractOffer.POCKETS_FULL)
	return o

func _action() -> StringName:
	return InteractOffer.COVER if state == OFF else InteractOffer.UNCOVER

func perform(peer_id: int) -> void:
	if state == OFF:
		var cloth := hub.items.carried(peer_id, CLOTH)
		hub.items.use_up(cloth)
		hub.set_state(key, 1 + cloth.item_id)
		announce(true)
	else:
		var cloth := hub.items.item(state - 1)
		hub.set_state(key, OFF)
		announce(false)
		hub.items.take(peer_id, cloth)

## Tablonun ayrı bir SWITCH noktası yoktur.
func announce(on: bool) -> void:
	EventBus.switch_changed.emit(hazard_id, marker.tag, on, marker.id if marker.kind == LevelMarker.Kind.SWITCH else -1)

func on_state_changed(_sudden: bool) -> void:
	_cloth.visible = state != OFF
