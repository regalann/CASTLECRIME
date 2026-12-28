class_name VanLoad
extends Interactable
## Arabanın çevresi: üstündeki ganimeti tek basışla arabaya koymak. Alanın içine düşen veya
## fırlatılan eşyayı ItemWorld kendisi sayar.

var _zone: Area3D

func _init(zone: Area3D) -> void:
	_zone = zone
	everywhere = true

func contains(point: Vector3) -> bool:
	if not is_instance_valid(_zone):
		return false
	for node in _zone.get_children():
		var shape := node as CollisionShape3D
		if shape and shape.shape is BoxShape3D:
			var half: Vector3 = (shape.shape as BoxShape3D).size * 0.5
			if AABB(-half, half * 2.0).has_point(shape.global_transform.affine_inverse() * point):
				return true
	return false

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var total := 0
	for item in hub.items.all_held(body.peer_id):
		total += item.value
	if total <= 0:
		return null
	# Sınırda duran oyuncu, elini uzatınca yetişir.
	var at := body.global_position + Vector3.UP * 0.5
	var ahead := at + InteractRules.forward(body) * (0.6 + slack)
	if not contains(at) and not contains(ahead):
		return null
	var o := InteractOffer.new(InteractOffer.LOAD, &"VAN")
	o.value = total
	o.anywhere = true
	# Arabaya bakması gerekmez; eli önüne uzanır.
	o.aim_at = body.global_position + Vector3.UP * body.body_height * InteractTuning.HAND_RATIO + InteractRules.forward(body) * 0.6
	return o

func perform(peer_id: int) -> void:
	for item in hub.items.all_held(peer_id):
		if item.value > 0:
			hub.items.secure(item)
