extends TestCase
## Hareketli modeli olanın ayak sesi, ayağının yere değdiği anda çıkar; yürüyen, koşan ve çömelen ayrı duyulur.

const PLAYER := preload("res://animation/thief_player.tscn")
const LATE := 3               # fizik karesi, basışla ses arasında en çok

var audio: GameAudio
var sfx: Sfx
var ground: StaticBody3D
var body: PlayerBody
var cues: Array[StringName] = []
var at_ear: Array[float] = []  # adımların kulaktaki düzeyi
var heard: Array[int] = []    # seslerin fizik karesi
var volumes: Array[float] = []
var landed: Array[int] = []   # basışların fizik karesi

func before_each() -> void:
	ground = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
	audio = preload("res://audio/game_audio.tscn").instantiate()
	add_child(audio)
	sfx = audio.get_node("%Sfx")
	sfx.played.connect(func(cue: StringName, at: Vector3, volume: float, _pitch: float) -> void:
		cues.append(cue)
		at_ear.append(volume + Sfx.near_gain(sfx.distance_to_ear(at), AudioRules.step_reach(_loudness())))
		if cue.begins_with("step/stone"):
			heard.append(Engine.get_physics_frames())
			volumes.append(volume))

func after_each() -> void:
	for child in get_children():
		child.queue_free()
	await frames(2)

func _spawn(height: float) -> void:
	if body:
		body.free()
	body = PLAYER.instantiate()
	body.reset_height(height)
	body.body_height = height
	add_child(body)
	(body.get_node("ThiefView") as ThiefView).foot_down.connect(func(_side: int, _at: Vector3) -> void: landed.append(Engine.get_physics_frames()))
	await frames(10)
	_forget()

func _loudness() -> float:
	return MovementRules.step_loudness(body.gait, body.height)

## Gövdeyi verilen yürüyüşle yürütür; yalnızca o yürüyüşün adımları kalır.
func _go(gait: MovementRules.Gait) -> void:
	body.wants_crouch = gait == MovementRules.Gait.CROUCH
	body.wants_run = gait == MovementRules.Gait.RUN
	body.wants_sneak = gait == MovementRules.Gait.SNEAK
	body.move_input = Vector2(0, -1)
	await frames(30)
	_forget()
	await frames(60)

func _forget() -> void:
	cues.clear()
	at_ear.clear()
	heard.clear()
	volumes.clear()
	landed.clear()

func test_steps_are_heard_when_feet_land() -> void:
	var count := {}
	var heights: Array[float] = [Tuning.HEIGHT_MIN, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, Tuning.HEIGHT_MAX]
	for height in heights:
		await _spawn(height)
		body.move_input = Vector2(0, -1)
		await frames(420 if height > Tuning.HEIGHT_TALL else 240)
		var end := Engine.get_physics_frames()
		count[height] = landed.size()
		check("%.2f m: %d basış, %d ses" % [height, landed.size(), heard.size()], heard.size() >= 4 and heard.size() <= landed.size())
		for at in heard:
			check("%.2f m: ses basışla aynı anda" % height, landed.any(func(l: int) -> bool: return at - l >= 0 and at - l <= LATE))
		# Sessiz geçen basış ancak bir öncekinin sesine çok yakın olandır; en sondakiler henüz çalmamış olabilir.
		var unheard := landed.filter(func(l: int) -> bool:
			return l < end - LATE and not heard.any(func(at: int) -> bool: return at - l <= LATE and l - at <= Strides.MIN_GAP))
		check("%.2f m: sessiz geçen basış %s" % [height, unheard], unheard.size() <= 1)
		var busiest := 0
		for at in heard:
			busiest = maxi(busiest, heard.filter(func(other: int) -> bool: return other >= at and other < at + 60).size())
		check("%.2f m: saniyede en çok %d ses, tıpırtı uğultuya dönmez" % [height, busiest], busiest <= 10)
	for i in range(1, heights.size()):
		check("%.2f m, %.2f m'den seyrek basar: %s" % [heights[i], heights[i - 1], count], count[heights[i]] < count[heights[i - 1]])

func test_first_crouched_step_is_already_quiet() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	body.move_input = Vector2(0, -1)
	body.wants_run = true
	await frames(90)
	var running := volumes.back() as float
	body.wants_run = false
	body.wants_crouch = true
	await frames(30)
	_forget()
	await frames(90)
	check("çömelince adım duyulur", not volumes.is_empty())
	check("ilk adımdan kısık", volumes.all(func(v: float) -> bool: return v < running))
	check("ilk adım bile parmak ucunda: %s" % [cues], cues.all(func(cue: StringName) -> bool: return cue == &"step/stone_sneak"))

func test_standing_is_silent_and_landing_is_heard() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	for i in 40:
		body.rotation.y += 0.15
		await frames(1)
	equal("olduğu yerde dönmek ses çıkarmaz", heard.size(), 0)
	body.wants_jump = true
	await frames(2)
	body.wants_jump = false
	await frames(70)
	equal("zıplayınca bir iniş sesi", heard.size(), 1)
	check("iniş koşan ayak gibi sert: %s" % [cues], &"step/stone_run" in cues)

func test_every_floor_tells_the_gaits_apart() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	for surface: String in ["stone", "wood", "carpet", "grass"]:
		ground.set_meta(&"surface", surface)
		for gait: MovementRules.Gait in [MovementRules.Gait.CROUCH, MovementRules.Gait.SNEAK, MovementRules.Gait.WALK, MovementRules.Gait.RUN]:
			await _go(gait)
			var wanted := StringName("step/" + surface + StepSounds.GAITS.get(gait, ""))
			check("%s: duyulan %s" % [wanted, cues], cues.size() >= 2 and cues.all(func(cue: StringName) -> bool: return cue == wanted))

func test_own_walk_and_run_do_not_meet_at_the_ceiling() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	var camera := Camera3D.new()
	body.add_child(camera)
	camera.position.y = body.eye_height()
	camera.make_current()
	var levels := {}
	for gait: MovementRules.Gait in [MovementRules.Gait.CROUCH, MovementRules.Gait.SNEAK, MovementRules.Gait.WALK, MovementRules.Gait.RUN]:
		await _go(gait)
		levels[gait] = at_ear.max()
		check("kulakta %.1f dB, tavanın altında" % levels[gait], levels[gait] < AudioRules.NEAR_CEILING_DB)
	check("sessiz yürüyüş yürüyüşten kısık: %s" % levels, levels[MovementRules.Gait.CROUCH] < levels[MovementRules.Gait.WALK] - 0.5
			and levels[MovementRules.Gait.SNEAK] < levels[MovementRules.Gait.WALK] - 0.5)
	check("koşu yürüyüşten gür: %s" % levels, levels[MovementRules.Gait.RUN] > levels[MovementRules.Gait.WALK] + 0.5)

## Cebinde ganimet olanın her adımı şıngırdar, cepler doldukça daha çok; çömelince susar.
func test_full_pockets_jingle() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	var levels: Array[float] = []
	for load in [0, 1, InteractTuning.POCKETS]:
		body.pocket_load = load
		await _go(MovementRules.Gait.WALK)
		var jingles := cues.count(&"item/pick_coins")
		equal("cebinde %d eşya varken %d adımda" % [load, heard.size()], jingles, heard.size() if load else 0)
		if load:  # ondan hemen önce çalan, o adımın kendisidir
			var i := cues.find(&"item/pick_coins")
			levels.append(at_ear[i] - at_ear[i - 1])
	check("dolu cep daha çok şıngırdar: %s" % [levels], levels[1] > levels[0] + 3.0 and levels[1] < 0.0)
	await _go(MovementRules.Gait.RUN)
	check("koşarken de", &"item/pick_coins" in cues)
	for gait: MovementRules.Gait in [MovementRules.Gait.CROUCH, MovementRules.Gait.SNEAK]:
		await _go(gait)
		check("çömelen ve sessiz yürüyen torbasını tutar: %s" % [cues], cues.size() >= 2 and &"item/pick_coins" not in cues)

## Adımı kısan basamaklar küçüktür (en çok 3 dB); satın alan farkı sesin renginden de anlasın.
func test_felt_soles_are_heard() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	ground.set_meta(&"surface", "stone")
	var levels: Array[float] = []
	for level in HideoutCatalog.SOLES_STEP_NOISE.size():
		EventBus.hideout_changed.emit({ "upgrades": { &"felt_soles": level } })
		await _go(MovementRules.Gait.RUN)
		var wanted := &"step/carpet_run" if level > 0 else &"step/stone_run"
		check("%d. basamak: %s" % [level, cues], cues.size() >= 2 and cues.all(func(cue: StringName) -> bool: return cue == wanted))
		levels.append(at_ear.max())
	for i in range(1, levels.size()):
		check("her basamak daha kısık: %s" % [levels], levels[i] < levels[i - 1])
	ground.set_meta(&"surface", "grass")
	await _go(MovementRules.Gait.WALK)
	check("çimen yine çimen: %s" % [cues], cues.all(func(cue: StringName) -> bool: return cue == &"step/grass"))
	EventBus.session_ended.emit(&"net_left")
	ground.set_meta(&"surface", "stone")
	await _go(MovementRules.Gait.WALK)
	check("yeni oyunda taban yok: %s" % [cues], cues.all(func(cue: StringName) -> bool: return cue == &"step/stone"))
