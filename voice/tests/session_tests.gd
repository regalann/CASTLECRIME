extends Node3D
## Gerçek oda, ayrı süreçler: bu sahne host olur, kendini iki istemci olarak yeniden açar.
## Ada düz ağdan, Bora kötü ağdan (80-110 ms gecikme, %5 kayıp) bağlanır. Mikrofon yerine feed() kullanılır.
##   godot --headless --path . res://voice/tests/session_tests.tscn

const RATE := 48000
const TALK_HZ := 160.0
const SECONDS := 1.6
const NORMAL_FRAME_MS := 1000.0 / 60.0
const NEAR_LIMIT := 170.0   # ms; çoğunlukla 70-110
const TRIES := 3

var failed := 0
var count := 0
var clients: Array[Dictionary] = []
var noises: Array[Dictionary] = []
var spawner: NetPlayerSpawner
var chat: VoiceChat
var _worst_frame := 0.0   # ms; son sorulduğundan beri en uzun kare
var _last_frame := 0
var _speaker: VoiceSpeaker
var _camera: Camera3D
var _capture: AudioEffectCapture   # yalnızca kayıt sürerken dolu
var _samples: PackedFloat32Array
var _levels: PackedFloat32Array   # 10 ms'lik dilimlerin şiddeti
var _arrived := 0.0        # ilk paketin geldiği an
var _arrived_at := 0       # o ana kadar çalınmış ses (örnek)
var _first_sound := 0      # sesin başladığı yer (örnek)
var _answers: Dictionary[int, Variant] = {}
var _next := 0

func check(text: String, ok: bool, detail: Variant = "") -> void:
	count += 1
	if not ok:
		failed += 1
		printerr("HATA: ", text, "  ", detail)

func _ready() -> void:
	Engine.max_fps = 60
	chat = VoiceChat.new()
	chat.name = "Voice"
	chat.mic_enabled = false
	add_child(chat)
	chat.sender = VoiceSender.new(RATE)
	spawner = NetTestBot.make_spawner()
	spawner.name = "Players"
	spawner.voice = chat
	add_child(spawner)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--join="):
			_run_client(arg.get_slice("=", 1), arg.get_slice("=", 2))
			return
	await _run_host()
	Net.leave()
	await get_tree().create_timer(0.5).timeout
	for client in clients:
		if OS.is_process_running(client.pid):
			OS.kill(client.pid)
		_check_output(client.stderr.get_as_text())
	print("%d kontrol, %d hata" % [count, failed])
	get_tree().quit(1 if failed else 0)

## İstemcilerin hataları burada denetlenir. Kötü ağda motorun kendi uyarısı beklenir: giriş onayı
## kaybolursa, tekrarı gelene kadar ulaşan hareket paketleri "SYS_COMMAND_AUTH" yazılıp atılır.
func _check_output(text: String) -> void:
	for line in text.split("\n"):
		if "ERROR:" in line and not "SYS_COMMAND_AUTH" in line:
			check("istemcide hata yok", false, line)

func _run_client(address: String, player_name: String) -> void:
	Net.identity = player_name
	EventBus.session_ended.connect(func(_reason: StringName) -> void: get_tree().quit())
	Net.transport = EnetTransport.new()
	if Net.join(address, player_name) != OK:
		get_tree().quit(1)

func _run_host() -> void:
	var port := NetTestLink.free_port()
	var bad_port := NetTestLink.free_port()
	Net.transport = EnetTransport.new(port)
	var network := BadNetwork.new()
	add_child(network)
	check("kötü ağ açılır", network.start(bad_port, port) == OK)
	check("oda açılır", Net.host("Host") == OK)
	EventBus.noise_made.connect(func(position: Vector3, loudness: float, kind: int, peer_id: int) -> void:
		if kind == EventBus.NoiseKind.VOICE:
			noises.append({"position": position, "loudness": loudness, "peer": peer_id}))
	var ada := await _join(port, "Ada")
	var bora := await _join(bad_port, "Bora")
	check("iki istemci girdi", ada != 0 and bora != 0)
	if ada == 0 or bora == 0:
		return
	_place(1, Vector3.ZERO)
	_place(ada, Vector3(1.5, 0, 0))
	_place(bora, Vector3(4.5, 0, 0))
	await get_tree().create_timer(0.5).timeout

	noises.clear()
	var far := await _conversation(ada, bora)
	_check_heard("normal boy, kötü ağ", far, Tuning.HEIGHT_BASE)
	check("host gürültüyü konuşanın yerinden yayar", not noises.is_empty() and noises.all(func(n: Dictionary) -> bool:
		return n.peer == ada and n.position.distance_to(Vector3(1.5, 0, 0)) < 0.5), noises)
	var loudest := 0.0
	for n in noises:
		loudest = maxf(loudest, n.loudness)
	check("gürültü şiddeti", absf(loudest / Tuning.VOICE_NORMAL - 1.0) < 0.15, loudest)
	# Ekransız sürücü sesi 93 ms'lik parçalarla çalar; söz iki parçanın arasına düşerse geç duyulur. Gerçek sürücünün
	# parçası 10-15 ms'dir. Sesli sohbetin kendi gecikmesi ise her seferinde aynıdır.
	var near := {}
	for i in TRIES:
		near = await _conversation(ada, 1)
		if near.delay - near.stall < NEAR_LIMIT:
			break
	_check_heard("normal boy, düz ağ", near, Tuning.HEIGHT_BASE)
	print("ağızdan kulağa düz ağ %.0f ms, kötü ağ %.0f ms (takılma payı %.0f ve %.0f ms); kötü ağda kesinti %%%.0f, kayıp %d blok" % [
			near.delay, far.delay, near.stall, far.stall, far.gaps * 100.0, far.lost])
	# Makine yüklüyken kareler uzar ve ses o kadar bekler; bu, sesli sohbetin gecikmesi sayılmaz.
	check("düz ağda gecikme %.0f ms altında" % NEAR_LIMIT, near.delay - near.stall < NEAR_LIMIT, near)
	check("kötü ağda gecikme 450 ms altında", far.delay - far.stall < 450.0, far)

	# Ada boyunun bir kısmını host'a verir: Ada'nın sesi incelir, host'unki kalınlaşır.
	await _ask(ada, &"give", [1])
	await get_tree().create_timer(2.0).timeout
	await _ask(ada, &"give", [0])
	await get_tree().create_timer(0.4).timeout
	check("boy geçti", Net.height_of(ada) < Tuning.HEIGHT_BASE - 0.35, Net.height_of(ada))
	_check_heard("boyunu veren incelir", await _conversation(ada, bora), Net.height_of(ada))
	_check_heard("boyu alan kalınlaşır", await _conversation(1, bora), Net.height_of(1))

	_place(bora, Vector3(60, 0, 0))
	await get_tree().create_timer(0.5).timeout
	var silent := await _conversation(ada, bora)
	check("uzaktaki duymaz", silent.hz == 0.0, silent)

func _check_heard(what: String, heard: Dictionary, height: float) -> void:
	var want := TALK_HZ * HeightRules.voice_pitch(height)
	check(what + ": perde", absf(heard.hz / want - 1.0) < 0.06, [heard, want])
	# Takılan süreç o sırada sesi de kaçırır; o kadarı kesinti sayılmaz.
	check(what + ": kesinti az", heard.gaps - heard.stall / (SECONDS * 1000.0) < 0.12, heard)

## `from` konuşur, `to` dinler. Süreçler aynı bilgisayarda olduğu için saatleri ortaktır.
func _conversation(from: int, to: int) -> Dictionary:
	var parties: Array[int] = [1]
	for peer_id: int in [from, to]:
		if not parties.has(peer_id):
			parties.append(peer_id)
	# Konuşma, dinleyen cevap verince başlar: kötü ağda istek kaybolursa sesin değil isteğin gecikmesi ölçülürdü.
	await _call(to, &"listen", [from])
	for peer_id in parties:
		await _call(peer_id, &"stall", [])   # sayacı sıfırla
	var began: float = await _call(from, &"talk", [SECONDS])
	var result: Dictionary = await _call(to, &"heard", [])
	result.delay = (result.arrived - began + result.queued) * 1000.0
	result.stall = 0.0
	for peer_id in parties:
		result.stall += maxf(await _call(peer_id, &"stall", []) - 2.0 * NORMAL_FRAME_MS, 0.0)
	return result

func _call(peer_id: int, method: StringName, args: Array) -> Variant:
	return await callv(method, args) if peer_id == 1 else await _ask(peer_id, method, args)

func _join(port: int, player_name: String) -> int:
	var before := Net.players.size()
	clients.append(OS.execute_with_pipe(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), scene_file_path, "--",
			"--join=127.0.0.1:%d=%s" % [port, player_name]], false))
	var end := Time.get_ticks_msec() + 15000
	while Net.players.size() == before and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return Net.players.keys().back() if Net.players.size() > before else 0

func _place(peer_id: int, where: Vector3) -> void:
	Net.movement.teleport(peer_id, where)

# --- Her süreçte çalışan işler ---

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last_frame:
		_worst_frame = maxf(_worst_frame, (now - _last_frame) / 1000.0)
	_last_frame = now
	if _capture:
		_record()

## Son sorulduğundan beri en uzun kare (ms). Yüklü makinede süreç takılırsa ses de o kadar bekler.
func stall() -> float:
	var worst := _worst_frame
	_worst_frame = 0.0
	return worst

func give(target: int) -> void:
	EventBus.height_give_requested.emit(Net.my_id(), target)

## Mikrofon gibi gerçek zamanlı konuşur; başladığı anı döndürür.
func talk(seconds: float) -> float:
	var began := Time.get_unix_time_from_system()
	var gain := db_to_linear(VoiceRules.DB_NORMAL) / 0.8416
	var total := int(seconds * RATE)
	var sent := 0
	while sent < total + RATE / 2:   # sonunda yarım saniye sessizlik
		await get_tree().process_frame
		var due := int((Time.get_unix_time_from_system() - began) * RATE)
		var frames := PackedVector2Array()
		for i in range(sent, due):
			var t := TALK_HZ * TAU * i / RATE
			var s := gain * (sin(t) + 0.6 * sin(2.0 * t + 0.4) + 0.25 * sin(3.0 * t + 1.0)) if i < total else 0.0
			frames.append(Vector2(s, s))
		chat.feed(frames)
		sent = due
	return began

## Bu süreçte `from`'un sesini kaydetmeye başlar; kayıt heard() sorulana kadar sürer.
func listen(from: int) -> void:
	_camera = Camera3D.new()
	_camera.position.y = 1.7
	spawner.local_body().add_child(_camera)
	_camera.make_current()
	_samples.clear()
	_levels.clear()
	_arrived = 0.0
	_first_sound = 0
	_speaker = chat.get_speaker(from)
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(_speaker._bus), _capture)

func _record() -> void:
	var window := _window()
	for f in _capture.get_buffer(_capture.get_frames_available()):
		_samples.append(f.x + f.y)
	if _arrived == 0.0 and _speaker.talking:
		_arrived = Time.get_unix_time_from_system()
		_arrived_at = _samples.size()
	while _samples.size() >= (_levels.size() + 1) * window:
		var sum := 0.0
		for i in range(_levels.size() * window, (_levels.size() + 1) * window):
			sum += _samples[i] * _samples[i]
		_levels.append(sqrt(sum / window))
		if _first_sound == 0 and _levels[-1] > 0.002:
			_first_sound = (_levels.size() - 1) * window

func _window() -> int:
	return int(AudioServer.get_mix_rate() / 100.0)

## Kaydı bitirir: perde, kesinti oranı, ilk paketin geldiği an ve sözün ondan kaç saniye sonra çaldığı.
## Ses sürücüsünün sıradaki parçaya başlamasını beklemek (ekransız sürücüde 0-100 ms) sayılmaz.
func heard() -> Dictionary:
	var bus := AudioServer.get_bus_index(_speaker._bus)
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	_capture = null
	_camera.queue_free()
	var hz := _pitch(_samples, _levels, _window(), AudioServer.get_mix_rate())
	_last_frame = 0   # perde hesabı kareyi 200 ms uzatır; bu, takılma sayılmaz
	return {"hz": hz, "gaps": _gaps(_levels), "arrived": _arrived,
			"queued": (_first_sound - _arrived_at) / AudioServer.get_mix_rate(),
			"lost": _speaker.lost_blocks, "dropped": _speaker.dropped_blocks}

## Konuşma sırasında sesin kesildiği 10 ms'lik dilimlerin oranı.
func _gaps(levels: PackedFloat32Array) -> float:
	var loud: Array = range(levels.size()).filter(func(i: int) -> bool: return levels[i] > 0.002)
	if loud.is_empty():
		return 1.0
	# Başı ve sonu yumuşak açılıp kapanır.
	var from: int = loud[0] + 10
	var to: int = mini(loud[-1], loud[0] + int(SECONDS * 100.0)) - 10
	var sorted := levels.slice(from, to)
	sorted.sort()
	var quiet := 0
	for i in range(from, to):
		if levels[i] < sorted[sorted.size() / 2] * 0.1:
			quiet += 1
	return float(quiet) / maxi(to - from, 1)

## Sesli dilimlerdeki sıfır geçişi yerine öz-ilinti: harmonikli seste de temel perdeyi bulur.
func _pitch(x: PackedFloat32Array, levels: PackedFloat32Array, window: int, rate: float) -> float:
	var found: Array[float] = []
	for w in range(8, levels.size() - 8, 9):
		if levels.slice(w - 4, w + 5).duplicate().size() < 9 or Array(levels.slice(w - 4, w + 5)).min() < 0.002:
			continue
		var best := 0
		var top := 0.0
		var scores := {}
		for lag in range(int(rate / 400.0), int(rate / 80.0)):
			var dot := 0.0
			var energy := 1e-9
			for k in range(w * window, w * window + int(rate * 0.025), 2):
				dot += x[k] * x[k - lag]
				energy += x[k - lag] * x[k - lag]
			scores[lag] = dot / sqrt(energy)
			top = maxf(top, scores[lag])
		for lag: int in scores:
			if scores[lag] > top * 0.93:
				best = lag
				while scores.get(best + 1, -INF) > scores[best]:
					best += 1
				break
		found.append(rate / best)
	found.sort()
	return found[found.size() / 2] if found else 0.0

# --- Süreçler arası hat ---

func _ask(peer_id: int, method: StringName, args: Array = []) -> Variant:
	_next += 1
	var id := _next
	_do.rpc_id(peer_id, id, method, args)
	var end := Time.get_ticks_msec() + 15000
	while not _answers.has(id) and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return _answers.get(id)

@rpc("authority", "call_remote", "reliable")
func _do(id: int, method: StringName, args: Array) -> void:
	var result: Variant = await callv(method, args)
	if Net.is_online():
		_answer.rpc_id(1, id, result)

@rpc("any_peer", "call_remote", "reliable")
func _answer(id: int, result: Variant) -> void:
	_answers[id] = result
