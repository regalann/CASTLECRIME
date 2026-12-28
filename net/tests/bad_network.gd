class_name BadNetwork
extends Node
## Test için kötü internet: bir porta geleni gecikme, oynama ve kayıpla host'a taşır.

var delay_ms := 80.0   # tek yön
var jitter_ms := 30.0
var loss := 0.05

var _server := UDPServer.new()
var _target_port: int
var _links: Array = []    # [istemci tarafı, host tarafı]
var _queue: Array = []    # [zaman, alıcı, paket]

func start(listen_port: int, target_port: int) -> Error:
	_target_port = target_port
	return _server.listen(listen_port, "127.0.0.1")

func _process(_delta: float) -> void:
	_server.poll()
	while _server.is_connection_available():
		var upstream := PacketPeerUDP.new()
		upstream.connect_to_host("127.0.0.1", _target_port)
		_links.append([_server.take_connection(), upstream])
	for link: Array in _links:
		_carry(link[0], link[1])
		_carry(link[1], link[0])
	var now := Time.get_ticks_msec()
	var waiting: Array = []
	for item: Array in _queue:
		if item[0] <= now:
			item[1].put_packet(item[2])
		else:
			waiting.append(item)
	_queue = waiting

func _carry(from: PacketPeerUDP, to: PacketPeerUDP) -> void:
	while from.get_available_packet_count() > 0:
		var packet := from.get_packet()
		if randf() >= loss:
			_queue.append([Time.get_ticks_msec() + delay_ms + randf() * jitter_ms, to, packet])
