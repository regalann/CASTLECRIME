extends TestCase
## Host'taki boy defteri: kurallar, sınırlar, ayrılan oyuncu.

const Player := preload("res://player/player.tscn")
const Stop := EventBus.HeightStop

var host: HeightTransfer
var a: PlayerBody
var b: PlayerBody
var c: PlayerBody
var stops: Array[EventBus.HeightStop] = []
var changes := 0

func before_each() -> void:
	EventBus.height_flow_stopped.connect(_on_stop)
	EventBus.height_changed.connect(_on_change)
	host = HeightTransfer.new()
	add_child(host)
	wall(Vector3(40, 1, 40), Vector3(0, -0.5, 0))
	a = spawn(1, Vector3.ZERO)
	b = spawn(2, Vector3(1.5, 0, 0))
	c = spawn(3, Vector3(0.75, 0, 1.3))
	await frames(3)

func _on_stop(_giver: int, _receiver: int, why: EventBus.HeightStop) -> void:
	stops.append(why)

func _on_change(_id: int, _height: float) -> void:
	changes += 1

func spawn(id: int, at: Vector3) -> PlayerBody:
	var body: PlayerBody = Player.instantiate()
	body.peer_id = id
	body.position = at
	add_child(body)
	return body

func wall(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child(body)
	return body

func give(from: int, to: int) -> void:
	EventBus.height_give_requested.emit(from, to)

func test_rate_and_release() -> void:
	changes = 0
	give(1, 2)
	await frames(60)
	give(1, 0)
	near("saniyede 25 cm geçer", host.height_of(2), Tuning.HEIGHT_BASE + 0.25, 0.01)
	near("toplam korunur", host.total_height(), Tuning.HEIGHT_BASE * 3)
	equal("bırakınca durur", stops, [Stop.RELEASED] as Array[EventBus.HeightStop])
	check("boylar saniyede en çok 20 kez bildirilir (%d)" % changes, changes >= 20 and changes <= 44)
	near("gövde yeni boyu aldı", b.height, host.height_of(2))
	var before := host.height_of(2)
	await frames(20)
	equal("bıraktıktan sonra değişmez", host.height_of(2), before)

## Herkes cüceye, biri deve dönüşebilir.
func test_four_dwarfs_make_a_giant() -> void:
	spawn(4, Vector3(1.5, 0, -1.5))
	spawn(5, Vector3(3.0, 0, 0))
	await frames(3)
	for giver: int in [1, 3, 4, 5]:
		give(giver, 2)
	await frames(400)
	near("dört arkadaşın bütün boyu bir kişide", host.height_of(2), Tuning.HEIGHT_MAX)
	equal("bütün verenlere bildirilir", stops, [Stop.GIVER_AT_MIN, Stop.GIVER_AT_MIN, Stop.GIVER_AT_MIN, Stop.GIVER_AT_MIN] as Array[EventBus.HeightStop])
	near("toplam korunur", host.total_height(), Tuning.HEIGHT_BASE * 5)
	near("veren cüce kaldı", host.height_of(1), Tuning.HEIGHT_MIN)
	give(2, 1)
	await frames(60)
	give(2, 0)
	check("dev, cüceye boyunu hızla geri verir (%.2f m)" % (host.height_of(1) - Tuning.HEIGHT_MIN), host.height_of(1) > Tuning.HEIGHT_MIN + 0.8)
	near("toplam yine korunur", host.total_height(), Tuning.HEIGHT_BASE * 5)

func _until_stopped(count: int) -> void:
	for i in 1200:
		if stops.size() >= count:
			return
		await frames(1)

## Dev ile cüce arasına giren raf aktarımı kesmez, duvar keser.
func test_giant_and_dwarf_around_a_shelf() -> void:
	give(1, 2)
	give(3, 2)
	await _until_stopped(2)
	stops.clear()
	wall(Vector3(0.1, 0.1, 6.0), Vector3(0.75, (Tuning.HEIGHT_MIN + host.height_of(2)) * 0.35, 0.0))
	await frames(2)
	give(2, 1)
	await frames(10)
	equal("raf kesmez", stops, [] as Array[EventBus.HeightStop])
	wall(Vector3(0.1, 8.0, 6.0), Vector3(0.75, 4.0, 0.0))
	await frames(3)
	equal("duvar keser", stops, [Stop.OUT_OF_RANGE] as Array[EventBus.HeightStop])

## Sersemleyen veremez ama arkadaşı ona verebilir.
func test_stunned_cannot_give() -> void:
	give(1, 2)
	await frames(5)
	EventBus.player_stunned.emit(1, 3, 1.0)
	equal("sersemleyince kesilir", stops, [Stop.UNAVAILABLE] as Array[EventBus.HeightStop])
	give(1, 2)
	equal("sersemken başlamaz", stops, [Stop.UNAVAILABLE, Stop.UNAVAILABLE] as Array[EventBus.HeightStop])
	stops.clear()
	give(3, 1)
	await frames(5)
	check("sersem arkadaşa verilir", stops.is_empty() and host.height_of(1) > host.height_of(3))

func test_mutual_giving_refused() -> void:
	give(1, 2)
	give(2, 1)
	equal("karşılıklı verme reddedilir", stops, [Stop.UNAVAILABLE] as Array[EventBus.HeightStop])

func test_distance() -> void:
	give(2, 1)
	await frames(5)
	b.position.x = 2.4
	await frames(5)
	check("küçük uzaklaşma koparmaz", stops.is_empty())
	b.position.x = 4.0
	await frames(3)
	equal("uzaklaşınca kopar", stops, [Stop.OUT_OF_RANGE] as Array[EventBus.HeightStop])
	stops.clear()
	give(2, 1)
	equal("uzaktan başlamaz", stops, [Stop.OUT_OF_RANGE] as Array[EventBus.HeightStop])

func test_wall_blocks() -> void:
	wall(Vector3(0.1, 6, 4), Vector3(0.75, 0, 0))
	await frames(3)
	give(2, 1)
	equal("duvarın arkasından verilmez", stops, [Stop.OUT_OF_RANGE] as Array[EventBus.HeightStop])

func test_hidden_player() -> void:
	EventBus.hide_entered.emit(1, 1)
	give(2, 1)
	equal("saklanana verilmez", stops, [Stop.UNAVAILABLE] as Array[EventBus.HeightStop])
	EventBus.hide_exited.emit(1, 1)
	give(2, 1)
	await frames(3)
	check("çıkınca verilir", host.height_of(1) > Tuning.HEIGHT_BASE)

func test_nobody_changes_height_alone() -> void:
	give(1, 1)
	equal("kendine verilemez", host.height_of(1), Tuning.HEIGHT_BASE)
	for body: PlayerBody in [a, b, c]:
		body.wants_crouch = true
	await frames(30)
	for id: int in [1, 2, 3]:
		equal("kimse vermeden boy değişmez", host.height_of(id), Tuning.HEIGHT_BASE)

func test_leaver_returns_what_was_given() -> void:
	give(1, 2)
	await frames(60)
	give(3, 2)
	await frames(60)
	b.free()
	await frames(5)
	equal("iki aktarım da biter", stops, [Stop.UNAVAILABLE, Stop.UNAVAILABLE] as Array[EventBus.HeightStop])
	near("veren normal boyuna döner", host.height_of(1), Tuning.HEIGHT_BASE)
	near("az veren de normal boyunda kalır", host.height_of(3), Tuning.HEIGHT_BASE)
	near("gövdeye de bildirilir", a.height, Tuning.HEIGHT_BASE)
	host._on_player_rejoined(2, 7)
	b = spawn(7, Vector3(1.5, 0, 0))
	await frames(3)
	near("dönen, bıraktığı boyu geri alamaz", b.height, Tuning.HEIGHT_BASE)
	near("toplam korunur", host.total_height(), Tuning.HEIGHT_BASE * 3)

func test_leaving_giver_stays_short() -> void:
	give(1, 2)
	await frames(60)
	var giver := host.height_of(1)
	var receiver := host.height_of(2)
	a.free()
	await frames(5)
	near("alan, aldığı boyla kalır", host.height_of(2), receiver, 0.01)
	equal("vermeyenin boyu değişmez", host.height_of(3), Tuning.HEIGHT_BASE)
	host._on_player_rejoined(1, 7)
	a = spawn(7, Vector3.ZERO)
	await frames(3)
	near("dönen kaldığı boydan sürer", a.height, giver, 0.01)
	near("toplam korunur", host.total_height(), Tuning.HEIGHT_BASE * 3)

## Soygundan üsse dönünce de üste denenen boylarla yola çıkınca da herkes 1,85 m olur.
func test_new_day_and_the_road_reset() -> void:
	for phase: EventBus.Phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:
		give(1, 2)
		await frames(30)
		check("boy geçti", b.height > Tuning.HEIGHT_BASE)
		EventBus.phase_changed.emit(phase, 2)
		await frames(5)
		for body: PlayerBody in [a, b, c]:
			equal("%s: boy başa döner" % EventBus.Phase.find_key(phase), body.height, Tuning.HEIGHT_BASE)
