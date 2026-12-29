class_name NetDoor
extends RefCounted
## Oda kuranın modemindeki kapı (UPnP): başka evdeki arkadaş, ek program kurmadan internet adresiyle girsin diye.
## Yalnızca oyunun kapısı, yalnızca bu bilgisayara açılır ve oda kapanınca kapanır. Oyun çökerse modem onu bir saat
## içinde kendisi kapatır. Modeme sormak saniyeler sürer, bu yüzden hepsi ayrı bir iş parçacığında olur.

enum State { CLOSED, OPENING, OPEN, FAILED }

const NO_ROUTER := &"net_door_no_router"  # modem cevap vermedi; UPnP kapalı olabilir
const REFUSED := &"net_door_refused"      # modem kapıyı açmadı
const SHARED := &"net_door_shared"        # internet adresi başka evlerle ortak, dışarıdan ulaşılamaz

const LEASE := 3600       # sn, modem kapıyı bu kadar açık tutar; oda sürdükçe yarısında yenilenir
const LOOK_FOR := 1000    # ms; motor dört tür modemi sırayla arar, bulamazsa bunun dört katı sürer
const SPARE_PORTS := 5    # kapı evdeki başka bir bilgisayardaysa sonrakiler denenir

## Ekransız çalışan testler ve denemeler gerçek modeme dokunmasın.
static var enabled := DisplayServer.get_name() != "headless"
## Testler yerine sahte modem koyar.
static var new_router := func() -> Object: return UPNP.new()

var state := State.CLOSED
var address := ""       # arkadaşın "Katıl"a yazacağı; yalnızca OPEN iken dolu
var problem := &""      # yalnızca FAILED iken dolu
var _errand: Errand

func open(port: int) -> void:
	if not enabled:
		return
	close()
	_errand = Errand.new(port, _errand, _on_news)
	_become(State.OPENING)

func close() -> void:
	if _errand:
		_errand.done = true
	if state != State.CLOSED:
		_become(State.CLOSED)

## Oyun kapanıyor: modemdeki kapı da kapanana kadar bekler.
func close_for_good() -> void:
	close()
	if _errand:
		_errand.finish()
	_errand = null

func _on_news(errand: Errand, news: State, detail: String) -> void:
	if errand == _errand and not errand.done:
		_become(news, detail)

func _become(new_state: State, detail := "") -> void:
	state = new_state
	address = detail if state == State.OPEN else ""
	problem = StringName(detail) if state == State.FAILED else &""
	# Adres yazılmaz: günlük arkadaşlara ve internete yollanan bir dosyadır.
	if state == State.OPEN:
		NetLog.write("Modemin kapısı açıldı, internetten girilebilir")
	elif state == State.FAILED:
		NetLog.write("Modemin kapısı açılamadı: %s" % problem)
	EventBus.internet_door_changed.emit()

## İnternetten ulaşılabilen bir adres mi? Ev ağı, sağlayıcının evler arasında paylaştırdığı (100.64-100.127) ve boş
## adresler değildir.
static func is_public(ip: String) -> bool:
	var parts := ip.split(".")
	if parts.size() != 4 or not ip.is_valid_ip_address():
		return false
	var a := parts[0].to_int()
	var b := parts[1].to_int()
	return not (a in [0, 10, 127] or a >= 224 or (a == 100 and b in range(64, 128)) or (a == 169 and b == 254)
			or (a == 172 and b in range(16, 32)) or (a == 192 and b == 168))

## Bir odanın kapısı: açar, oda sürdükçe yeniler, sonunda kapatır.
class Errand extends RefCounted:
	var done := false
	var _port: int
	var _before: Errand
	var _tell: Callable
	var _thread := Thread.new()
	var _router: Object
	var _outside := 0  # modemde açılan kapı
	var _lease := LEASE

	## before: önceki odanın işi. O kapıyı kapatmadan yenisi açılırsa, kapatırken yenisini de kapatırdı.
	func _init(port: int, before: Errand, tell: Callable) -> void:
		_port = port
		_before = before
		_tell = tell
		_router = NetDoor.new_router.call()
		UPNPDevice.new()  # motor bu türü ilk kez başka iş parçacığında açınca günlüğe uyarı yazıyor
		_thread.start(_run)

	func finish() -> void:
		if _thread.is_started():
			_thread.wait_to_finish()

	func _run() -> void:
		if _before:
			_before.finish()
			_before = null
		if done:
			return
		var answer := _open()
		_tell.call_deferred(self, answer[0], answer[1])
		var renew_at := Time.get_ticks_msec() + LEASE * 500
		while _outside and not done:
			OS.delay_msec(100)
			if _lease and Time.get_ticks_msec() > renew_at:
				renew_at += LEASE * 500
				_map(_outside)
		if _outside:
			_router.delete_port_mapping(_outside, "UDP")

	func _open() -> Array:
		var trouble := _find()
		if trouble:
			return [State.FAILED, trouble]
		var ip: String = _router.query_external_address()
		if ip != "" and ip != "0.0.0.0" and not NetDoor.is_public(ip):
			return [State.FAILED, SHARED]
		if not NetDoor.is_public(ip):
			return [State.FAILED, NO_ROUTER]  # modem bulundu ama internete bağlı değil ya da adresini söylemiyor
		for port in range(_port, _port + SPARE_PORTS):
			if done:
				break
			var result := _map(port)
			if result == UPNP.UPNP_RESULT_SUCCESS:
				_outside = port
				return [State.OPEN, ip if port == NetConfig.DEFAULT_PORT else "%s:%d" % [ip, port]]
			if result == UPNP.UPNP_RESULT_NOT_AUTHORIZED:
				break
		return [State.FAILED, REFUSED]

	## Bulunca boş, bulamayınca neden. Önce ev ağında arar: Radmin VPN ya da sanal makine açıksa işletim sisteminin
	## seçtiği ağ yanlış olabilir.
	func _find() -> StringName:
		for network: String in [NetAddress.home(), ""]:
			if done:
				break
			_router.discover_multicast_if = network
			_router.discover(LOOK_FOR)
			for i: int in _router.get_device_count():
				match _router.get_device(i).igd_status:
					UPNPDevice.IGD_STATUS_OK:
						return &""
					UPNPDevice.IGD_STATUS_DISCONNECTED:
						return SHARED  # modem, adresi ortak olunca kendini internete bağlı saymaz
		return NO_ROUTER

	func _map(port: int) -> int:
		var result: int = _router.add_port_mapping(port, _port, "CASTLECRIME", "UDP", _lease)
		if result != UPNP.UPNP_RESULT_SUCCESS and _lease:
			# Bazı modemler süreli kapı açmaz ve bunu her biri başka bir hatayla söyler.
			result = _router.add_port_mapping(port, _port, "CASTLECRIME", "UDP", 0)
			if result == UPNP.UPNP_RESULT_SUCCESS:
				_lease = 0
		return result
