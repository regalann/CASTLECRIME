class_name VoiceMemory
extends RefCounted
## Son konuşmaların kısa süreli hafızası (papağan için). Yalnızca host'un belleğinde durur:
## dosyaya yazılmaz, birkaç saniye sonra silinir, kimse dinlemiyorsa hiç tutulmaz.

const KEEP_MSEC := 5000

## Hafızayı kullanan yankı sayısı; sıfırken hiçbir şey hatırlanmaz.
var listeners := 0: set = _set_listeners

var _blocks: Dictionary[int, Array] = {}    # peer_id -> [[zaman, paket], ...]

func add(peer_id: int, now: int, packet: PackedByteArray) -> void:
	if listeners == 0 or packet.size() <= VoicePacket.HEADER_SIZE:
		return
	var list: Array = _blocks.get_or_add(peer_id, [])
	list.append([now, packet])

func forget_old(now: int) -> void:
	for peer_id: int in _blocks.keys():
		var list := _blocks[peer_id]
		while not list.is_empty() and now - list[0][0] > KEEP_MSEC:
			list.pop_front()
		if list.is_empty():
			_blocks.erase(peer_id)

func forget(peer_id: int) -> void:
	_blocks.erase(peer_id)

## Kişinin `since` anından sonraki paketleri, eskiden yeniye.
func since(peer_id: int, from: int) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	for entry: Array in _blocks.get(peer_id, []):
		if entry[0] >= from:
			out.append(entry[1])
	return out

## Kişinin son paketinin zamanı; hiç yoksa -1.
func last_time(peer_id: int) -> int:
	var list: Array = _blocks.get(peer_id, [])
	return -1 if list.is_empty() else list[-1][0]

func _set_listeners(value: int) -> void:
	listeners = maxi(value, 0)
	if listeners == 0:
		_blocks.clear()
