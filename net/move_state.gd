class_name MoveState
extends RefCounted
## Bir oyuncunun bir andaki duruşu ve bunun paket biçimi.

const SIZE := 26

var peer_id: int
var stamp: int       ## gönderenin saati, ms
var epoch: int       ## her ışınlamada artar; öncesinden kalan paketleri ayırır
var gait: int        ## MovementRules.Gait
var position: Vector3
var yaw: float
var pitch: float

func write(buffer: StreamPeerBuffer) -> void:
	buffer.put_u32(peer_id)
	buffer.put_u32(stamp)
	buffer.put_u8(epoch)
	buffer.put_u8(gait)
	buffer.put_float(position.x)
	buffer.put_float(position.y)
	buffer.put_float(position.z)
	buffer.put_16(_pack_angle(yaw))
	buffer.put_16(_pack_angle(pitch))

static func read(buffer: StreamPeerBuffer) -> MoveState:
	var s := MoveState.new()
	s.peer_id = buffer.get_u32()
	s.stamp = buffer.get_u32()
	s.epoch = buffer.get_u8()
	s.gait = buffer.get_u8()
	s.position = Vector3(buffer.get_float(), buffer.get_float(), buffer.get_float())
	s.yaw = _unpack_angle(buffer.get_16())
	s.pitch = _unpack_angle(buffer.get_16())
	return s

## Boş liste tek baytla gider: Godot boş bayt dizisini girdisiz çağrı diye yollar, karşıda işlev hiç çalışmaz.
static func encode(states: Array) -> PackedByteArray:
	if states.is_empty():
		return PackedByteArray([0])
	var buffer := StreamPeerBuffer.new()
	for s: MoveState in states:
		s.write(buffer)
	return buffer.data_array

## Bozuk pakette boş liste döner.
static func decode(data: PackedByteArray) -> Array[MoveState]:
	var result: Array[MoveState] = []
	if data.size() % SIZE != 0:
		return result
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = data
	for i in data.size() / SIZE:
		var s := read(buffer)
		if not s.position.is_finite():
			return []
		result.append(s)
	return result

## İki duruşun arası; t 0-1. 1'den büyükse aynı hızla biraz ilerisi.
static func blend(a: MoveState, b: MoveState, t: float) -> MoveState:
	var s := MoveState.new()
	s.peer_id = b.peer_id
	s.stamp = b.stamp
	s.epoch = b.epoch
	s.gait = b.gait
	s.position = a.position.lerp(b.position, t)
	s.yaw = lerp_angle(a.yaw, b.yaw, t)
	s.pitch = lerp_angle(a.pitch, b.pitch, t)
	return s

static func _pack_angle(angle: float) -> int:
	return roundi(wrapf(angle, -PI, PI) / PI * 32767.0)

static func _unpack_angle(value: int) -> float:
	return value / 32767.0 * PI
