class_name ObstacleSounds
extends Node
## 2-10. şatoların engelleri. Üç şeyi kendiliğinden çalar: şato saatine bağlı engeller (uyarı, açık, kapalı),
## engellerin çıkardığı gürültü (`noise_made`, OBSTACLE) ve canlıların adımı ile boştaki sesi.
## Geri kalan anları (tablonun gözü döndü, kapı "olmaz" dedi) engeli yazan `sound_requested` ile ister.

const GROUP := &"obstacles"           # düğümde `tag` alanı vardır
const FIND := 6.0                     # m, gürültünün hangi engelden geldiğini ararken
const RIGHT_THERE := 1.5              # m
const NO_LOOP := &""

## Şato saatindeki engel -> [uyarı, uyarının olaydan kaç sn önce çaldığı, açılınca, açıkken dönen, kapanınca, kapalıyken dönen].
const CYCLES: Dictionary[StringName, Array] = {
	&"clock_gong": [&"clock/whirr", 3.6, &"clock/gong", NO_LOOP, &"", NO_LOOP],
	&"tide": [&"tide/warn", 4.5, &"tide/rise", &"tide/water", &"tide/fall", NO_LOOP],
	&"wind": [&"wind/warn", 2.0, &"", &"wind/gust", &"", NO_LOOP],
	&"soldiers": [&"", 0.0, &"soldiers/stop", NO_LOOP, &"", &"soldiers/music"],
	&"dragon": [&"", 0.0, &"", &"dragon/snore", &"", &"dragon/breathe"],
}
const GONG_WAIT := 1.65               # sn, çan sürerken iki vuruş arası
## Engel gürültü çıkarınca.
const NOISES: Dictionary[StringName, StringName] = {
	&"geese": &"geese/honk", &"cuckoo": &"cuckoo/call", &"portrait": &"portrait/scream", &"ghost": &"ghost/boo",
	&"glass": &"item/break", &"parrot": &"parrot/squawk", &"penguins": &"penguins/chatter", &"soldiers": &"soldiers/horn",
	&"fog": &"fog/cough", &"mimic": &"mimic/bite", &"dragon": &"dragon/roar",
	&"guest": &"portrait/scream", &"kittens": &"cat/meow",
}
## Aynı kaydı başka biri de kullanıyorsa ayırt edilsin diye perdesi.
const PITCH: Dictionary[StringName, float] = { &"guest": 1.22, &"kittens": 1.7 }
## Ötekilerden gür çıkan: [düzeyine eklenen (dB), duyulduğu uzaklık (m), yakındaki tavanı (dB)].
const LOUD: Dictionary[StringName, Array] = { &"guest": [6.0, 100.0, 8.0] }
## Hangi şatoda olursa olsun gelebilenler (core/night_rules.gd).
const NIGHT_VISITORS: Array[StringName] = [&"guest", &"kittens"]
## Art arda gürültü çıkaran engelin sesi en az bu aralıkla çalar (sn). Penguen sürüsü yürürken yarım saniyede bir
## duyurur; pay, her ikinci duyurunun kare kaymasıyla kaçmaması içindir.
const NOISE_GAP: Dictionary[StringName, float] = { &"penguins": 0.9 }
## Yürüyen engeller: [adım sesi, adım boyu (m)].
const STEPS: Dictionary[StringName, Array] = {
	&"geese": [&"step/goose", 0.35], &"penguins": [&"step/penguin", 0.4], &"soldiers": [&"step/soldier", 0.4],
	&"guest": [&"step/owner", 0.7],
}
## Kendi halindeyken dönen ses; aynı engelden en yakındaki çalar.
const IDLE: Dictionary[StringName, StringName] = {
	&"geese": &"geese/murmur", &"ghost": &"ghost/moan", &"fog": &"fog/hiss",
}

## Üstüne örtü asılınca hışırdayanlar ve örtülü durumları. Örtü geri alınırken eşya sesi çalar.
const COVERED: Dictionary[StringName, int] = {
	&"portrait": Portrait.State.COVERED, &"parrot": Parrot.State.COVERED,
}

var _tags: Array[StringName] = []     # bugünün engelleri
var _on: Dictionary[StringName, bool] = {}
var _warn_in: Dictionary[StringName, float] = {}
var _loops: Dictionary[StringName, SoundLoop] = {}
var _gong_wait := 0.0
var _quiet: Dictionary[StringName, float] = {}    # engel -> gürültü sesinin yeniden çalabilmesine kalan (sn)
var _cleared: Dictionary[int, bool] = {}          # dağıtılmış sislerin engel kimliği
var _strides := Strides.new()
var _in_heist := false

@onready var _sfx: Sfx = %Sfx

func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.castle_cycle_changed.connect(_on_cycle_changed)
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.obstacle_state_changed.connect(_on_state_changed)
	EventBus.power_changed.connect(func(on: bool) -> void: _sfx.play_flat(&"night/power_on" if on else &"night/power_off"))
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _on_phase_changed(EventBus.Phase.LOBBY, 1))

func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	_in_heist = phase == EventBus.Phase.HEIST
	_tags.clear()
	_on.clear()
	_warn_in.clear()
	_strides.clear()
	_quiet.clear()
	_cleared.clear()
	if not _in_heist:
		for tag in _loops:
			_stop(tag)
		_loops.clear()
		return
	_tags = Castles.obstacles(day) + NIGHT_VISITORS
	for tag in _tags:
		if CYCLES.has(tag):
			_wait_for_warning(tag)

func _process(delta: float) -> void:
	if not _in_heist:
		return
	for tag in _quiet:
		_quiet[tag] -= delta
	for tag in _warn_in.keys():
		_warn_in[tag] -= delta
		if _warn_in[tag] <= 0.0:
			_warn_in.erase(tag)
			_play(CYCLES[tag][0], tag)
	if _on.get(&"clock_gong", false):
		_gong_wait -= delta
		if _gong_wait <= 0.0:
			_gong_wait = GONG_WAIT
			_play(CYCLES[&"clock_gong"][2], &"clock_gong")
	for tag in _tags:
		if CYCLES.has(tag):
			_keep(tag, CYCLES[tag][3 if _on.get(tag, false) else 5])
		elif IDLE.has(tag):
			_keep(tag, IDLE[tag])

func _physics_process(_delta: float) -> void:
	if not _in_heist:
		return
	for body: Node3D in get_tree().get_nodes_in_group(GROUP):
		var tag: Variant = body.get(&"tag")
		if tag != null and STEPS.has(tag) and _strides.stepped(body, STEPS[tag][1]):
			_sfx.play(STEPS[tag][0], body.global_position, 0.0, PITCH.get(tag, 1.0))

# --- Şato saati ---

func _on_cycle_changed(tag: StringName, on: bool) -> void:
	if not CYCLES.has(tag) or _on.get(tag, false) == on:
		return
	_on[tag] = on
	_warn_in.erase(tag)
	if on:
		_gong_wait = 0.0
		if tag != &"clock_gong":
			_play(CYCLES[tag][2], tag)
	else:
		_play(CYCLES[tag][4], tag)
		_wait_for_warning(tag)

## Dönem kapalı başlar. Host dönemi durdurduysa uyarı bir kez boşuna çalabilir.
func _wait_for_warning(tag: StringName) -> void:
	if CYCLES[tag][0]:
		var cycle: Array = CastleClock.CYCLES[tag]
		_warn_in[tag] = maxf(cycle[0] - cycle[1] - CYCLES[tag][1], 0.0)

# --- Gürültü ---

func _on_noise_made(at: Vector3, _loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if kind != EventBus.NoiseKind.OBSTACLE:
		return
	var tag := _noisy(at, peer_id)
	if not tag:
		return
	if _quiet.get(tag, 0.0) > 0.0:
		return
	_quiet[tag] = NOISE_GAP.get(tag, 0.0)
	# Öksüren oyuncu boyuna göre ince veya kalın öksürür.
	var body := GameAudio.find_player(get_tree(), peer_id) if tag == &"fog" else null
	var loud: Array = LOUD.get(tag, [0.0, 0.0, AudioRules.NEAR_CEILING_DB])
	_sfx.play(NOISES[tag], at, loud[0], HeightRules.voice_pitch(body.height) if body else PITCH.get(tag, 1.0), loud[1], loud[2])

## Gürültüyü çıkaran engel. Oyuncunun kimliğiyle gelen, siste öksürendir. Ötekilerde önce tam orada duran
## aranır: başka bir engelin geniş alanı da aynı yeri kaplıyor olabilir.
func _noisy(at: Vector3, peer_id: int) -> StringName:
	if peer_id:
		return &"fog" if &"fog" in _tags else &""
	var best := &""
	var least := INF
	for tag in _tags:
		if not NOISES.has(tag) or tag == &"fog":
			continue
		for node in _sources(tag):
			var gap := node.global_position.distance_to(at)
			if gap > RIGHT_THERE:
				gap = RIGHT_THERE + _place(node, at).distance_to(at)
			if gap < least and gap < FIND:
				least = gap
				best = tag
	return best

# --- Durum ---

func _on_state_changed(obstacle_id: int, tag: StringName, state: int) -> void:
	if tag == &"fog":
		if state:
			_cleared[obstacle_id] = true
		else:
			_cleared.erase(obstacle_id)
	elif COVERED.get(tag, -1) == state:
		for node in _sources(tag):
			if node.get(&"obstacle_id") == obstacle_id:
				_sfx.play(&"hide/curtain", node.global_position)

# --- Yer ---

## Etiketi verilen engeller; canlısı veya düzeneği yoksa şatodaki noktası. Dağıtılmış sis sayılmaz.
func _sources(tag: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for group: StringName in [GROUP, &"level_hazard"]:
		for node: Node3D in get_tree().get_nodes_in_group(group):
			if node.get(&"tag") == tag and not (node is LevelMarker and _cleared.has(node.id)):
				out.append(node)
		if not out.is_empty():
			break
	return out

func _nearest(at: Vector3, tag: StringName) -> Node3D:
	var best: Node3D = null
	var least := INF
	for node in _sources(tag):
		var gap := _place(node, at).distance_to(at)
		if gap < least:
			least = gap
			best = node
	return best

## Sesin çıktığı yer: alanı olan noktada alanın `near`'e en yakın yeri, yoksa düğümün kendisi.
func _place(node: Node3D, near: Vector3) -> Vector3:
	var zone: Variant = node.get(&"zone")
	if zone is AABB and zone.has_volume():
		return near.clamp(zone.position, zone.end)
	return node.global_position

func _play(cue: StringName, tag: StringName) -> void:
	if not cue:
		return
	var source := _nearest(_sfx.ear(), tag)
	if source:
		_sfx.play(cue, _place(source, _sfx.ear()))
	else:
		_sfx.play_flat(cue)

func _keep(tag: StringName, cue: StringName) -> void:
	var current: Variant = _loops.get(tag)
	var source := _nearest(_sfx.ear(), tag) if cue else null
	if is_instance_valid(current) and not current.is_ending():
		if current.cue == cue and current.target == source:
			current.offset = _place(source, _sfx.ear()) - source.global_position
			return
		current.finish()
	_loops.erase(tag)
	if source:
		_loops[tag] = _sfx.loop(cue, source, _place(source, _sfx.ear()) - source.global_position)

func _stop(tag: StringName) -> void:
	if is_instance_valid(_loops[tag]):
		_loops[tag].finish()
