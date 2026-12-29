class_name BadNetwork
extends Node
## Test için kötü internet: bir porta geleni gecikme, oynama ve kayıpla host'a taşır.

var delay_ms := 80.0   # tek yön
var jitter_ms := 30.0
var loss := 0.05
## Bu paket kaybolsun mu? Test kendi kuralını koyabilir: func(kaçıncı bağlantı, host'tan mı) -> bool
var loses := func(_link: int, _from_host: bool) -> bool: return randf() < loss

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
	for i in _links.size():
		_carry(i, _links[i][0], _links[i][1], false)
		_carry(i, _links[i][1], _links[i][0], true)
	var now := Time.get_ticks_msec()
	var waiting: Array = []
	for item: Array in _queue:
		if item[0] <= now:
			item[1].put_packet(item[2])
		else:
			waiting.append(item)
	_queue = waiting

func _carry(link: int, from: PacketPeerUDP, to: PacketPeerUDP, from_host: bool) -> void:
	while from.get_available_packet_count() > 0:
		var packet := from.get_packet()
		if not loses.call(link, from_host):
			_queue.append([Time.get_ticks_msec() + delay_ms + randf() * jitter_ms, to, packet])
