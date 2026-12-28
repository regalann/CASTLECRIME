class_name ItemHandle
extends Interactable
## Eşyanın E ile alınan ucu.

var item: GameItem

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	if not item.is_free():
		return null
	var grab := item.grab_point()
	var arm := InteractTuning.ARM + slack + maxf(item.half_width() - 0.2, 0.0)
	if InteractRules.flat_distance(body.global_position, grab) > arm \
			or grab.y < body.global_position.y - InteractTuning.REACH_DOWN \
			or InteractRules.out_of_sight(body, grab):
		return null
	var o := InteractOffer.new(InteractOffer.TAKE, ItemCatalog.subject(item.tag))
	o.value = item.value
	o.aimed(item.global_transform * Vector3(0.0, item.size.y * 0.5, 0.0),
			maxf(InteractTuning.AIM_ITEM, item.size[item.size.max_axis_index()] * 0.5))
	var ground := InteractRules.floor_under(body)
	if is_nan(ground):
		return o.block(InteractOffer.JUMPING)
	if grab.y > ground + body.reach() + InteractTuning.REACH_SLACK:
		return o.block(InteractOffer.TOO_HIGH, grab.y - ground - Tuning.REACH_ABOVE_HEAD)
	if hub.items.free_slot(body.peer_id, item.large) < 0:
		var hands_busy := item.large or hub.items.held(body.peer_id, InteractTuning.HANDS) != null
		return o.block(InteractOffer.HANDS_FULL if hands_busy else InteractOffer.POCKETS_FULL)
	return o

func perform(peer_id: int) -> void:
	hub.items.take(peer_id, item)
