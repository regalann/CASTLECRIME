class_name EnetWatch
extends RefCounted
## Oyun donunca ENet'i ayrı bir iş parçacığında sürdürür; oyun akarken yalnızca bekler.
## Yavaş bilgisayar bir şatoyu ilk kez çizerken bir dakikaya yakın donar. O sırada bağlantıya bakan olmazsa:
## - Arkadaşların gecikmesi saniyelerce görünür. ENet kaybolan önemli haberi buna göre yeniden yollar, haber oyun
##   açıldıktan sonra bile 50 saniyeye kadar gelmez.
## - Hareket ve ses paketleri işletim sisteminin kutusunu doldurur (Windows'ta 64 KB), önemli haberler dışarıda kalır.
## - Donan, çökmüş sanılır. Boş bir paket "dondum ama buradayım" demektir; oyun çökerse bu da kesilir.

const FROZEN_AFTER := 500  # ms, oyun bu kadar uğramazsa donmuştur
const STEP := 10           # ms
const SIGN_EVERY := 1000   # ms, donarken yaşadığını bu arayla bildirir
## Donarken en çok bu kadar olay saklanır; dolunca okunmaz, ENet yollayanı bekletir.
const MAX_KEPT := 4096

var _socket: ENetConnection
var _lock := Mutex.new()
var _thread := Thread.new()
var _stopped := false
var _visited := Time.get_ticks_msec()  # oyunun son uğradığı an
var _signed := 0                       # son "buradayım" anı
var _kept: Array[Array] = []           # donarken gelenler, geliş sırasıyla
var _flow := {}                        # onların içindeki hareket ve ses: [kişi, kanal] -> son paket

func _init(socket: ENetConnection) -> void:
	_socket = socket
	_thread.start(_run)

## Bağlantıyı kapatmadan önce. Kilitliyken çağrılmaz.
func stop() -> void:
	_stopped = true
	if _thread.is_started():
		_thread.wait_to_finish()

## ENet aynı anda iki yerden kullanılamaz; ona dokunan her iş bununla sarılır.
func lock() -> void:
	_lock.lock()

func unlock() -> void:
	_lock.unlock()

## Oyun donmadı, bağlantıya kendisi bakıyor.
func visit() -> void:
	_lock.lock()
	_visited = Time.get_ticks_msec()
	_flow.clear()
	_lock.unlock()

## [tür, kişi, bağlanırken verdiği numara, kanal], paketse arkasından [bayraklar, veri]
func next_event() -> Array:
	_lock.lock()
	var event: Array = _kept.pop_front() if _kept else _read()
	_lock.unlock()
	return event

func _read() -> Array:
	var event := _socket.service()
	if event[0] == ENetConnection.EVENT_RECEIVE:
		var peer: ENetPacketPeer = event[1]
		event.append_array([peer.get_packet_flags(), peer.get_packet()])
	return event

func _run() -> void:
	while not _stopped:
		OS.delay_msec(STEP)
		_lock.lock()
		if Time.get_ticks_msec() - _visited > FROZEN_AFTER:
			_keep_alive()
		_lock.unlock()

func _keep_alive() -> void:
	if Time.get_ticks_msec() - _signed >= SIGN_EVERY:
		_signed = Time.get_ticks_msec()
		for peer in _socket.get_peers():
			if peer.get_state() == ENetPacketPeer.STATE_CONNECTED:
				peer.send(1, PackedByteArray(), ENetPacketPeer.FLAG_UNSEQUENCED)
	for i in MAX_KEPT:
		if _kept.size() >= MAX_KEPT:
			return
		var event := _read()
		if event[0] in [ENetConnection.EVENT_NONE, ENetConnection.EVENT_ERROR]:
			return
		if event[0] == ENetConnection.EVENT_RECEIVE and not event[4] & ENetPacketPeer.FLAG_RELIABLE:
			# Bir dakikalık hareket ve ses, oyun açılınca bir işe yaramaz; yalnızca sonuncusu kalır.
			var key := [event[1], event[3]]
			if _flow.has(key):
				_kept.remove_at(_kept.rfind(_flow[key]))
			_flow[key] = event
		_kept.append(event)
