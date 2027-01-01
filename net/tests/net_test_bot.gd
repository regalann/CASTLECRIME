class_name NetTestBot
extends Node
## Ayrı süreçte çalışan istemci. test_net_session.gd açar; adres verilmezse hiçbir şey yapmaz.
##   godot --headless --path . res://net/tests/net_test_bot.tscn -- --address=127.0.0.1:24565 --name=Ada

## Süreç, oturumun bitiş nedenini çıkış koduyla bildirir: 10 + buradaki sıra.
const REASONS: Array[StringName] = [&"net_left", &"net_full", &"net_version_mismatch",
		&"net_connect_failed", &"net_host_lost", &"net_kicked"]

var spawner: NetPlayerSpawner
var events: Array = []

static func exit_code(reason: StringName) -> int:
	return 10 + REASONS.find(reason)

static func reason_of(code: int) -> String:
	return REASONS[code - 10] if code - 10 in range(REASONS.size()) else "çıkış kodu %d" % code

## Zemin, boy defteri, doğma noktaları ve yüksekte duran bir eşya; test ve bot aynı bölümü kurar.
static func make_spawner() -> NetPlayerSpawner:
	var s := NetPlayerSpawner.new()
	s.player_scene = preload("res://player/player.tscn")
	for i in Tuning.MAX_PLAYERS:
		var point := Marker3D.new()
		point.position = Vector3(i * 10.0, 0.0, 0.0)
		point.rotation.y = PI
		s.add_child(point)
	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.5
	floor_body.add_child(_box(Vector3(1000, 1, 1000)))
	s.add_child(floor_body)
	var transfer := HeightTransfer.new()
	transfer.name = "HeightTransfer"
	s.add_child(transfer)
	var item := LootBody.new()
	item.mass = 3.0
	item.name = "Item"
	item.position = Vector3(0, 0.25, -20)
	item.add_child(_box(Vector3.ONE * 0.5))
	var net_item := NetItemBody.new()
	net_item.item_id = 4
	item.add_child(net_item)
	s.add_child(item)
	return s

## Günün şatosu yerine, doğma noktaları z = -30'da duran bir sahte şato kurar.
static func build_castle(s: NetPlayerSpawner, day: int) -> void:
	for i in 2:
		var marker := LevelMarker.new()
		marker.kind = LevelMarker.Kind.PLAYER_SPAWN
		marker.id = i
		marker.position = Vector3(i * 4.0, 0.0, -30.0)
		marker.add_to_group(LevelMarker.GROUPS[marker.kind])
		s.add_child(marker)
	s.use_castle(day)

## +Z yönüne esen rüzgâr.
static func set_wind(s: NetPlayerSpawner, on: bool) -> void:
	var zone := s.get_node_or_null("Wind") as WindZone
	if zone == null:
		zone = WindZone.new()
		zone.name = "Wind"
		zone.size = Vector3(200, 4, 200)
		zone.rotation.y = PI
		s.add_child(zone)
	zone.active = on

static func _box(size: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	return shape

func _ready() -> void:
	var options := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if not options.has("--address"):
		return
	if not options.has("--no-body"):
		spawner = make_spawner()
		add_child(spawner)
	NetTestLink.open(get_tree(), self)
	EventBus.session_ended.connect(func(reason: StringName) -> void: get_tree().quit(exit_code(reason)))
	for signal_name: StringName in EventRelay.RELAYED:
		if EventBus.has_signal(signal_name):
			EventBus.connect(signal_name, _record.bind(signal_name))
	EventBus.noise_made.connect(_record.bind(&"noise_made"))
	if options.has("--version"):
		ProjectSettings.set_setting("application/config/version", options["--version"])
	Net.identity = options.get("--token", options.get("--name", ""))
	if options.has("--waited"):
		# Host kapıyı açtığında bu kadar saniyedir bekliyormuş gibi.
		(multiplayer as SceneMultiplayer).peer_authenticating.connect(func(_id: int) -> void:
			Net._waited = options["--waited"].to_float())
	var error: Error
	if "--steam" in OS.get_cmdline_user_args():
		Net.steam.start(FakeSteam.new(options.get("--name", "")), FakeSteamPeer.new)
		error = Net.steam.join(options["--address"].get_slice(":", 1).to_int())
	else:
		Net.transport = EnetTransport.new()
		error = Net.join(options["--address"], options.get("--name", ""))
	if options.has("--knocking"):
		# Bu kadar saniyedir kapıda ve host başta bir kez cevap vermiş gibi.
		Net._waited = options["--knocking"].to_float()
		Net._answered = true
	if error != OK:
		get_tree().quit(1)

func _record(...args: Array) -> void:
	events.append([args.pop_back(), args])

# --- Testin istedikleri ---

func report() -> Dictionary:
	var result := {"names": {}, "ready": {}, "hats": {}, "heights": {}, "positions": {}, "events": events.duplicate(),
			"item": spawner.get_node("Item").global_position}
	for id: int in Net.players:
		result.names[id] = Net.players[id].name
		result.ready[id] = Net.players[id].ready
		result.hats[id] = Net.players[id].hat
		result.heights[id] = Net.height_of(id)
		result.positions[id] = spawner.bodies[id].global_position
	return result

## Çoktan bu şatodaymışız gibi: host'a donabilir diye tanıdığımız süre bitmiştir.
func settle() -> bool:
	NetTestLink.settle(Net.HOST_ID)
	return true

## Host'un ilk haberi, bizi duymasından biraz sonra varabilir; en çok 5 sn beklenir.
func host_silence() -> float:
	var deadline := Time.get_ticks_msec() + 5000
	while not Net.movement.has_heard(Net.HOST_ID) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return Net.movement.silent_for(Net.HOST_ID)

func run(input: Vector2, seconds: float) -> void:
	var body := spawner.local_body()
	body.wants_run = true
	body.move_input = input
	await get_tree().create_timer(seconds).timeout
	body.move_input = Vector2.ZERO

## Bir oyuncuyu en az bu kadar izler: en büyük sıçrama (m, verilen hızda beklenenin üstünde), yol ve geçen süre (sn).
func watch(peer_id: int, speed: float, seconds: float) -> Dictionary:
	var body := spawner.bodies[peer_id]
	var began := await _steady_frame()
	var start := body.global_position
	var time := began
	var last := start
	var worst := 0.0
	while time - began < seconds * 1e6:
		var now := await _steady_frame()
		worst = maxf(worst, last.distance_to(body.global_position) - speed * (now - time) / 1e6)
		last = body.global_position
		time = now
	return {"worst": worst, "distance": start.distance_to(last), "seconds": (time - began) / 1e6}

## Bir kare ilerler, saatini (µs) döndürür. Bu süreç bir an işlemci bulamazsa biriken paketler gövdelere birkaç kare
## sonra yansır, arkadaşlar o ana dek yerinde duruyor görünür. Bu yüzden uzun süren kareden sonra 0,1 sn beklenir.
func _steady_frame() -> int:
	var now := Time.get_ticks_usec()
	var steady_at := now
	while true:
		var before := now
		await get_tree().process_frame
		now = Time.get_ticks_usec()
		if now - before > 150000:
			steady_at = now + 100000
		if now >= steady_at:
			break
	return now

func wind(on: bool) -> void:
	set_wind(spawner, on)

func steam_lobby() -> int:
	return Net.steam._lobby

## Şato yükler gibi donar.
func freeze(ms: int) -> void:
	OS.delay_msec(ms)

## Bir oyuncunun bu sürede ulaşan hareket paketlerinin sayısı.
func count_moves(peer_id: int, seconds: float) -> int:
	var stamps := {}
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().physics_frame
		for s: MoveState in Net.movement._buffers.get(peer_id, []):
			stamps[s.stamp] = true
	return stamps.size()

func set_fps(fps: int) -> void:
	Engine.max_fps = fps

## Hız hilesi: her fizik adımında bu kadar atlar.
func dash(step: float, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().physics_frame
		spawner.local_body().global_position.x += step

func jump_to(position: Vector3) -> void:
	spawner.local_body().global_position = position

func give(target: int) -> void:
	EventBus.height_give_requested.emit(Net.my_id(), target)

func push_item() -> void:
	for i in 10:
		Net.items.push(spawner.get_node("Item"), Vector3(0, 0, 100), Vector3.ZERO)
		await get_tree().create_timer(0.05).timeout

func use_castle(day: int) -> void:
	build_castle(spawner, day)

func hum(on: bool) -> void:
	EventBus.emit_signal(&"humming_changed", Net.my_id(), on)

## Oyuncunun kendisi (0) ya da başkası adına ister.
func emote(emotes: Array, as_peer := 0) -> void:
	for wanted: StringName in emotes:
		EventBus.emote_requested.emit(as_peer if as_peer else Net.my_id(), wanted)

func set_item_synced(on: bool) -> void:
	spawner.get_node("Item").find_children("*", "NetItemBody", true, false)[0].synced = on

## Oyundaki gibi: bırakılan eşya elin hizasına konur, sonraki yeri host'tan gelir.
func drop_item(at: Vector3) -> void:
	set_item_synced(true)
	spawner.get_node("Item").global_position = at

func set_ready(ready: bool) -> void:
	Net.set_ready(ready)

func leave() -> void:
	Net.leave.call_deferred()

## leave'den farkı: gelen paketin içinde, beklemeden çıkar.
func leave_now() -> void:
	Net.leave()

func crash() -> void:
	OS.kill(OS.get_process_id())
