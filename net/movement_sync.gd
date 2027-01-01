class_name MovementSync
extends Node
## Hareket. Herkes kendi gövdesini yürütür; host hızı boya göre denetler ve sonucu dağıtır.
## Sahnedeki gövdeleri NetBody buraya bağlar.

## Host bir oyuncuyu taşıdı (doğma, zindan, hız düzeltmesi).
signal teleported(peer_id: int, position: Vector3)
## Host'ta: istemci o günün şatosunu kurdu, doğma noktasına konmak istiyor.
signal placing_requested(peer_id: int, day: int)

const MAX_BUFFERED := 32

var _latest: Dictionary[int, MoveState] = {}
var _buffers: Dictionary[int, Array] = {}         # uzaktakiler: eskiden yeniye MoveState
var _clock_offsets: Dictionary[int, float] = {}   # gönderenin saati - bizim saatimiz, ms
var _epochs: Dictionary[int, int] = {}
var _guards: Dictionary[int, MoveGuard] = {}      # yalnızca host
## Son hareket paketinden, hiç gelmediyse odaya girdiğinden beri geçen süre, sn. İstemci yalnızca host'unkini tutar.
## Fizik adımlarıyla sayılır: kendi oyunumuz donunca herkes susmuş görünmez.
var _silence: Dictionary[int, float] = {}
var _castle_ages: Dictionary[int, float] = {}     # odaya gireli ya da yeni şatoya geçeli kaç sn oldu, donmaları sayılmaz
var _heard: Dictionary[int, bool] = {}            # hareketi en az bir kez gelenler
var _pushes: Dictionary[int, float] = {}          # yalnızca host, rüzgârın kattığı hız
var _since_send := 0.0
var _tick_time := _now()                          # fizik adımlarıyla ilerleyen saat, ms

func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)

func reset() -> void:
	for d in _all_records():
		d.clear()

func remove_player(peer_id: int) -> void:
	for d in _all_records():
		d.erase(peer_id)

func _all_records() -> Array[Dictionary]:
	return [_latest, _buffers, _clock_offsets, _epochs, _guards, _silence, _castle_ages, _heard, _pushes]

func has_position(peer_id: int) -> bool:
	return _latest.has(peer_id)

## Bilinen son konum, yumuşatılmamış. Host'un kararları buna dayanır.
func position_of(peer_id: int) -> Vector3:
	return _latest[peer_id].position if _latest.has(peer_id) else Vector3.ZERO

## Oyuncunun bildirdiği yürüyüşle ve host'un bildiği boyuyla en yüksek hızı.
func top_speed(peer_id: int) -> float:
	var gait := _latest[peer_id].gait if _latest.has(peer_id) else MovementRules.Gait.WALK as int
	return MovementRules.top_speed(clampi(gait, 0, MovementRules.Gait.size() - 1), Net.height_of(peer_id))

## Odaya girdi, sessizliği sayılmaya başlar.
func expect(peer_id: int) -> void:
	_silence[peer_id] = 0.0
	_castle_ages[peer_id] = 0.0

## Yeni şatoyu ya da üssü ilk kez çizen de donabilir, odaya yeni girmiş gibi beklenir.
func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:
		for id: int in _castle_ages:
			_castle_ages[id] = 0.0

func has_heard(peer_id: int) -> bool:
	return _heard.has(peer_id)

## Oyuncudan (istemcide yalnızca host'tan) kaç saniyedir hareket paketi gelmiyor.
func silent_for(peer_id: int) -> float:
	return _silence.get(peer_id, 0.0)

func _hear(peer_id: int) -> void:
	# İlk çizim art arda birkaç donma olabilir (üste 54, sonra 9 sn). Açılan, daha yeni gelmiş sayılmayı sürdürür.
	if silent_for(peer_id) > NetConfig.GHOST_AFTER:
		_castle_ages[peer_id] = maxf(_castle_ages.get(peer_id, 0.0) - silent_for(peer_id), 0.0)
	_silence[peer_id] = 0.0
	_heard[peer_id] = true

## Kopmuş sayılır mı? Donduğu bilinen beklenir. Şatoya yeni gelmişken susan da, onu ilk kez çizerken donmuş olabilir.
func is_lost(peer_id: int) -> bool:
	var silence := silent_for(peer_id)
	if silence < NetConfig.FROZEN_LIMIT and Net.is_frozen(peer_id, NetConfig.SILENCE_LIMIT):
		return false
	var new_here: bool = _castle_ages.get(peer_id, 0.0) - silence < NetConfig.FIRST_RUN_LIMIT
	return silence > (NetConfig.FIRST_RUN_LIMIT if new_here else NetConfig.SILENCE_LIMIT)

## Aynı kişi geri gelince: eski hâli kopmuş mu? Daha hiç haber vermeyenin oyunu yükleniyor olabilir, o daha çok beklenir.
## Donmuşsa kopmamıştır, gelen aynı bilgisayarda açılan ikinci oyundur. Donan oyununu kapatıp açan yine eski yerini alır:
## yeniden açılana dek SIGN_LATE çoktan dolar.
func is_ghost(peer_id: int) -> bool:
	if Net.is_frozen(peer_id, NetConfig.SIGN_LATE):
		return false
	return silent_for(peer_id) > (NetConfig.GHOST_AFTER if has_heard(peer_id) else NetConfig.SILENCE_LIMIT)

## Yalnızca host: oyuncuyu bir yere koyar. Hız denetimine takılmaz.
func teleport(peer_id: int, position: Vector3) -> void:
	if not Net.is_host() or not Net.players.has(peer_id):
		return
	if _guards.has(peer_id):
		_guards[peer_id].restart(position, _now() / 1000.0)
	_move_to(peer_id, position)

## Yola çıkmış eski hareketler yeni epoch'u taşımaz, sayılmaz.
func _move_to(peer_id: int, position: Vector3) -> void:
	var epoch: int = (_epochs.get(peer_id, 0) + 1) % 256
	_place(peer_id, position, epoch)
	_teleported.rpc(peer_id, position, epoch)

func request_placing(day: int) -> void:
	if Net.is_online() and not Net.is_host():
		_request_placing.rpc_id(Net.HOST_ID, day)

@rpc("any_peer", "call_remote", "reliable")
func _request_placing(day: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if Net.is_host() and Net.players.has(sender):
		placing_requested.emit(sender, day)

## Kendi gövdemizin bu karedeki durumu.
func submit_local(position: Vector3, yaw: float, pitch: float, gait: int) -> void:
	if not Net.is_online():
		return
	var s := MoveState.new()
	s.peer_id = Net.my_id()
	s.stamp = roundi(_tick_time)
	s.epoch = _epochs.get(s.peer_id, 0)
	s.gait = gait
	s.position = position
	s.yaw = yaw
	s.pitch = pitch
	_latest[s.peer_id] = s

## Uzaktaki oyuncunun bu fizik adımındaki yumuşatılmış duruşu; bilinmiyorsa null.
func sample(peer_id: int) -> MoveState:
	var buffer: Array = _buffers.get(peer_id, [])
	if buffer.is_empty():
		return _latest.get(peer_id)
	var t: float = _tick_time + _clock_offsets[peer_id] - NetConfig.INTERPOLATION_DELAY_MS
	while buffer.size() > 2 and buffer[1].stamp <= t:
		buffer.pop_front()
	if buffer.size() == 1:
		return buffer[0]
	var a: MoveState = buffer[0]
	var b: MoveState = buffer[1]
	t = clampf(t, a.stamp, b.stamp + NetConfig.EXTRAPOLATION_MS)
	return MoveState.blend(a, b, (t - a.stamp) / (b.stamp - a.stamp))

func send_all_to(peer_id: int) -> void:
	for id: int in _latest:
		_teleported.rpc_id(peer_id, id, _latest[id].position, _epochs.get(id, 0))

## Düşük kare hızında bir karede birkaç fizik adımı art arda çalışır. Gerçek saat kullanılsa gönderdiğimiz
## duruşlar aynı anda alınmış görünür ve arkadaşlarımız bizi ışık hızında koşuyor sanırdı; uzaktaki gövde de
## adımların arasında kıpırdamaz, player/ onu durmuş sanıp adımlarını saymazdı.
func _advance_clock(delta: float) -> void:
	_tick_time += delta * 1000.0
	var error := _now() - _tick_time
	if error > 1000.0 and Net.is_online():
		NetLog.write("Bu bilgisayarda oyun %.1f sn dondu" % (error / 1000.0))
	_tick_time += error if absf(error) > 200.0 else error * 0.05

func _physics_process(delta: float) -> void:
	_advance_clock(delta)
	if not Net.is_online():
		return
	for clock: Dictionary in [_silence, _castle_ages]:
		for id: int in clock:
			clock[id] += delta
	_since_send += delta
	if _since_send < 1.0 / NetConfig.MOVE_SEND_RATE - 0.001:
		return
	_since_send = 0.0
	if Net.is_host():
		# Kimsenin gövdesi yokken de gider: istemci host'un yaşadığını bundan bilir.
		if Net.players.size() > 1:
			_broadcast.rpc(MoveState.encode(_latest.values()))
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		# Host çıkınca Steam bağlantıyı oturum daha bitmeden kapatır, o arada yollanan her paket hata yazar.
		# Gövdesi olmayan boş yollar: host onun da yaşadığını bundan bilir.
		var me: Array = [_latest[Net.my_id()]] if _latest.has(Net.my_id()) else []
		_submit.rpc_id(Net.HOST_ID, MoveState.encode(me))

@rpc("any_peer", "call_remote", "unreliable_ordered", NetConfig.CHANNEL_MOVE)
func _submit(data: PackedByteArray) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not Net.is_host() or not Net.players.has(sender):
		return
	_hear(sender)
	var states := MoveState.decode(data)
	if states.size() != 1:
		return
	var s := states[0]
	s.peer_id = sender
	if s.epoch != _epochs.get(sender, 0):
		return  # ışınlamadan önce yola çıkmış
	var guard: MoveGuard = _guards.get_or_add(sender, MoveGuard.new())
	if guard.accept(s.position, _now() / 1000.0, max_speed(sender)):
		_store_remote(s)
	else:
		_move_to(sender, position_of(sender))

static func speed_limit(height: float) -> float:
	return Tuning.SPEED_RUN * HeightRules.speed_mult(height) * NetConfig.SPEED_TOLERANCE

func max_speed(peer_id: int) -> float:
	return speed_limit(Net.height_of(peer_id)) + _pushes.get(peer_id, 0.0)

## Host: oyuncuyu bu fizik adımında rüzgâr şu hızla savuruyor. Esinti onun ekranında daha geç biter,
## bu yüzden pay birden kesilmez.
func allow_push(peer_id: int, speed: float, delta: float) -> void:
	_pushes[peer_id] = maxf(speed, _pushes.get(peer_id, 0.0) - NetConfig.PUSH_FADE * delta)

@rpc("authority", "call_remote", "unreliable_ordered", NetConfig.CHANNEL_MOVE)
func _broadcast(data: PackedByteArray) -> void:
	_hear(Net.HOST_ID)
	for s in MoveState.decode(data):
		if s.peer_id != Net.my_id() and Net.players.has(s.peer_id):
			_store_remote(s)

func _store_remote(s: MoveState) -> void:
	var id := s.peer_id
	if s.epoch != _epochs.get(id, 0):
		# Işınlama haberi başka kanaldan gelir; hangisi önce gelirse gelsin eski yol silinir.
		if not _is_newer_epoch(s.epoch, _epochs.get(id, 0)):
			return
		_epochs[id] = s.epoch
		_buffers.erase(id)
	var buffer: Array = _buffers.get_or_add(id, [])
	if not buffer.is_empty() and s.stamp <= buffer.back().stamp:
		return
	# En hızlı gelen paket saat farkını en iyi gösterir; yavaşlar onu yalnızca azar azar çeker.
	var offset := s.stamp - _now()
	var known: float = _clock_offsets.get(id, offset)
	_clock_offsets[id] = maxf(offset, lerpf(known, offset, 0.02))
	buffer.append(s)
	if buffer.size() > MAX_BUFFERED:
		buffer.pop_front()
	_latest[id] = s

@rpc("authority", "call_remote", "reliable")
func _teleported(peer_id: int, position: Vector3, epoch: int) -> void:
	if Net.players.has(peer_id) and not _is_newer_epoch(_epochs.get(peer_id, 0), epoch):
		_place(peer_id, position, epoch)

func _place(peer_id: int, position: Vector3, epoch: int) -> void:
	var s := MoveState.new()
	if _latest.has(peer_id):
		s = MoveState.blend(_latest[peer_id], _latest[peer_id], 1.0)
	s.peer_id = peer_id
	s.position = position
	s.epoch = epoch
	_epochs[peer_id] = epoch
	_latest[peer_id] = s
	_buffers.erase(peer_id)
	teleported.emit(peer_id, position)

## epoch 0-255 arasında döner.
static func _is_newer_epoch(a: int, b: int) -> bool:
	return a != b and posmod(a - b, 256) < 128

static func _now() -> float:
	return Time.get_ticks_usec() / 1000.0
