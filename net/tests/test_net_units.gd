extends TestCase
## Ağ açmadan denenebilen parçalar.

func test_move_state_packet() -> void:
	var s := MoveState.new()
	s.peer_id = 2147483647
	s.stamp = 123456
	s.epoch = 255
	s.gait = 2
	s.position = Vector3(1.5, -2.25, 300.0)
	s.yaw = -3.0
	s.pitch = 0.7
	var data := MoveState.encode([s, s])
	equal("boyut", data.size(), MoveState.SIZE * 2)
	var back := MoveState.decode(data)[1]
	equal("alanlar", [back.peer_id, back.stamp, back.epoch, back.gait, back.position], [s.peer_id, s.stamp, 255, 2, s.position])
	near("dönüş", back.yaw, -3.0, 0.001)
	near("bakış", back.pitch, 0.7, 0.001)
	check("yarım paket atılır", MoveState.decode(data.slice(0, 30)).is_empty())
	s.position.x = NAN
	check("sayı olmayan konum atılır", MoveState.decode(MoveState.encode([s])).is_empty())

func test_move_guard() -> void:
	var limit := MovementSync.speed_limit(Tuning.HEIGHT_BASE)
	var guard := MoveGuard.new()
	var x := 0.0
	var ok := guard.accept(Vector3.ZERO, 0.0, limit)
	for i in 300:
		x += Tuning.SPEED_RUN / 30.0
		ok = ok and guard.accept(Vector3(x, 0, 0), (i + 1) / 30.0, limit)
	check("10 sn koşan takılmaz", ok)
	x += Tuning.SPEED_RUN * 0.8
	check("0,8 sn takılıp birden gelen kabul edilir", guard.accept(Vector3(x, 0, 0), 10.8, limit))
	check("ışınlanan yakalanır", not guard.accept(Vector3(x + 20.0, 0, 0), 10.9, limit))
	guard.restart(Vector3.ZERO, 20.0)
	x = 0.0
	var caught := false
	for i in 60:
		x += Tuning.SPEED_RUN * 2.0 / 30.0
		caught = caught or not guard.accept(Vector3(x, 0, 0), 20.0 + (i + 1) / 30.0, limit)
	check("iki kat hızlı koşan yakalanır", caught)
	guard.restart(Vector3.ZERO, 30.0)
	check("düşmek serbest", guard.accept(Vector3(0, -30, 0), 30.5, limit))
	check("uçmak yasak", not guard.accept(Vector3(0, -10, 0), 30.6, limit))
	check("uzun olanın sınırı düşük", MovementSync.speed_limit(2.5) < limit)

func test_names() -> void:
	var unique_name: Callable = Net.unique_name
	equal("boş ad", unique_name.call("  ", [], 2), "P3")
	equal("aynı ad", unique_name.call("Ada", ["Ada", "Ada 2"], 1), "Ada 3")
	equal("satır sonu atılır", unique_name.call("A\nda", [], 1), "Ada")
	var long: String = unique_name.call("x".repeat(40), ["x".repeat(16)], 1)
	check("uzun ad kısalır", long.length() == NetConfig.MAX_NAME_LENGTH and long.ends_with(" 2"))

## Numaraları aynı olan iki arkadaştan sonra gelen, öncekini odadan çıkarır.
func test_games_opened_at_the_same_moment_differ() -> void:
	var numbers: Array[int] = []
	for i in 2:
		seed(7)
		var game: Node = Net.get_script().new()
		numbers.append(game._window)
		game.free()
	check("aynı anda açılan iki oyunun numarası ayrı", numbers[0] != numbers[1])

func test_addresses() -> void:
	for bad: String in ["", "  ", "127.0.0.1:abc", "127.0.0.1:99999", ":24565"]:
		check("geçersiz adres: '%s'" % bad, EnetTransport.new().create_client(bad) == null)

func test_address_to_read_out() -> void:
	var pc: Array[String] = ["192.168.56.1", "172.22.208.1", "26.1.2.3", "10.5.0.2", "192.168.1.20"]
	equal("evdekilere modemin verdiği okunur, sanal makinelerinki değil", NetAddress.home(pc), "192.168.1.20")
	equal("uzaktakilere Radmin VPN'inki", NetAddress.away(pc), "26.1.2.3")
	var wsl: Array[String] = ["172.22.208.1", "10.0.0.7"]
	equal("ev ağı 10. ile başlıyorsa", NetAddress.home(wsl), "10.0.0.7")
	equal("sanal ağ yoksa boş", NetAddress.away(wsl), "")
	var hotspot: Array[String] = ["192.168.137.1"]
	equal("başka adres yoksa sonu .1 olan da okunur", NetAddress.home(hotspot), "192.168.137.1")
	var none: Array[String] = []
	equal("ağ yoksa boş", NetAddress.home(none) + NetAddress.away(none), "")
	var real := NetAddress.all()
	check("kendi listesi: %s" % [real], real.all(func(a: String) -> bool: return a.is_valid_ip_address() and a != "127.0.0.1"))

func test_epoch_wraps() -> void:
	check("sonraki yeni", MovementSync._is_newer_epoch(1, 0) and MovementSync._is_newer_epoch(0, 255))
	check("önceki eski", not MovementSync._is_newer_epoch(0, 1) and not MovementSync._is_newer_epoch(255, 0))
