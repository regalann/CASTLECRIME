class_name KeyPuller
extends Interactable
## Kurmalı askerin sırtındaki anahtarı çekmek. Hangi askerin arkasında olunduğunu askerin kendisi söyler.

func _ready() -> void:
	everywhere = true

func _soldier(body: PlayerBody) -> Node3D:
	for node in get_tree().get_nodes_in_group(&"obstacles"):
		if node is Node3D and node.has_method(&"can_pull_key") and node.call(&"can_pull_key", body.global_position):
			return node
	return null

func offer(body: PlayerBody, _slack := 0.0) -> InteractOffer:
	var soldier := _soldier(body)
	if soldier == null:
		return null
	var o := InteractOffer.new(InteractOffer.PULL, &"SOLDIER_KEY")
	return o.aimed(soldier.global_position + Vector3.UP, InteractTuning.AIM_DOOR)

func perform(peer_id: int) -> void:
	var soldier := _soldier(hub.body_of(peer_id))
	if soldier:
		EventBus.key_pulled.emit(soldier.get(&"obstacle_id"), soldier.get(&"member_id"))
