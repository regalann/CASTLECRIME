class_name Ambience
extends Node
## Şatonun kendi sesi: gece, ateşler, saatler, arada bir gıcırdayan ev. Odaya göre yankıyı da ayarlar.
## Kendi eşyasını seslendirmek isteyen, düğümü `sound_source` grubuna koyup `sound` meta'sına
## `SoundBank.LOOPS` içinden bir ad yazar.

const SOURCES := &"sound_source"
const MAX_NEAR := 5                   # aynı anda çalan en çok kaynak; en yakınları seçilir
const REFRESH := 0.4                  # sn
const REVERB_SPEED := 1.5             # /sn
const NOISE_WAIT := [14.0, 34.0]      # sn, iki rastgele ev sesi arası
const NOISE_AWAY := [7.0, 18.0]       # m
const INDOOR_NIGHT := 0.35
## Işık noktasının etiketi -> ses düzeyi (dB). Şömine meşaleden gürdür.
const FIRES: Dictionary[StringName, float] = { &"fireplace": 3.0, &"torch": -8.0 }
## Şatoya özel, her yerde duyulan uğultu.
const BEDS: Dictionary[StringName, StringName] = { &"clock_tower": &"ambience/gears", &"alchemist_castle": &"ambience/cauldron" }
const CLOCKS: Dictionary[String, StringName] = { "grandfather_clock": &"ambience/clock_big", "clock": &"ambience/clock_small" }

var _loops: Dictionary[int, SoundLoop] = {}      # kaynağın düğüm kimliği -> sesi
var _night: SoundLoop
var _crickets: SoundLoop
var _bed: SoundLoop
var _reverb: AudioEffectReverb
var _goal := AudioRules.reverb(100.0, false)
var _open_sky := false
var _refresh_wait := 0.0
var _noise_wait := 20.0

@onready var _sfx: Sfx = %Sfx

func _ready() -> void:
	var bus := AudioServer.get_bus_index(&"World")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectReverb:
			_reverb = AudioServer.get_bus_effect(bus, i)

func is_outdoors() -> bool:
	return _open_sky

func _process(delta: float) -> void:
	_reverb.room_size = move_toward(_reverb.room_size, _goal.x, REVERB_SPEED * delta)
	_reverb.wet = move_toward(_reverb.wet, _goal.y, REVERB_SPEED * 0.3 * delta)
	_refresh_wait -= delta
	if _refresh_wait <= 0.0:
		_refresh_wait = REFRESH
		_refresh()
	_noise_wait -= delta
	if _noise_wait <= 0.0:
		_noise_wait = randf_range(NOISE_WAIT[0], NOISE_WAIT[1])
		if is_instance_valid(_night):
			_random_noise()

func _refresh() -> void:
	var castle := GameAudio.find_castle(get_tree())
	if castle == null:
		for loop: Variant in [_night, _crickets, _bed] + _loops.values():
			if is_instance_valid(loop):
				loop.finish()
		_loops.clear()
		_night = null
		_crickets = null
		_bed = null
		return
	_listen_to_room(castle)
	if not is_instance_valid(_night):
		_night = _sfx.loop(&"ambience/night", null)
		_crickets = _sfx.loop(&"ambience/crickets", null)
	var bed: StringName = BEDS.get(Castles.for_day(castle.day).id, &"")
	if bed and not is_instance_valid(_bed):
		_bed = _sfx.loop(bed, null)
	elif not bed and is_instance_valid(_bed):
		_bed.finish()
		_bed = null
	_night.level = 1.0 if _open_sky else INDOOR_NIGHT
	_crickets.level = 1.0 if _open_sky else 0.0
	_choose_near()

func _listen_to_room(castle: Level) -> void:
	var id := castle.room_at(_sfx.ear())
	_open_sky = id == &""
	for room in castle.layout.rooms:
		if room.id == id:
			_open_sky = room.open_sky
			_goal = AudioRules.reverb(room.rect.get_area(), room.open_sky)
	if id == &"":
		_goal = AudioRules.reverb(0.0, true)

## Yakındaki ateş ve saatleri açar, uzaklaşanı kısar.
func _choose_near() -> void:
	var found: Array[Array] = []      # [uzaklık, düğüm, ses, düzey]
	for light: Node3D in get_tree().get_nodes_in_group(&"level_light"):
		if FIRES.has(light.tag):
			_consider(found, light, &"ambience/fire", FIRES[light.tag])
	for item: Node3D in get_tree().get_nodes_in_group(&"loot_items"):
		for word in CLOCKS:
			if word in str(item.get(&"tag")):
				_consider(found, item, CLOCKS[word], 0.0)
				break
	for source: Node3D in get_tree().get_nodes_in_group(SOURCES):
		_consider(found, source, source.get_meta(&"sound"), 0.0)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	found.resize(mini(found.size(), MAX_NEAR))
	var wanted := found.map(func(f: Array) -> int: return f[1].get_instance_id())
	for id: int in _loops.keys():
		if not is_instance_valid(_loops[id]):
			_loops.erase(id)
		elif id not in wanted:
			_loops[id].finish()
			_loops.erase(id)
	for i in found.size():
		if not _loops.has(wanted[i]):
			_loops[wanted[i]] = _sfx.loop(found[i][2], found[i][1], Vector3.ZERO, found[i][3])

func _consider(found: Array[Array], node: Node3D, cue: StringName, volume: float) -> void:
	var gap := _sfx.distance_to_ear(node.global_position)
	if gap < SoundBank.reach(cue):
		found.append([gap, node, cue, volume])

func _random_noise() -> void:
	var away := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(NOISE_AWAY[0], NOISE_AWAY[1])
	_sfx.play(&"ambience/owl" if _open_sky else &"ambience/house", _sfx.ear() + away + Vector3.UP * 2.0)
