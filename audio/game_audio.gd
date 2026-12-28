class_name GameAudio
extends Node3D
## Oyunun bütün sesi, konuşma dışında. Ana sahneye bir tane konur, menüde ve oyunda açık kalır.
## Kimse onu çağırmaz: EventBus'ı ve grupları dinler. Kullanımı: audio/README.md

## Oyuncunun gövdesi; yoksa null.
static func find_player(tree: SceneTree, peer_id: int) -> Node3D:
	for body: Node3D in tree.get_nodes_in_group(&"players"):
		if body.get(&"peer_id") == peer_id:
			return body
	return null

## Şu an kurulu olan şato; yoksa null.
static func find_castle(tree: SceneTree) -> Level:
	var node := tree.get_first_node_in_group(&"level_player_spawn")
	while node and not node is Level:
		node = node.get_parent()
	return node as Level
