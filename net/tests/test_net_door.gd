extends TestCase
## Modemde kapı açma (NetDoor), sahte modemle. Gerçek modem yazılımıyla da denendi: net/README.md.

class FakeRouter extends RefCounted:
	var discover_multicast_if := ""
	var ip := "88.10.20.30"
	var network := NetAddress.home()  # modem yalnızca bu ağda aranınca bulunur
	var alive := true
	var status := UPNPDevice.IGD_STATUS_OK
	var taken: Array[int] = []    # evdeki başka bilgisayarların kapıları
	var only_permanent := false
	var slow := 0                 # ms, aranması
	var open := {}                # açık kapı -> [içerideki kapı, süre]
	var log: Array = []

	func discover(_timeout: int) -> int:
		OS.delay_msec(slow)
		return 0

	func get_device_count() -> int:
		return 1 if alive and discover_multicast_if == network else 0

	func get_device(_index: int) -> UPNPDevice:
		var device := UPNPDevice.new()
		device.igd_status = status
		return device

	func query_external_address() -> String:
		return ip

	func add_port_mapping(port: int, inside: int, _name: String, proto: String, lease: int) -> int:
		if port in taken:
			return UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING
		if only_permanent and lease:
			return UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED
		open[port] = [inside, lease]
		log.append(["açıldı", port, proto])
		return UPNP.UPNP_RESULT_SUCCESS

	func delete_port_mapping(port: int, proto: String) -> int:
		open.erase(port)
		log.append(["kapandı", port, proto])
		return UPNP.UPNP_RESULT_SUCCESS

const PORT := NetConfig.DEFAULT_PORT
var router: FakeRouter
var door: NetDoor
var _usual: Callable

func before_each() -> void:
	_usual = NetDoor.new_router
	router = FakeRouter.new()
	NetDoor.new_router = func() -> Object: return router
	NetDoor.enabled = true
	door = NetDoor.new()

func after_each() -> void:
	door.close_for_good()
	NetDoor.new_router = _usual
	NetDoor.enabled = false

func _settled() -> void:
	for i in 300:
		if door.state != NetDoor.State.OPENING:
			return
		await get_tree().process_frame

func test_opens_and_closes_only_our_door() -> void:
	var states: Array = []
	var note := func() -> void: states.append(door.state)
	EventBus.internet_door_changed.connect(note)
	door.open(PORT)
	await _settled()
	equal("arkadaşın yazacağı adres", door.address, "88.10.20.30")
	equal("yalnızca oyunun kapısı, süreli", router.open, {PORT: [PORT, NetDoor.LEASE]})
	door.close_for_good()
	equal("oda kapanınca kapı da kapanır", router.open, {})
	equal("yalnızca UDP", router.log, [["açıldı", PORT, "UDP"], ["kapandı", PORT, "UDP"]])
	equal("kapanınca adres silinir", door.address, "")
	equal("arayüz her adımı duyar", states, [NetDoor.State.OPENING, NetDoor.State.OPEN, NetDoor.State.CLOSED])
	EventBus.internet_door_changed.disconnect(note)

func test_reasons() -> void:
	var cases: Array = [
		["modem yok", {"alive": false}, NetDoor.NO_ROUTER],
		["modem internete bağlı değil", {"ip": ""}, NetDoor.NO_ROUTER],
		["adresi ortak diye kendini bağlı saymayan modem", {"status": UPNPDevice.IGD_STATUS_DISCONNECTED}, NetDoor.SHARED],
		["evler arasında paylaşılan adres", {"ip": "100.72.1.2"}, NetDoor.SHARED],
		["modemin önünde başka modem", {"ip": "192.168.1.5"}, NetDoor.SHARED],
		["modem açmıyor", {"taken": range(PORT, PORT + NetDoor.SPARE_PORTS)}, NetDoor.REFUSED],
	]
	for case: Array in cases:
		router = FakeRouter.new()
		for key: String in case[1]:
			if key == "taken":
				router.taken.assign(case[1][key])
			else:
				router.set(key, case[1][key])
		door.open(PORT)
		await _settled()
		equal(case[0], [door.state, door.problem, door.address], [NetDoor.State.FAILED, case[2], ""])
		equal("%s: açık kapı kalmaz" % case[0], router.open, {})

func test_difficult_routers() -> void:
	router.taken = [PORT, PORT + 1]
	door.open(PORT)
	await _settled()
	equal("kapı evdeki başka bilgisayardaysa sıradaki açılır, adrese yazılır", door.address, "88.10.20.30:%d" % (PORT + 2))
	equal("içeride yine oyunun kapısına gider", router.open, {PORT + 2: [PORT, NetDoor.LEASE]})

	var second := FakeRouter.new()
	second.only_permanent = true
	second.network = ""
	var first := router
	router = second
	door.open(PORT)
	await _settled()
	equal("yeni oda, eskisinin kapısını kapatır", first.open, {})
	equal("süreli açmayan modemde süresiz açılır; ev ağında bulunmayan modem ötekilerde aranır", second.open, {PORT: [PORT, 0]})

## Modem aranırken oda kapanırsa kapı sonradan açık kalmamalı.
func test_leaving_while_looking() -> void:
	router.slow = 300
	door.open(PORT)
	door.close()
	equal("hemen kapalı görünür", door.state, NetDoor.State.CLOSED)
	door.close_for_good()
	await frames(3)
	equal("sonradan açılmaz", [door.state, router.open], [NetDoor.State.CLOSED, {}])

func test_public_addresses() -> void:
	for ip: String in ["88.10.20.30", "100.63.0.1", "100.128.0.1", "172.15.0.1", "192.169.0.1", "26.1.2.3"]:
		check("%s internette görünür" % ip, NetDoor.is_public(ip))
	for ip: String in ["", "abc", "0.0.0.0", "10.0.0.1", "100.64.0.1", "100.127.9.9", "127.0.0.1", "169.254.1.1", "172.16.0.1",
			"172.31.0.1", "192.168.1.1", "240.0.0.1", "2a02::1"]:
		check("'%s' görünmez" % ip, not NetDoor.is_public(ip))

## Odayı Net kurunca kapı açılır, bitince kapanır; konuk hiçbir modeme dokunmaz.
func test_room() -> void:
	var port := NetTestLink.free_port()
	equal("oda kuruldu", Net.host("Host", EnetTransport.new(port)), OK)
	for i in 300:
		if Net.door.state == NetDoor.State.OPEN:
			break
		await get_tree().process_frame
	equal("adres", Net.door.address, "88.10.20.30:%d" % port)
	Net.leave()
	equal("oda bitti", Net.door.state, NetDoor.State.CLOSED)
	Net.door.close_for_good()
	equal("kapı kapandı", router.open, {})
	Net.join("127.0.0.1:%d" % port, "Ada")
	equal("konukta kapalı kalır", Net.door.state, NetDoor.State.CLOSED)
	Net.leave()
