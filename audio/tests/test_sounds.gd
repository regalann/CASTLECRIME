extends TestCase
## Ses dosyaları, saf hesaplar ve olayların doğru sesi çıkarması.

const PEER := 1

## Sahte gövde: sesin baktığı alanlar.
class FakePlayer extends Node3D:
	var peer_id := PEER
	var height := Tuning.HEIGHT_BASE
	var gait := MovementRules.Gait.WALK

class FakeCat extends Node3D:
	var cat_id := 0

class FakeItem extends Node3D:
	var item_id := 0
	var tag := &""

var audio: GameAudio
var sfx: Sfx
var heard: Array[Array] = []         # [ses, düzey, perde]

func before_each() -> void:
	heard.clear()
	audio = preload("res://audio/game_audio.tscn").instantiate()
	add_child(audio)
	sfx = audio.get_node("%Sfx")
	sfx.played.connect(func(cue: StringName, _at: Vector3, volume: float, pitch: float) -> void: heard.append([cue, volume, pitch]))

func after_each() -> void:
	audio.queue_free()
	for child in get_children():
		child.queue_free()
	await _settle()

## Bilgisayar yavaşken arka arkaya fizik karesi koşabilir; her ikisinden de geçilmesini bekler.
func _settle() -> void:
	for i in 2:
		await get_tree().physics_frame
		await get_tree().process_frame

func _heard(cue: StringName) -> bool:
	return heard.any(func(h: Array) -> bool: return h[0] == cue)

func _count(cue: StringName) -> int:
	return heard.filter(func(h: Array) -> bool: return h[0] == cue).size()

func _loops() -> Array:
	return sfx.get_children().filter(func(n: Node) -> bool: return n is SoundLoop and not n.is_ending()) \
			.map(func(n: SoundLoop) -> StringName: return n.cue)

func _put(node: Node3D, group: StringName, at := Vector3.ZERO) -> Node3D:
	node.add_to_group(group)
	add_child(node)
	node.global_position = at
	return node

func _playing_flat(cue: String) -> int:
	return sfx.get_children().filter(func(n: Node) -> bool:
		return n is AudioStreamPlayer and n.playing and n.stream.resource_path.ends_with(cue + ".ogg")).size()

func _step_at(height: float) -> Array:
	heard.clear()
	var body: FakePlayer = _put(FakePlayer.new(), &"players")
	body.height = height
	var loudness := Tuning.STEP_WALK * HeightRules.step_noise_mult(height)
	EventBus.noise_made.emit(Vector3.ZERO, loudness, EventBus.NoiseKind.STEP, PEER)
	body.free()
	return heard[0]

# --- Dosyalar ---

func test_every_cue_has_a_file_and_every_file_a_cue() -> void:
	var known: Array[String] = []
	for cue: StringName in SoundBank.CUES.keys() + SoundBank.LOOPS.keys():
		var files := SoundBank.files(cue)
		check("%s sesinin dosyası var" % cue, not files.is_empty())
		known.append_array(files)
	for folder in DirAccess.get_directories_at("res://audio/sfx"):
		for file in DirAccess.get_files_at("res://audio/sfx/%s" % folder):
			if file.ends_with(".ogg"):
				check("%s/%s kullanılıyor" % [folder, file], "res://audio/sfx/%s/%s" % [folder, file] in known)

func test_variants_do_not_repeat() -> void:
	var bank := SoundBank.new()
	var last: AudioStream = null
	for i in 30:
		var next := bank.pick(&"step/stone")
		check("aynı adım sesi art arda gelmedi", next != last)
		last = next

func test_music_layers_have_the_same_length() -> void:
	var lengths: Array = MusicDirector.LAYERS.map(func(layer: String) -> float:
		return (load(MusicDirector.PATH % ("cat_castle_%s" % layer)) as AudioStream).get_length())
	for length: float in lengths:
		near("katman uzunluğu", length, lengths[0], 0.001)

func test_every_castle_shares_the_tempo() -> void:
	var expected := (load(MusicDirector.PATH % "cat_castle_calm") as AudioStream).get_length()
	for castle in Castles.LIST:
		for layer in MusicDirector.LAYERS:
			var path := MusicDirector.PATH % ("%s_%s" % [castle.id, layer])
			if ResourceLoader.exists(path):
				near("%s %s uzunluğu" % [castle.id, layer], (load(path) as AudioStream).get_length(), expected, 0.001)

func test_every_loot_and_hiding_place_has_a_sound() -> void:
	for cue: StringName in Tuning.HIDE_MAX:
		check("%s saklanma sesi var" % cue, SoundBank.CUES.has("hide/%s" % cue))
	for material: StringName in EventSounds.MATERIALS.values() + [&"metal"]:
		check("%s çarpma sesi var" % material, SoundBank.CUES.has("item/hit_%s" % material))

func test_every_bait_sounds_when_put_down() -> void:
	for bait in ItemCatalog.BAIT_BOWLS:
		var cue := StringName("item/pour_%s" % bait)
		EventBus.sound_requested.emit(cue, Vector3.ZERO)
		check("%s yere konunca duyulur" % bait, _heard(cue))

func test_buses_exist() -> void:
	for bus: StringName in [&"Music", &"Effects", &"World", &"Muffled", &"Ambience", &"Interface", &"Voice"]:
		check("%s ses yolu var" % bus, AudioServer.get_bus_index(bus) > 0)

# --- Ayak sesi ---

func test_taller_steps_are_louder_and_deeper() -> void:
	var short := _step_at(Tuning.HEIGHT_SMALL)
	var normal := _step_at(Tuning.HEIGHT_BASE)
	var tall := _step_at(Tuning.HEIGHT_TALL)
	near("normal boyda yürüyüş düzeyi", normal[1], AudioRules.STEP_DB, 0.01)
	check("kısa en az 5 dB daha sessiz", short[1] < normal[1] - 5.0)
	check("uzun en az 4 dB daha gür", tall[1] > normal[1] + 4.0)
	check("kısa daha ince", short[2] > normal[2] + 0.2)
	check("uzun daha kalın", tall[2] < normal[2] - 0.2)

func test_only_tall_steps_thump() -> void:
	_step_at(Tuning.HEIGHT_BASE)
	check("normal boyda gümleme yok", not _heard(&"step/heavy"))
	_step_at(Tuning.HEIGHT_MAX)
	check("en uzun boyda gümler", _heard(&"step/heavy"))

func test_dwarf_patters_and_giant_shakes_the_ground() -> void:
	var small := _step_at(Tuning.HEIGHT_SMALL)
	var dwarf := _step_at(Tuning.HEIGHT_MIN)
	check("cücede gümleme yok", not _heard(&"step/heavy") and not _heard(&"step/quake"))
	check("cüce 1 metreden sessiz ve ince", dwarf[1] < small[1] - 2.0 and dwarf[2] > small[2] + 0.2)
	var tall := _step_at(Tuning.HEIGHT_TALL)
	check("2,70'te yer titremez", not _heard(&"step/quake"))
	var giant := _step_at(Tuning.HEIGHT_MAX)
	check("dev 2,70'ten gür ve kalın", giant[1] > tall[1] + 1.0 and giant[2] < tall[2] - 0.1)
	check("devin adımında yer titrer", _heard(&"step/heavy") and _heard(&"step/quake"))
	var loud := AudioRules.step_db(MovementRules.step_loudness(MovementRules.Gait.RUN, Tuning.HEIGHT_MAX))
	check("yer, boy büyüdükçe daha çok titrer", AudioRules.quake_db(4.5, loud) < AudioRules.quake_db(Tuning.HEIGHT_MAX, loud) - 6.0)
	check("titreme yakında tavanı aşmaz", AudioRules.quake_db(Tuning.HEIGHT_MAX, loud) <= AudioRules.NEAR_CEILING_DB)

const GAITS: Array[MovementRules.Gait] = [MovementRules.Gait.CROUCH, MovementRules.Gait.WALK, MovementRules.Gait.RUN]
const HEIGHTS: Array[float] = [Tuning.HEIGHT_MIN, 0.75, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, 4.5, Tuning.HEIGHT_MAX]

## Kedinin duyduğu ne kadar artıyorsa oyuncunun duyduğu da o sırayla artar; hiçbir yerde sabit kalmaz.
func test_heard_level_follows_the_noise_meter() -> void:
	for gait in GAITS:
		for i in range(1, HEIGHTS.size()):
			var shorter := AudioRules.step_db(MovementRules.step_loudness(gait, HEIGHTS[i - 1]), gait)
			var taller := AudioRules.step_db(MovementRules.step_loudness(gait, HEIGHTS[i]), gait)
			check("%.2f m, %.2f m'den gür duyulur" % [HEIGHTS[i], HEIGHTS[i - 1]], taller > shorter)

## Koşma > yürüme > sessiz yürüme: sahibin duyduğu şiddet her boyda ve keçeyle bu sıradadır.
func test_owner_hears_the_gaits_in_order() -> void:
	for height in HEIGHTS:
		for soles: float in HideoutCatalog.SOLES_STEP_NOISE:
			var noise: Array = GAITS.map(func(g: MovementRules.Gait) -> float: return MovementRules.step_loudness(g, height) * soles)
			check("%.2f m: %s" % [height, noise], noise[1] >= noise[0] * 2.0 and noise[2] >= noise[1] * 2.0)

## Aynı sıra kulakta: fark kayıtların kendisindedir, hem bütününde hem yalnız tizinde (küçük hoparlör bası çalmaz).
func test_recordings_keep_the_gaits_apart() -> void:
	for surface: String in ["stone", "wood", "carpet", "grass", "gold"]:
		for band: float in [500.0, 2000.0]:
			var level: Array = ["_sneak", "", "_run"].map(func(gait: String) -> float: return _loudest("step/" + surface + gait, band))
			check("%s, %d Hz üstü: sessiz %.1f, yürüme %.1f, koşma %.1f dB" % [surface, band, level[0], level[1], level[2]],
					level[1] >= level[0] + 5.0 and level[2] >= level[1] + 2.0)

## Gümlemenin ve titremenin tek kaydı var; sessiz yürüyen dev koşan dev gibi gümlemesin.
func test_giant_thumps_by_gait() -> void:
	var body: FakePlayer = _put(FakePlayer.new(), &"players")
	body.height = Tuning.HEIGHT_MAX
	var levels := { &"step/heavy": [], &"step/quake": [] }
	for gait in GAITS:
		heard.clear()
		body.gait = gait
		EventBus.noise_made.emit(Vector3.ZERO, MovementRules.step_loudness(gait, body.height), EventBus.NoiseKind.STEP, PEER)
		for cue: StringName in levels:
			levels[cue].append(heard.filter(func(h: Array) -> bool: return h[0] == cue)[0][1])
	for cue: StringName in levels:
		check("%s: %s" % [cue, levels[cue]], levels[cue][1] > levels[cue][0] + 6.0 and levels[cue][2] > levels[cue][1] + 4.0)

## Sesin çeşitlerinin, verilen frekansın üstündeki en gür 50 ms'lerinin ortalaması (dB).
func _loudest(cue: String, above: float) -> float:
	var total := 0.0
	var files := SoundBank.files(cue)
	for file in files:
		var stream: AudioStream = load(file)
		var playback := stream.instantiate_playback()
		playback.start()
		var keep := exp(-TAU * above / AudioServer.get_mix_rate())
		var last := 0.0
		var high := 0.0
		var best := 0.0
		for block in ceili(stream.get_length() / 0.05):
			var power := 0.0
			var frames := playback.mix_audio(1.0, int(AudioServer.get_mix_rate() * 0.05))
			for frame in frames:
				high = keep * (high + frame.x - last)
				last = frame.x
				power += high * high
			best = maxf(best, power / maxi(frames.size(), 1))
		total += linear_to_db(sqrt(best) + 0.000001)
	return total / files.size()

func test_giant_hears_its_own_feet() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.position.y = 6.9
	var places: Array[Vector3] = []
	sfx.played.connect(func(_cue: StringName, at: Vector3, _volume: float, _pitch: float) -> void: places.append(at))
	_step_at(Tuning.HEIGHT_MAX)
	check("adım kulağın %.1f m altında" % (6.9 - places[0].y), 6.9 - places[0].y < 2.5)

func test_surface_changes_the_step() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	ground.add_child(shape)
	ground.set_meta(&"surface", "floor_wood_large")
	add_child(ground)
	ground.position = Vector3(0, -0.5, 0)
	await _settle()
	equal("ahşapta ahşap sesi", _step_at(Tuning.HEIGHT_BASE)[0], &"step/wood")

func test_mask_softens_steps() -> void:
	EventBus.noise_mask_changed.emit(true)
	near("örtülü adım kısık", _step_at(Tuning.HEIGHT_BASE)[1], AudioRules.STEP_DB + AudioRules.MASKED_DB, 0.01)
	EventBus.noise_mask_changed.emit(false)
	near("örtü kalkınca eski düzey", _step_at(Tuning.HEIGHT_BASE)[1], AudioRules.STEP_DB, 0.01)

# --- Kedi ve sahip ---

func test_cat_follows_its_state() -> void:
	var cat := _put(FakeCat.new(), &"cats")
	EventBus.castle_ready.emit(1)
	await _settle()
	check("uyuyan kedi mırlar", &"cat/sleep" in _loops())
	EventBus.cat_state_changed.emit(0, EventBus.CatState.STIRRING)
	check("kıpırdanır", _heard(&"cat/stir"))
	EventBus.cat_state_changed.emit(0, EventBus.CatState.CHASING)
	check("uyanır", _heard(&"cat/wake"))
	check("artık mırlamaz", &"cat/sleep" not in _loops())
	for i in 10:
		cat.position.x += 0.2
		await get_tree().physics_frame
	check("koşarken patileri duyulur", _heard(&"step/cat"))
	EventBus.cat_state_changed.emit(0, EventBus.CatState.DRINKING)
	check("süt içer", &"cat/drink" in _loops())

func test_owner_follows_his_state() -> void:
	_put(Node3D.new(), &"castle_owner")
	EventBus.castle_ready.emit(1)
	await _settle()
	check("uyurken horlar", &"owner/snore" in _loops())
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	await _settle()
	check("uyanınca bağırır", _heard(&"owner/wake"))
	check("horlama biter", &"owner/snore" not in _loops())
	EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	check("görünce seslenir", _heard(&"owner/spot"))
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	check("vazgeçer", _heard(&"owner/give_up"))
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	check("yatağına girer", _heard(&"owner/bed"))
	heard.clear()
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	check("kendiliğinden kalkınca bağırmaz, homurdanır", _heard(&"owner/mutter") and not _heard(&"owner/wake"))
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	check("gezerken duyunca bağırır", _heard(&"owner/wake") and not _heard(&"owner/give_up"))

# --- Olaylar ---

func test_items_sound_like_their_material() -> void:
	equal("vazo camdır", EventSounds.material_of(&"vase_porcelain"), &"glass")
	equal("sandık ağır metaldir", EventSounds.material_of(&"chest_gold"), &"metal_big")
	equal("tanınmayan metaldir", EventSounds.material_of(&"crown"), &"metal")
	var vase: FakeItem = _put(FakeItem.new(), &"loot_items", Vector3(3, 0, 0))
	vase.tag = &"vase_porcelain"
	EventBus.noise_made.emit(Vector3(3, 0, 0), 5.0, EventBus.NoiseKind.ITEM, 0)
	check("vazo düşünce cam sesi", _heard(&"item/hit_glass"))

func test_height_flow_sounds_on_both_sides() -> void:
	var giver: FakePlayer = _put(FakePlayer.new(), &"players")
	var receiver: FakePlayer = _put(FakePlayer.new(), &"players")
	receiver.peer_id = 2
	giver.height = Tuning.HEIGHT_MIN
	EventBus.height_flow_started.emit(1, 2)
	var grow: SoundLoop = sfx.get_children().filter(func(n: Node) -> bool: return n is SoundLoop and n.cue == &"height/grow")[0]
	var last := INF
	for height: float in [Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, 4.5, Tuning.HEIGHT_MAX]:
		receiver.height = height
		await _settle()
		check("%.2f m'de büyüme sesi kalınlaşarak sürer" % height, &"height/grow" in _loops() and grow.pitch_scale < last - 0.05)
		check("%.2f m'de ses gövdeden gelir" % height, grow.position.y > height * 0.4 and grow.position.y < height)
		last = grow.pitch_scale
	var loops := _loops()
	check("veren küçülme sesi çıkarır", &"height/shrink" in loops)
	check("alan büyüme sesi çıkarır", &"height/grow" in loops)
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.RECEIVER_AT_MAX)
	check("sınıra gelince ayrı ses", _heard(&"height/limit"))
	equal("döngüler biter", _loops(), [])

func test_humming_pitch_follows_height() -> void:
	var body: FakePlayer = _put(FakePlayer.new(), &"players")
	body.height = Tuning.HEIGHT_MAX
	EventBus.humming_changed.emit(PEER, true)
	await _settle()
	var hum: SoundLoop = sfx.get_children().filter(func(n: Node) -> bool: return n is SoundLoop)[0]
	near("uzunun mırıltısı kalın", hum.pitch_scale, HeightRules.voice_pitch(Tuning.HEIGHT_MAX), 0.01)
	EventBus.humming_changed.emit(PEER, false)
	equal("mırıltı biter", _loops(), [])

func test_loop_ends_with_its_node() -> void:
	var body := _put(FakePlayer.new(), &"players")
	EventBus.humming_changed.emit(PEER, true)
	await _settle()
	body.queue_free()
	await get_tree().create_timer(0.6).timeout
	equal("oyuncu gidince ses kalmaz", _loops(), [])

func test_other_desks_can_request_a_sound() -> void:
	EventBus.sound_requested.emit(&"door/open", Vector3.ZERO)
	check("kapı sesi çaldı", _heard(&"door/open"))

func test_breath_follows_the_height_of_its_owner() -> void:
	var pitches: Array[float] = []
	for height: float in [Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL]:
		var body: FakePlayer = _put(FakePlayer.new(), &"players")
		body.height = height
		for cue in Sfx.BREATHS:
			heard.clear()
			EventBus.sound_requested.emit(cue, Vector3.UP * height * 0.9)
			near("%s, %.2f m" % [cue, height], heard[0][2], HeightRules.voice_pitch(height), 0.001)
		pitches.append(heard[0][2])
		body.free()
	check("kısanın nefesi ince: %s" % [pitches], pitches[0] > pitches[1] and pitches[1] > pitches[2])
	heard.clear()
	EventBus.sound_requested.emit(&"hide/creak", Vector3.ZERO)
	near("dolap kapağı boya bakmaz", heard[0][2], 1.0, 0.001)

func test_finale_plays_over_clicks_and_stops_with_the_scene() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	EventBus.sound_requested.emit(&"finale/drive", Vector3.INF)
	equal("kamyonet duyulur", _playing_flat("finale/drive"), 1)
	for i in Sfx.FLAT_VOICES * 2:
		EventBus.sound_requested.emit(&"ui/click", Vector3.ZERO)
		# Tık bitsin; ses gerçek saatle akar, yüklü makinede oyun saatinin gerisinde kalır.
		var wait := 0
		while _playing_flat("ui/click") > 0 and wait < 1000:
			wait += 1
			await get_tree().process_frame
	equal("düğme tıkları kamyoneti kesmez", _playing_flat("finale/drive"), 1)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	await _settle()
	equal("sahne kapanınca susar", _playing_flat("finale/drive"), 0)

func test_arrival_outlives_the_phase_change_and_can_be_cut() -> void:
	EventBus.sound_requested.emit(&"finale/arrive", Vector3.ZERO)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await _settle()
	equal("soygun başlarken kamyonet susmaz", _playing_flat("finale/arrive"), 1)
	get_tree().call_group(Sfx.GROUP, &"hush", [&"finale/arrive"])
	await _settle()
	equal("film geçilince susar", _playing_flat("finale/arrive"), 0)

func test_thunder_rolls_over_everything_and_wakes_nobody() -> void:
	var noises: Array[float] = []
	var count := func(_at: Vector3, loudness: float, _kind: int, _peer: int) -> void: noises.append(loudness)
	EventBus.noise_made.connect(count)
	EventBus.sound_requested.emit(&"weather/thunder", Vector3(500, 80, 0))
	await _settle()
	EventBus.noise_made.disconnect(count)
	var files := SoundBank.files(&"weather/thunder")
	equal("dört ayrı gürleme", files.size(), 4)
	equal("bulut ne kadar uzakta olsa da duyulur", files.reduce(func(n: int, f: String) -> int: return n + _playing_flat(f.get_basename().get_file()), 0), 1)
	equal("gürültü sayılmaz", noises, [])
	for file in files:
		var length: float = load(file).get_length()
		check("%s 3-5,5 sn (%.1f)" % [file.get_file(), length], length >= 3.0 and length <= 5.5)

func test_clock_warns_only_during_the_heist() -> void:
	EventBus.heist_time_changed.emit(60)
	equal("lobide saat sesi yok", heard, [])
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	EventBus.heist_time_changed.emit(60)
	EventBus.heist_time_changed.emit(45)
	equal("son dakikada bir çan", _count(&"time/bell"), 1)
	EventBus.heist_time_changed.emit(10)
	check("son saniyelerde tik tak", _heard(&"time/tick"))
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)

func test_buttons_click() -> void:
	var button := Button.new()
	add_child(button)
	button.pressed.emit()
	button.set_meta(&"sound", &"ui/back")
	button.pressed.emit()
	button.set_meta(&"sound", &"")
	button.pressed.emit()
	equal("üç basışta iki ses", heard.map(func(h: Array) -> StringName: return h[0]), [&"ui/click", &"ui/back"])

# --- Müzik ---

func test_music_mix_follows_danger() -> void:
	var quiet := AudioRules.music_mix(EventBus.OwnerState.SLEEPING, false, 0.0)
	check("sakinken yalnız sakin katmanlar", quiet[0] > 0.0 and quiet[2] == 0.0 and quiet[3] == 0.0)
	check("sayaç dolarken gerilir", AudioRules.music_mix(EventBus.OwnerState.SLEEPING, false, 90.0)[2] > 0.0)
	equal("ararken gergin", AudioRules.music_mix(EventBus.OwnerState.SEARCHING, false, 0.0)[2], 1.0)
	equal("kedi kovalarken kovalamaca", AudioRules.music_mix(EventBus.OwnerState.SLEEPING, true, 0.0)[3], 1.0)

func test_music_follows_the_game() -> void:
	var music: MusicDirector = audio.get_node("Music")
	await _settle()
	check("menüde lobi müziği", music.is_lobby_playing())
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await _settle()
	check("soygun müziği başladı", music.is_heist_playing())
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	equal("uyanınca vurgu", music.current_sting(), "sting_owner_awake")
	await get_tree().create_timer(1.2).timeout
	check("gergin katman açıldı", music.levels[AudioRules.Layer.TENSE] > 0.8)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	equal("uyuyunca haber verir", music.current_sting(), "sting_owner_asleep")
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	equal("kendiliğinden kalkınca vurgu yok", music.current_sting(), "sting_owner_asleep")
	EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	equal("gezerken görünce vurgu", music.current_sting(), "sting_owner_awake")
	EventBus.phase_changed.emit(EventBus.Phase.GAME_OVER, 1)
	equal("kaybedince", music.current_sting(), "jingle_lose")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)

func test_every_castle_has_music() -> void:
	var music: MusicDirector = audio.get_node("Music")
	for day in range(1, Castles.count() + 1):
		EventBus.phase_changed.emit(EventBus.Phase.HEIST, day)
		check("%d. gün müziği çalıyor" % day, music.is_heist_playing())
		EventBus.phase_changed.emit(EventBus.Phase.LOBBY, day)

# --- Gerçek şatoda ---

func test_ambience_in_the_first_castle() -> void:
	var castle: Level = load(CastleList.scene_for_day(1)).instantiate()
	add_child(castle)
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.global_position = castle.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position + Vector3.UP * 1.6
	await get_tree().create_timer(0.6).timeout
	check("avluda gece sesi", &"ambience/night" in _loops())
	check("avlu açık havadır", (audio.get_node("Ambience") as Ambience).is_outdoors())
	castle.queue_free()
	await get_tree().create_timer(0.6).timeout
	equal("şato gidince ortam susar", _loops(), [])
