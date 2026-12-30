class_name GameDirector
extends Node
## Günü, parayı, gürültü sayacını ve kaydı yürütür. Oyun sahnesine bir tane konur.
## Yalnızca host'ta çalışır; istemcide susar. Sonuçları EventBus ile yayar, bkz. rules/README.md.

## Sayaç her karede değişir; ağı doldurmamak için bu aralıkla yayılır.
const METER_EMIT_INTERVAL := 0.1

const TOAST_OWNER_AWAKE := &"TOAST_OWNER_AWAKE"
const TOAST_OWNER_ASLEEP := &"TOAST_OWNER_ASLEEP"
const TOAST_OWNER_SLEEPLESS := &"TOAST_OWNER_SLEEPLESS"
const TOAST_OWNER_STROLL := &"TOAST_OWNER_STROLL"
const TOAST_QUOTA_REACHED := &"TOAST_QUOTA_REACHED"
const TOAST_STILL_LOADING := &"TOAST_STILL_LOADING"
const TOAST_TREASURE := &"TOAST_TREASURE"

@export var save_path := SaveStore.DEFAULT_PATH
## Verilirse herkes günün şatosunu yüklemeden soygun başlamaz. Üssü de varsa lobi üstür, şato yolda yüklenir.
@export var castles: CastleLoader
## Yol en az bu kadar sürer (sn); hızlı bilgisayarda yol ekranı parlayıp kaybolmasın.
@export var travel_time := 2.5
## Bazı şatoların kapısı özel eşya ister. Eşyalar şatolara konmadan açılmaz, yoksa ekip 4. şatoya giremez.
@export var entry_items := false

var state := RunState.new()
var meter := NoiseMeter.new()
var clock := CastleClock.new()

var _store: SaveStore
var _was_host := false
var _emitted_meter := 0.0
var _emitted_seconds := -1
var _emitted_crew := 0
var _since_meter_emit := 0.0
## Sahip bu gece kaç kez uyandırıldı. meter.wakings soyulmuş şatoda 1'den başlar, bu hep 0'dan.
var _wakings := 0
var _strolling := false   # sahip kendiliğinden kalktı, kimse uyandırmadı
## Oyuncunun en son yüklediği şatonun günü. Yalnızca host'ta dolar.
var _loaded_day: Dictionary[int, int] = {}
## Yola çıkılan an, ms. Kare sayılmaz: şato kurulurken oyun donar.
var _departed_at := 0


func _ready() -> void:
	_store = SaveStore.new(save_path)
	EventBus.phase_advance_requested.connect(_on_phase_advance_requested)
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.owner_state_changed.connect(_on_owner_state_changed)
	EventBus.item_secured.connect(_on_item_secured)
	EventBus.player_caught.connect(_on_player_caught)
	EventBus.player_freed.connect(_on_player_freed)
	EventBus.player_rejoined.connect(_on_player_rejoined)
	EventBus.castle_cycle_hold_requested.connect(_on_castle_cycle_hold_requested)
	EventBus.hideout_upgrade_requested.connect(_on_hideout_upgrade_requested)
	EventBus.hideout_castle_requested.connect(_on_hideout_castle_requested)
	EventBus.hideout_tool_requested.connect(_on_hideout_tool_requested)
	EventBus.hideout_tool_spent.connect(_on_hideout_tool_spent)
	EventBus.hideout_treasure_secured.connect(_on_hideout_treasure_secured)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if castles:
		castles.loaded.connect(_on_castle_loaded)


func _physics_process(delta: float) -> void:
	var host := _is_host()
	if host and not _was_host:
		_start_from_save()
	_was_host = host
	if host and state.phase == EventBus.Phase.TRAVEL and _has_arrived():
		state.advance()
		_after_phase_change()
	if not host or state.phase != EventBus.Phase.HEIST:
		return

	_tick_clock(delta)
	if meter.tick(delta):
		_tell_awake()
	_since_meter_emit += delta
	if meter.is_full() or _since_meter_emit >= METER_EMIT_INTERVAL:
		_emit_meter()

	if state.tick(delta):
		_after_phase_change()
	else:
		_emit_time()


func _tick_clock(delta: float) -> void:
	var was_masked := clock.masks_noise()
	for tag in clock.tick(delta):
		EventBus.castle_cycle_changed.emit(tag, clock.is_on(tag))
	if clock.masks_noise() != was_masked:
		EventBus.noise_mask_changed.emit(not was_masked)


## Soygun bitince açık kalan her şey kapanır, ertesi gün kapalı başlar.
func _stop_clock() -> void:
	var was_masked := clock.masks_noise()
	var active := clock.active()
	clock.stop()
	for tag in active:
		EventBus.castle_cycle_changed.emit(tag, false)
	if was_masked:
		EventBus.noise_mask_changed.emit(false)


## Bağlantı yokken de Godot tek oyuncuyu host sayar.
func _is_host() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.is_server()


func _players() -> Array[int]:
	var players: Array[int] = [multiplayer.get_unique_id()]
	players.append_array(multiplayer.get_peers())
	return players


func _everyone_loaded() -> bool:
	return castles == null or _players().all(func(id: int) -> bool: return _loaded_day.get(id, 0) == state.day)


func _start_from_save() -> void:
	state = RunState.from_save(_store.read(), entry_items)
	state.set_player_count(_players().size())
	meter.players = _players().size()
	_emitted_crew = 0
	_announce_phase()


func _after_phase_change() -> void:
	_save()
	_announce_phase()


func _save() -> void:
	var error := _store.write(state.to_save())
	if error != OK:
		push_warning("Kayıt yazılamadı: %s" % error_string(error))


func _announce_phase() -> void:
	var on_guard := state.phase == EventBus.Phase.HEIST and state.is_robbed()
	meter.reset(1 if on_guard else 0)
	_wakings = 0
	_strolling = false
	_stop_clock()
	if state.phase == EventBus.Phase.LOBBY:
		_loaded_day.clear()
	elif state.phase == EventBus.Phase.HEIST:
		clock.start(state.day)
	_emit_crew()  # yeni şato doğru yükseklikle kurulsun diye evreden önce
	if state.phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:
		EventBus.night_rolled.emit(randi_range(1, 0x7fffffff))
	EventBus.phase_changed.emit(state.phase, state.day)
	EventBus.loot_total_changed.emit(state.total, state.quota())
	_emit_hideout()
	if on_guard:
		EventBus.owner_sleep_changed.emit(meter.wakings)
	_emit_meter()
	_emitted_seconds = -1
	if state.phase == EventBus.Phase.HEIST:
		_emit_time()


func _emit_crew() -> void:
	if state.crew == _emitted_crew:
		return
	_emitted_crew = state.crew
	EventBus.crew_size_changed.emit(state.crew)


func _emit_hideout() -> void:
	var info := state.hideout.to_dict()
	info["castle"] = state.day
	info["open"] = state.last_open()
	info["passed"] = state.best_day - 1
	info["needs"] = state.needs()
	info["next"] = state.next_day()
	EventBus.hideout_changed.emit(info)


func _emit_meter() -> void:
	_since_meter_emit = 0.0
	if meter.value == _emitted_meter:
		return
	_emitted_meter = meter.value
	EventBus.noise_meter_changed.emit(meter.value)


func _emit_time() -> void:
	var seconds := ceili(state.time_left)
	if seconds == _emitted_seconds:
		return
	_emitted_seconds = seconds
	EventBus.heist_time_changed.emit(seconds)


func _on_phase_advance_requested() -> void:
	if not _is_host():
		return
	match state.phase:
		EventBus.Phase.LOBBY when castles and castles.hideout_scene:
			state.depart()
			_departed_at = Time.get_ticks_msec()
			_after_phase_change()
		EventBus.Phase.LOBBY when not _everyone_loaded():
			EventBus.toast_requested.emit(TOAST_STILL_LOADING)
		EventBus.Phase.TRAVEL:
			pass  # herkes şatoyu kurunca kendiliğinden başlar
		_:
			if state.advance():
				_after_phase_change()


func _has_arrived() -> bool:
	return _everyone_loaded() and Time.get_ticks_msec() - _departed_at >= travel_time * 1000.0


func _on_castle_cycle_hold_requested(tag: StringName, held: bool) -> void:
	if _is_host():
		clock.hold(tag, held)


func _on_hideout_upgrade_requested(id: StringName) -> void:
	if _in_hideout() and state.hideout.buy_upgrade(id):
		_after_hideout_change()


func _on_hideout_tool_requested(tag: StringName, take: bool) -> void:
	if _in_hideout() and (state.hideout.take_tool(tag) if take else state.hideout.return_tool(tag)):
		_after_hideout_change()


func _on_hideout_tool_spent(tag: StringName) -> void:
	if _is_host() and state.phase == EventBus.Phase.HEIST and state.hideout.spend_tool(tag):
		_emit_hideout()


func _on_hideout_treasure_secured(tag: StringName) -> void:
	if _is_host() and state.find_treasure(tag):
		EventBus.toast_requested.emit(TOAST_TREASURE)


func _on_hideout_castle_requested(day: int) -> void:
	if _in_hideout() and state.choose_castle(day):
		_after_hideout_change()
		EventBus.loot_total_changed.emit(state.total, state.quota())


func _in_hideout() -> bool:
	return _is_host() and state.phase == EventBus.Phase.LOBBY


func _after_hideout_change() -> void:
	_save()
	_emit_hideout()


func _on_castle_loaded(day: int) -> void:
	if _is_host():
		_loaded_day[multiplayer.get_unique_id()] = day
	elif multiplayer.has_multiplayer_peer() \
			and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_report_castle_loaded.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, day)


@rpc("any_peer", "call_remote", "reliable")
func _report_castle_loaded(day: int) -> void:
	if _is_host():
		_loaded_day[multiplayer.get_remote_sender_id()] = day


func _on_noise_made(at: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if _is_host() and state.phase == EventBus.Phase.HEIST and not clock.masks_noise():
		meter.add(loudness * _closeness(at), kind, peer_id)


## Uyuyan sahibe yakın gürültü daha çok sayılır. Sahibi olmayan sahnede 1.
func _closeness(at: Vector3) -> float:
	var sleeper := get_tree().get_first_node_in_group(&"castle_owner") as Node3D
	return NoiseRules.closeness(sleeper.global_position.distance_to(at)) if sleeper else 1.0


## Yatağına dönünce sayaç sıfırlanır, ama artık daha hafif uyur; gezintiden döndüyse uykusu da sayaç da olduğu gibi
## kalır. Gürültüden başka bir şeyle (kafasına gelen eşyayla, gezerken gördüğü hırsızla) alarma geçtiyse sayaç dolar.
func _on_owner_state_changed(owner_state: EventBus.OwnerState) -> void:
	if not _is_host() or state.phase != EventBus.Phase.HEIST:
		return
	var strolled := _strolling
	_strolling = owner_state == EventBus.OwnerState.RETURNING and not meter.is_full()
	if owner_state == EventBus.OwnerState.SLEEPING:
		if meter.is_full():
			meter.doze()
			_emit_meter()
			EventBus.owner_sleep_changed.emit(meter.wakings)
		elif not strolled:
			return
		EventBus.toast_requested.emit(TOAST_OWNER_ASLEEP)
	elif _strolling:
		EventBus.toast_requested.emit(TOAST_OWNER_STROLL)
	elif not meter.is_full():
		meter.fill()
		_emit_meter()
		_tell_awake()


func _tell_awake() -> void:
	_wakings += 1
	var sleepless := NoiseRules.is_sleepless(_wakings)
	if sleepless:
		EventBus.owner_sleepless.emit()
	EventBus.toast_requested.emit(TOAST_OWNER_SLEEPLESS if sleepless else TOAST_OWNER_AWAKE)


func _on_item_secured(item_id: int, value: int) -> void:
	if not _is_host():
		return
	var was_met := state.quota_met()
	if state.secure_item(item_id, value):
		_announce_loot(was_met)


func _set_player_count(count: int) -> void:
	var was_met := state.quota_met()
	var quota_changed := state.set_player_count(count)
	meter.players = count
	_emit_crew()
	if quota_changed:
		_announce_loot(was_met)


func _announce_loot(was_met: bool) -> void:
	EventBus.loot_total_changed.emit(state.total, state.quota())
	if state.quota_met() and not was_met:
		EventBus.toast_requested.emit(TOAST_QUOTA_REACHED)


func _on_player_caught(peer_id: int) -> void:
	if not _is_host():
		return
	state.jail(peer_id)
	_end_if_all_jailed(_players())


func _on_player_freed(peer_id: int) -> void:
	if _is_host():
		state.free_player(peer_id)


func _on_player_rejoined(old_peer_id: int, new_peer_id: int) -> void:
	if _is_host():
		state.move_player(old_peer_id, new_peer_id)


func _on_peer_connected(_peer_id: int) -> void:
	if _is_host():
		_set_player_count(_players().size())


## Zindan kaydı silinmez: dönerse player_rejoined ile yeni kimliğine taşınır.
func _on_peer_disconnected(peer_id: int) -> void:
	if not _is_host():
		return
	_loaded_day.erase(peer_id)
	var players := _players()
	players.erase(peer_id)
	_set_player_count(players.size())
	_end_if_all_jailed(players)


func _end_if_all_jailed(players: Array[int]) -> void:
	if state.end_if_all_jailed(players):
		_after_phase_change()
