extends TestCase
## Kışkırtıcı hareketlerin sesi: doğru anda, boya göre, kesilince susarak.

const PEER := 7
const STEP := 1.0 / 60.0

class FakePlayer extends Node3D:
	var peer_id := PEER
	var height := Tuning.HEIGHT_BASE

var audio: GameAudio
var emotes: EmoteSounds
var body: FakePlayer
var clock := 0.0
var heard: Array[Array] = []         # [an, ses, perde, yer]

func before_each() -> void:
	heard.clear()
	clock = 0.0
	audio = preload("res://audio/game_audio.tscn").instantiate()
	add_child(audio)
	emotes = audio.get_node("Emotes")
	emotes.set_process(false)   # zamanı test ilerletir
	body = FakePlayer.new()
	body.add_to_group(&"players")
	add_child(body)
	(audio.get_node("%Sfx") as Sfx).played.connect(func(cue: StringName, at: Vector3, _volume: float, pitch: float) -> void:
		heard.append([clock, cue, pitch, at]))

func after_each() -> void:
	audio.queue_free()
	body.queue_free()
	await get_tree().process_frame

func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		clock += STEP
		emotes._process(STEP)

func _times(cue: StringName) -> Array:
	return heard.filter(func(h: Array) -> bool: return h[1] == cue).map(func(h: Array) -> float: return h[0])

func _near(name: String, got: Array, wanted: Array) -> void:
	var same := got.size() == wanted.size()
	for i in mini(got.size(), wanted.size()):
		same = same and absf(got[i] - wanted[i]) <= STEP * 1.5
	check("%s: %s" % [name, got], same)

func test_every_emote_has_a_sound() -> void:
	for emote in Emotes.ALL:
		check("%s sesli" % emote, EmoteSounds.hits.has(emote))
		var last := -1.0
		for hit: Array in EmoteSounds.hits.get(emote, []):
			check("%s listede" % hit[1], SoundBank.CUES.has(hit[1]))
			check("%s vuruşları sıralı" % emote, hit[0] >= last)
			last = hit[0]
		if Emotes.SECONDS.has(emote):
			check("%s hareket bitmeden çalar" % emote, last < Emotes.SECONDS[emote])
		else:
			check("%s bırakılana kadar döner" % emote, EmoteSounds.REPEAT.get(emote, 0.0) > last - EmoteSounds.hits[emote][0][0])
	for emote: StringName in EmoteSounds.hits:
		check("%s hâlâ var" % emote, emote in Emotes.ALL)

func test_claps_land_on_the_hands_at_any_height() -> void:
	for height: float in [0.5, Tuning.HEIGHT_BASE, 6.0]:
		heard.clear()
		clock = 0.0
		body.height = height
		EventBus.player_emoted.emit(PEER, &"slow_clap")
		_run(4.0)
		_near("%.2f m" % height, _times(&"emote/clap"), [0.45, 1.05, 1.65, 2.25, 2.85])

func test_short_is_thin_and_tall_is_deep() -> void:
	var pitches := []
	for height: float in [0.5, Tuning.HEIGHT_BASE, 6.0]:
		heard.clear()
		body.height = height
		EventBus.player_emoted.emit(PEER, &"fig")
		_run(1.0)
		pitches.append(heard[0][2])
	check("cüce ince, dev kalın: %s" % [pitches], pitches[0] > pitches[1] and pitches[1] > pitches[2])
	near("normal boyda değişmez", pitches[1], 1.0, 0.01)

func test_twerk_goes_on_until_it_stops() -> void:
	EventBus.player_emoted.emit(PEER, &"twerk")
	_run(5.1)
	_near("çeyrek saniyede bir", _times(&"emote/bounce"), range(1, 21).map(func(i: int) -> float: return i * 0.25))
	EventBus.player_emoted.emit(PEER, &"")
	heard.clear()
	_run(2.0)
	equal("bırakınca susar", heard, [])

func test_interrupted_emote_is_cut() -> void:
	EventBus.player_emoted.emit(PEER, &"nose_thumb")
	_run(0.8)
	equal("iki hece söyledi", _times(&"emote/na").size(), 2)
	EventBus.player_emoted.emit(PEER, &"loser")
	_run(3.0)
	equal("ezgi yarıda kaldı", _times(&"emote/na").size(), 2)
	equal("yenisi başladı", _times(&"emote/whistle_down").size(), 1)
	EventBus.player_emoted.emit(PEER, &"twerk")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	heard.clear()
	_run(1.0)
	check("lobiye dönünce susar", _times(&"emote/bounce").is_empty())

func test_sound_follows_the_player_and_is_no_noise() -> void:
	var noises := []
	var count := func(_at: Vector3, loudness: float, _kind: int, _peer: int) -> void: noises.append(loudness)
	EventBus.noise_made.connect(count)
	EventBus.player_emoted.emit(PEER, &"slow_clap")
	_run(0.6)
	body.global_position = Vector3(5, 0, 0)
	_run(0.6)
	EventBus.noise_made.disconnect(count)
	near("koşarken alkış da gider", heard[1][3].x - heard[0][3].x, 5.0, 0.01)
	equal("gürültü sayılmaz", noises, [])

func test_long_freeze_does_not_pile_up() -> void:
	EventBus.player_emoted.emit(PEER, &"twerk")
	_run(0.1)
	emotes._process(3.0)
	check("donan bilgisayar birikeni bir anda çalmaz: %d" % heard.size(), heard.size() <= 4)

func test_leaving_player_is_silent() -> void:
	EventBus.player_emoted.emit(PEER, &"twerk")
	body.remove_from_group(&"players")
	_run(1.0)
	equal("gövde yoksa ses yok", heard, [])
