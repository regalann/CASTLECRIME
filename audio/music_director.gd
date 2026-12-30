class_name MusicDirector
extends Node
## Müzik. Soygun parçası aynı uzunlukta dört katmandır; hepsi birlikte çalar, olaya göre açılıp kısılır.
## Böylece kovalamaca, ezginin tam ortasından ölçü kaçırmadan girer.
## Şatolar ezgiyi ve akorları paylaşır, çalgıları değişir. Kendi dosyası olmayan katman ilk şatonunkidir.

const LAYERS: Array[String] = ["calm", "sneak", "tense", "chase"]   # AudioRules.Layer sırası
const PATH := "res://audio/music/%s.ogg"
const FIRST_CASTLE := &"cat_castle"
const RISE := [0.5, 0.5, 1.2, 3.0]    # /sn, katman açılırken
const FALL := 0.6                     # /sn
const LOBBY_FADE := 0.7               # /sn
const HEIST_DB := -7.0                # adımlar ve kedi müziğin üstünde duyulsun
const LOBBY_DB := -5.0
const STING_DB := -3.0
const DUCKED_DB := -9.0               # kısa müzik çalarken arkadaki iner
const DUCK_SPEED := 30.0              # dB/sn
const HIDDEN_DB := -5.0

var levels: Array[float] = [0.0, 0.0, 0.0, 0.0]
var castle_id := &""

var _layers := AudioStreamSynchronized.new()
var _heist := AudioStreamPlayer.new()
var _lobby := AudioStreamPlayer.new()
var _sting := AudioStreamPlayer.new()
var _lobby_level := 0.0
var _phase := EventBus.Phase.LOBBY
var _owner := EventBus.OwnerState.SLEEPING
var _roused := false   # sahip hırsızları duydu; kendiliğinden gezinirken duymamıştır
var _chasing_cats: Dictionary[int, bool] = {}
var _meter := 0.0
var _hidden := false
var _over_quota := false

func _ready() -> void:
	for player: AudioStreamPlayer in [_heist, _lobby, _sting]:
		player.bus = &"Music"
		add_child(player)
	_lobby.stream = _load("lobby", true)
	_heist.stream = _layers
	_heist.volume_db = HEIST_DB
	_sting.volume_db = STING_DB
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.owner_state_changed.connect(_on_owner_state_changed)
	EventBus.cat_state_changed.connect(func(id: int, state: EventBus.CatState) -> void:
		if state == EventBus.CatState.CHASING:
			_chasing_cats[id] = true
		else:
			_chasing_cats.erase(id))
	EventBus.noise_meter_changed.connect(func(value: float) -> void: _meter = value)
	EventBus.loot_total_changed.connect(_on_loot_total_changed)
	EventBus.hide_entered.connect(func(_spot: int, id: int) -> void: _hidden = _hidden or id == Net.my_id())
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: _hidden = _hidden and id != Net.my_id())
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _on_phase_changed(EventBus.Phase.LOBBY, 1))

func is_heist_playing() -> bool:
	return _heist.playing

func is_lobby_playing() -> bool:
	return _lobby.playing

func current_sting() -> String:
	return _sting.stream.resource_path.get_file().get_basename() if _sting.playing else ""

func _process(delta: float) -> void:
	var in_heist := _phase == EventBus.Phase.HEIST
	var goal: Array[float] = [0.0, 0.0, 0.0, 0.0]
	if in_heist:
		goal = AudioRules.music_mix(_owner, not _chasing_cats.is_empty(), _meter)
	var loudest := 0.0
	for i in levels.size():
		levels[i] = move_toward(levels[i], goal[i], (RISE[i] if goal[i] > levels[i] else FALL) * delta)
		loudest = maxf(loudest, levels[i])
		if i < _layers.stream_count:
			_layers.set_sync_stream_volume(i, _to_db(levels[i]))
	if _heist.playing and not in_heist and loudest <= 0.0:
		_heist.stop()
	_lobby_level = move_toward(_lobby_level, 0.0 if in_heist or _sting.playing else 1.0, LOBBY_FADE * delta)
	_lobby.volume_db = LOBBY_DB + _to_db(_lobby_level)
	if _lobby_level > 0.0 and not _lobby.playing:
		_lobby.play()
	elif _lobby_level <= 0.0 and in_heist:
		_lobby.stop()
	var under := HEIST_DB + (DUCKED_DB if _sting.playing else 0.0) + (HIDDEN_DB if _hidden else 0.0)
	_heist.volume_db = move_toward(_heist.volume_db, under, DUCK_SPEED * delta)

func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	var before := _phase
	_phase = phase
	if phase != EventBus.Phase.HEIST:
		_owner = EventBus.OwnerState.SLEEPING
		_roused = false
		_chasing_cats.clear()
		_meter = 0.0
		_hidden = false
		_over_quota = false
	if phase == before:
		return
	match phase:
		EventBus.Phase.HEIST:
			_prepare(Castles.for_day(day).id)
			_play_sting("sting_start")
			_heist.play()
		EventBus.Phase.RESULTS, EventBus.Phase.VICTORY:
			_play_sting("jingle_win")
		EventBus.Phase.GAME_OVER:
			_play_sting("jingle_lose")

func _on_owner_state_changed(state: EventBus.OwnerState) -> void:
	var before := _owner
	_owner = state
	if _phase != EventBus.Phase.HEIST or state == before:
		return
	if state == EventBus.OwnerState.SLEEPING:
		_roused = false
		_play_sting("sting_owner_asleep")
	elif state != EventBus.OwnerState.RETURNING and not _roused:
		_roused = true
		_play_sting("sting_owner_awake")

func _on_loot_total_changed(total: int, quota: int) -> void:
	var over := quota > 0 and total >= quota
	if over and not _over_quota and _phase == EventBus.Phase.HEIST:
		_play_sting("sting_quota")
	_over_quota = over

func _prepare(id: StringName) -> void:
	if id == castle_id:
		return
	castle_id = id
	_heist.stop()
	_layers.stream_count = LAYERS.size()
	for i in LAYERS.size():
		var own := "%s_%s" % [id, LAYERS[i]]
		_layers.set_sync_stream(i, _load(own if ResourceLoader.exists(PATH % own) else "%s_%s" % [FIRST_CASTLE, LAYERS[i]], true))
		_layers.set_sync_stream_volume(i, AudioRules.SILENT_DB)

func _play_sting(piece: String) -> void:
	_sting.stream = _load(piece, false)
	_sting.play()

func _to_db(level: float) -> float:
	return maxf(linear_to_db(maxf(level, 0.0001)), AudioRules.SILENT_DB)

static func _load(piece: String, looped: bool) -> AudioStream:
	var stream := load(PATH % piece) as AudioStreamOggVorbis
	stream.loop = looped
	return stream
