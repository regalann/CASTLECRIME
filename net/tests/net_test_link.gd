class_name NetTestLink
extends Node
## Testin (host) bot süreçlerine komut verip cevap beklediği hat. İki tarafta da /root/NetTestLink.

const NODE_NAME := "NetTestLink"

## Botta komutları yapan nesne; testte boş.
var worker: Object
var _answers: Dictionary[int, Variant] = {}
var _next := 0

static func open(tree: SceneTree, p_worker: Object = null) -> NetTestLink:
	var link := NetTestLink.new()
	link.name = NODE_NAME
	link.worker = p_worker
	tree.root.add_child.call_deferred(link)
	return link

## Cevap gelmezse null.
func ask(peer_id: int, method: StringName, args: Array = [], wait := 10.0) -> Variant:
	_next += 1
	var id := _next
	_do.rpc_id(peer_id, id, method, args)
	var deadline := Time.get_ticks_msec() + wait * 1000.0
	while not _answers.has(id) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var answer: Variant = _answers.get(id)
	_answers.erase(id)
	return answer

@rpc("authority", "call_remote", "reliable")
func _do(id: int, method: StringName, args: Array) -> void:
	var result: Variant = await worker.callv(method, args)
	if Net.is_online():
		_answer.rpc_id(Net.HOST_ID, id, result)

@rpc("any_peer", "call_remote", "reliable")
func _answer(id: int, result: Variant) -> void:
	_answers[id] = result
