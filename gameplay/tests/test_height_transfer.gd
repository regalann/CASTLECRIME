extends TestCase
## Host'taki boy defteri: kurallar, sınırlar, ayrılan oyuncu.

const FakeBody := preload("res://gameplay/demo/fake_body.gd")
const Stop := EventBus.HeightStop

var host: HeightTransfer
var a: CharacterBody3D
var b: CharacterBody3D
var c: CharacterBody3D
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

func spawn(id: int, at: Vector3) -> CharacterBody3D:
	var body := FakeBody.new()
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

func test_two_givers_stop_at_limit() -> void:
	give(1, 2)
	give(3, 2)
	await frames(200)
	near("alan üst sınırda durur", host.height_of(2), Tuning.HEIGHT_MAX)
	equal("iki verene de bildirilir", stops, [Stop.RECEIVER_AT_MAX, Stop.RECEIVER_AT_MAX] as Array[EventBus.HeightStop])
	near("toplam korunur", host.total_height(), Tuning.HEIGHT_BASE * 3)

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
	for body: CharacterBody3D in [a, b, c]:
		body.wants_crouch = true
	await frames(30)
	for id: int in [1, 2, 3]:
		equal("kimse vermeden boy değişmez", host.height_of(id), Tuning.HEIGHT_BASE)

func test_leaving_does_not_change_others() -> void:
	give(1, 2)
	await frames(60)
	var giver := host.height_of(1)
	var receiver := host.height_of(2)
	b.free()
	await frames(5)
	equal("aktarım biter", stops, [Stop.UNAVAILABLE] as Array[EventBus.HeightStop])
	near("ayrılanın boyu dağıtılmaz", host.height_of(1), giver, 0.01)
	equal("diğeri de değişmez", host.height_of(3), Tuning.HEIGHT_BASE)
	host._on_player_rejoined(2, 7)
	b = spawn(7, Vector3(1.5, 0, 0))
	await frames(3)
	near("toplam korunur", host.total_height(), Tuning.HEIGHT_BASE * 3)
	near("dönen kaldığı boydan sürer", b.height, receiver, 0.01)

func test_new_day_resets() -> void:
	give(1, 2)
	await frames(30)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	await frames(5)
	for body: CharacterBody3D in [a, b, c]:
		equal("yeni günde boy başa döner", body.height, Tuning.HEIGHT_BASE)
