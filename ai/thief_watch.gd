class_name ThiefWatch
extends RefCounted
## Canlıların hırsız listesi: kim ortada, kim nereye saklandı, kim zindanda.
## Gövdeleri "players" grubundan okur; saklanma ve zindan EventBus'tan gelir.

var hidden: Dictionary[int, int] = {}   # oyuncu -> saklanma yerinin LevelMarker kimliği
var spot_state: Dictionary[int, int] = {}  # saklanma yeri -> HideSpot.AJAR, HOLDING...
var jailed: Dictionary[int, bool] = {}
var loot: Dictionary[int, int] = {}     # taşınan eşya -> taşıyan

var _tree: SceneTree

func _init(tree: SceneTree) -> void:
	_tree = tree

func reset() -> void:
	hidden.clear()
	spot_state.clear()
	jailed.clear()
	loot.clear()

func bodies() -> Array[PlayerBody]:
	var found: Array[PlayerBody] = []
	for node in _tree.get_nodes_in_group(&"players"):
		if node is PlayerBody and not node.is_queued_for_deletion():
			found.append(node)
	return found

func body_of(peer_id: int) -> PlayerBody:
	for body in bodies():
		if body.peer_id == peer_id:
			return body
	return null

func is_loose(peer_id: int) -> bool:
	return not hidden.has(peer_id) and not jailed.has(peer_id)

## Görülebilen ve kovalanabilenler: saklı veya zindanda olmayan herkes.
func loose() -> Array[PlayerBody]:
	return bodies().filter(func(b: PlayerBody) -> bool: return is_loose(b.peer_id))

func carries_loot(peer_id: int) -> bool:
	return peer_id in loot.values()

## O yerde saklanan oyuncu; yoksa 0.
func inside(spot_id: int) -> int:
	for id in hidden:
		if hidden[id] == spot_id:
			return id
	return 0

## Kopup dönen oyuncunun kimliği değişir; kaydı da taşınır.
func rename(old_id: int, new_id: int) -> void:
	for record: Dictionary in [hidden, jailed]:
		if record.has(old_id):
			record[new_id] = record[old_id]
			record.erase(old_id)
	for item in loot:
		if loot[item] == old_id:
			loot[item] = new_id

func remove(peer_id: int) -> void:
	hidden.erase(peer_id)
